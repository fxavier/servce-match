package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import pt.servimatch.modules.billing.ChargeTicket;
import pt.servimatch.modules.payments.ChargeRef;

import pt.servimatch.platform.observability.CorrelationIdSupport;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * Persistência de {@code payment} para o push iMaliWay (ADR-0018 D12). A
 * referência da cobrança vive só em {@code transaction_id}; as colunas antigas
 * do gateway ({@code gateway} com DEFAULT na base de dados, e o identificador
 * anulável desde a V24) não se escrevem — caem no plano 011.
 *
 * <p>Todas as mudanças de estado são {@code UPDATE ... WHERE status IN (...)}
 * condicionais: um evento atrasado ou repetido não regride um pagamento
 * já concluído (ordem de chegada não é garantida).
 */
@Repository
public class JdbcPaymentRepository {

    static final String SUBMITTING = "SUBMITTING";
    static final String PENDING = "PENDING";
    static final String SUCCEEDED = "SUCCEEDED";
    static final String FAILED = "FAILED";
    static final String EXPIRED = "EXPIRED";

    /** Estados em que o push ainda pode concluir. */
    static final Set<String> LIVE = Set.of(SUBMITTING, PENDING);

    private static final String COLUMNS = """
            id, subscription_id, provider_id, transaction_id, cycle_paid_from, amount_cents, currency,
            status, created_at, expires_at, requires_manual_review
            """;

    /** Colunas da vista administrativa (leitura): a resolução vem junto para o mapeamento ficar num sítio. */
    private static final String ADMIN_COLUMNS = """
            id, subscription_id, provider_id, cycle_paid_from, amount_cents, currency, status, created_at,
            requires_manual_review, review_reason, review_outcome, reviewed_by, reviewed_at, review_note
            """;

    private static final Logger log = LoggerFactory.getLogger(JdbcPaymentRepository.class);

    private static final String RESET_RESOLUTION = "review_outcome = NULL, reviewed_by = NULL, reviewed_at = NULL, review_note = NULL";

    private final JdbcClient jdbcClient;

    public JdbcPaymentRepository(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    /**
     * Grava o pagamento {@code SUBMITTING} <b>antes</b> do pedido ao gateway.
     * {@code false} se já existe um push vivo para (subscrição, ciclo): o índice
     * único parcial {@code uq_payment_one_live_push_per_cycle} arbitra. Usa
     * {@code ON CONFLICT DO NOTHING} sobre esse índice e não um {@code INSERT}
     * que rebenta: em Postgres a violação aborta a transação e o chamador ainda
     * precisa de a usar.
     */
    public boolean insertSubmitting(UUID paymentId, ChargeTicket ticket, ChargeRef ref, Instant createdAt, Instant expiresAt) {
        return jdbcClient.sql("""
                        INSERT INTO payment (id, subscription_id, provider_id, transaction_id, cycle_paid_from,
                                             amount_cents, currency, status, created_at, updated_at, expires_at)
                        VALUES (:id, :subscriptionId, :providerId, :ref, :cycleStart,
                                :amountCents, :currency, 'SUBMITTING', :createdAt, :createdAt, :expiresAt)
                        ON CONFLICT (subscription_id, COALESCE(cycle_paid_from, '-infinity'::timestamptz))
                            WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING')
                            DO NOTHING
                        """)
                .param("id", paymentId)
                .param("subscriptionId", ticket.subscriptionId())
                .param("providerId", ticket.providerId())
                .param("ref", ref.value())
                .param("cycleStart", timestamp(ticket.cycleStart()))
                .param("amountCents", ticket.amountCents())
                .param("currency", ticket.currency())
                .param("createdAt", Timestamp.from(createdAt))
                .param("expiresAt", Timestamp.from(expiresAt))
                .update() > 0;
    }

    public Optional<PaymentRow> findLiveFor(UUID subscriptionId, Instant cycleStart) {
        return jdbcClient.sql("SELECT " + COLUMNS + """
                        FROM payment
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL
                          AND status IN ('SUBMITTING', 'PENDING')
                          AND COALESCE(cycle_paid_from, '-infinity'::timestamptz)
                              = COALESCE(CAST(:cycleStart AS timestamptz), '-infinity'::timestamptz)
                        """)
                .param("subscriptionId", subscriptionId)
                .param("cycleStart", timestamp(cycleStart))
                .query(JdbcPaymentRepository::mapRow)
                .optional();
    }

    /** {@code true} se a subscrição tem algum push vivo (qualquer ciclo). */
    public boolean hasLivePush(UUID subscriptionId) {
        return jdbcClient.sql("""
                        SELECT EXISTS (SELECT 1 FROM payment WHERE subscription_id = :subscriptionId
                                       AND transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING'))
                        """)
                .param("subscriptionId", subscriptionId)
                .query(Boolean.class)
                .single();
    }

    /** Pushes da subscrição desde {@code since}, do mais recente para o mais antigo — base do limite de envio. */
    public List<PushAttempt> pushesSince(UUID subscriptionId, Instant since) {
        return jdbcClient.sql("""
                        SELECT created_at, status FROM payment
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL AND created_at > :since
                        ORDER BY created_at DESC
                        """)
                .param("subscriptionId", subscriptionId)
                .param("since", Timestamp.from(since))
                .query((rs, n) -> new PushAttempt(rs.getTimestamp("created_at").toInstant(), rs.getString("status")))
                .list();
    }

    public record PushAttempt(Instant createdAt, String status) {
    }

    public Optional<PaymentRow> findByRef(ChargeRef ref) {
        return jdbcClient.sql("SELECT " + COLUMNS + " FROM payment WHERE transaction_id = :ref")
                .param("ref", ref.value())
                .query(JdbcPaymentRepository::mapRow)
                .optional();
    }

    /** Transição condicional; {@code true} só se a linha estava num dos estados {@code from}. */
    public boolean transition(ChargeRef ref, Set<String> from, String to) {
        return jdbcClient.sql("UPDATE payment SET status = :to WHERE transaction_id = :ref AND status IN (:from)")
                .param("to", to)
                .param("ref", ref.value())
                .param("from", from)
                .update() > 0;
    }

    /**
     * Pagamento confirmado: {@code SUCCEEDED} a partir de qualquer estado
     * não-concluído (um sucesso tardio, depois do nosso TTL, é dinheiro recebido
     * na mesma). {@code reviewReason} é o motivo de revisão <b>deste</b> desfecho
     * (montante, ciclo, pago depois do terminal, subscrição apagada), ou {@code null}
     * se não há nada a rever; grava-se no mesmo {@code UPDATE} (D16). A marca prévia,
     * numa linha ainda não concluída, só pode ser a de push preso ({@code flagForManualReview}):
     * liquidar resolve-a, pelo que é <b>substituída</b> pelo motivo deste desfecho (ou limpa) e
     * não acumulada. Exceção: uma linha já resolvida por um administrador conserva marca, motivo
     * e resolução num desfecho limpo (o CHECK da V27 exige a marca numa linha resolvida, e a auditoria não se reescreve).
     * Um desfecho <b>com</b> motivo reabre uma linha já resolvida (ver {@link #flagForManualReview}).
     * Os motivos de duplicado são marcados depois, por {@code flagSucceededCycle}.
     */
    public boolean markSucceeded(ChargeRef ref, PaymentReviewReason reviewReason) {
        if (reviewReason != null) {
            logReopened(ref, reviewReason);
        }
        return jdbcClient.sql("""
                        UPDATE payment
                        SET status = 'SUCCEEDED',
                            requires_manual_review = (:review OR review_outcome IS NOT NULL),
                            review_reason = CASE WHEN :review THEN CAST(:reason AS text)
                                                 WHEN review_outcome IS NOT NULL THEN review_reason
                                                 ELSE NULL END,
                            review_outcome = CASE WHEN :review THEN NULL ELSE review_outcome END,
                            reviewed_by = CASE WHEN :review THEN NULL ELSE reviewed_by END,
                            reviewed_at = CASE WHEN :review THEN NULL ELSE reviewed_at END,
                            review_note = CASE WHEN :review THEN NULL ELSE review_note END
                        WHERE transaction_id = :ref AND status IN ('SUBMITTING', 'PENDING', 'EXPIRED', 'FAILED')
                        """)
                .param("ref", ref.value())
                .param("review", reviewReason != null)
                .param("reason", reviewReason == null ? null : reviewReason.name(), Types.VARCHAR)
                .update() > 0;
    }

    /**
     * Marca um push <b>vivo</b> como preso para operações (D16); {@code true} só na transição. Sem guarda de estado,
     * uma corrida com a liquidação deixava um pagamento concluído marcado para sempre. Quando uma linha é marcada
     * duas vezes <b>sem resolução pelo meio</b>, o primeiro motivo ganha. Uma linha já <b>resolvida</b> é
     * <b>reaberta</b> por um novo problema (falhar fechado: senão o novo problema de dinheiro nunca chegava à fila):
     * novo motivo e resolução limpa no mesmo {@code UPDATE}, para o CHECK da V27 se manter; a resolução anterior
     * fica rastreável no log {@code PAYMENT_REVIEW_REOPENED}.
     */
    public boolean flagForManualReview(ChargeRef ref, PaymentReviewReason reason) {
        logReopened(ref, reason);
        return jdbcClient.sql("""
                UPDATE payment SET requires_manual_review = true, review_reason = :reason,
                                   RESET
                WHERE transaction_id = :ref AND (NOT requires_manual_review OR review_outcome IS NOT NULL)
                  AND status IN ('SUBMITTING', 'PENDING')
                """.replace("RESET", RESET_RESOLUTION))
                .param("ref", ref.value())
                .param("reason", reason.name())
                .update() > 0;
    }

    /** Deixa rastro da resolução anterior antes de ser limpa por uma reabertura. Sem a nota nem o número pagador. */
    private void logReopened(ChargeRef ref, PaymentReviewReason newReason) {
        jdbcClient.sql("SELECT id, review_outcome FROM payment WHERE transaction_id = :ref AND review_outcome IS NOT NULL")
                .param("ref", ref.value())
                .query((rs, n) -> new Object[] {rs.getObject("id"), rs.getString("review_outcome")})
                .optional()
                .ifPresent(old -> log.warn("PAYMENT_REVIEW_REOPENED: resolved payment flagged again (correlation_id={}, paymentId={}, previousOutcome={}, newReason={})",
                        CorrelationIdSupport.currentOrNull(), old[0], old[1], newReason));
    }

    /** Número de pagamentos {@code SUCCEEDED} do mesmo (subscrição, ciclo); mais de um é cobrança duplicada. */
    public long countSucceededForCycle(UUID subscriptionId, Instant cycleStart) {
        return jdbcClient.sql("""
                        SELECT count(*) FROM payment
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL
                          AND status = 'SUCCEEDED'
                          AND COALESCE(cycle_paid_from, '-infinity'::timestamptz)
                              = COALESCE(CAST(:cycleStart AS timestamptz), '-infinity'::timestamptz)
                        """)
                .param("subscriptionId", subscriptionId)
                .param("cycleStart", timestamp(cycleStart))
                .query(Long.class)
                .single();
    }

    /**
     * Marca todos os {@code SUCCEEDED} do ciclo, num só {@code UPDATE}, para que operações veja sempre o par
     * duplicado; devolve quantos mudaram (já marcados e por resolver não contam, e conservam o seu motivo: o primeiro ganha; os já resolvidos reabrem-se).
     */
    public int flagSucceededCycle(UUID subscriptionId, Instant cycleStart, PaymentReviewReason reason) {
        jdbcClient.sql("""
                        SELECT id, review_outcome FROM payment
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL
                          AND status = 'SUCCEEDED' AND review_outcome IS NOT NULL
                          AND COALESCE(cycle_paid_from, '-infinity'::timestamptz)
                              = COALESCE(CAST(:cycleStart AS timestamptz), '-infinity'::timestamptz)
                        """)
                .param("subscriptionId", subscriptionId)
                .param("cycleStart", timestamp(cycleStart))
                .query((rs, n) -> new Object[] {rs.getObject("id"), rs.getString("review_outcome")})
                .list()
                .forEach(old -> log.warn("PAYMENT_REVIEW_REOPENED: resolved payment flagged again (correlation_id={}, paymentId={}, previousOutcome={}, newReason={})",
                        CorrelationIdSupport.currentOrNull(), old[0], old[1], reason));
        return jdbcClient.sql("""
                        UPDATE payment SET requires_manual_review = true, review_reason = :reason,
                                           RESET
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL
                          AND status = 'SUCCEEDED' AND (NOT requires_manual_review OR review_outcome IS NOT NULL)
                          AND COALESCE(cycle_paid_from, '-infinity'::timestamptz)
                              = COALESCE(CAST(:cycleStart AS timestamptz), '-infinity'::timestamptz)
                        """.replace("RESET", RESET_RESOLUTION))
                .param("subscriptionId", subscriptionId)
                .param("cycleStart", timestamp(cycleStart))
                .param("reason", reason.name())
                .update();
    }

    /** Pushes vivos criados antes de {@code createdBefore}, os mais antigos primeiro, com os já assinalados para operações por último (não bloqueiam o lote mas continuam a ser reconciliados: um push preso pode ainda ser aprovado). */
    public List<ChargeRef> findLiveOlderThan(Instant createdBefore, int limit) {
        return jdbcClient.sql("""
                        SELECT transaction_id FROM payment
                        WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING') AND created_at < :cutoff
                        ORDER BY requires_manual_review, created_at LIMIT :limit
                        """)
                .param("cutoff", Timestamp.from(createdBefore))
                .param("limit", limit)
                .query((rs, n) -> new ChargeRef(rs.getString(1).trim()))
                .list();
    }

    /** Pushes vivos cujo {@code expires_at} é anterior a {@code expiredBefore}, com os já assinalados para operações por último. */
    public List<ChargeRef> findExpiredLive(Instant expiredBefore, int limit) {
        return jdbcClient.sql("""
                        SELECT transaction_id FROM payment
                        WHERE transaction_id IS NOT NULL AND status IN ('SUBMITTING', 'PENDING') AND expires_at < :cutoff
                        ORDER BY requires_manual_review, expires_at LIMIT :limit
                        """)
                .param("cutoff", Timestamp.from(expiredBefore))
                .param("limit", limit)
                .query((rs, n) -> new ChargeRef(rs.getString(1).trim()))
                .list();
    }

    // --- Vista administrativa de revisão manual (issue #22) ---

    /**
     * Página por keyset {@code (created_at, id) < (cursor)} com {@code ORDER BY created_at DESC, id DESC}: com
     * {@code requiresManualReview = true} usa o índice parcial {@code idx_payment_manual_review_created_at} (V27).
     * {@code requiresManualReview} {@code null} = sem filtro.
     */
    List<AdminPaymentRow> findAdminPage(Boolean requiresManualReview, PaymentCursorCodec.Position after, int limit) {
        StringBuilder sql = new StringBuilder("SELECT " + ADMIN_COLUMNS + " FROM payment WHERE true ");
        if (requiresManualReview != null) {
            sql.append(requiresManualReview ? " AND requires_manual_review " : " AND NOT requires_manual_review ");
        }
        if (after != null) {
            sql.append(" AND (created_at, id) < (:afterCreatedAt, :afterId) ");
        }
        sql.append(" ORDER BY created_at DESC, id DESC LIMIT :limit ");
        JdbcClient.StatementSpec spec = jdbcClient.sql(sql.toString()).param("limit", limit);
        if (after != null) {
            spec = spec.param("afterCreatedAt", Timestamp.from(after.createdAt())).param("afterId", after.id());
        }
        return spec.query(JdbcPaymentRepository::mapAdminRow).list();
    }

    Optional<AdminPaymentRow> findAdminById(UUID paymentId) {
        return jdbcClient.sql("SELECT " + ADMIN_COLUMNS + " FROM payment WHERE id = :id")
                .param("id", paymentId)
                .query(JdbcPaymentRepository::mapAdminRow)
                .optional();
    }

    /**
     * Regista a resolução <b>uma única vez</b>, num só {@code UPDATE} condicional: só um pagamento marcado e ainda
     * por resolver muda. Dois administradores a resolver ao mesmo tempo: um ganha, o outro vê {@code false}. Não
     * toca em {@code status}, {@code requires_manual_review} nem na subscrição.
     */
    boolean resolveReview(UUID paymentId, String outcome, String note, String reviewedBy, Instant reviewedAt) {
        return jdbcClient.sql("""
                        UPDATE payment
                        SET review_outcome = :outcome, review_note = :note, reviewed_by = :reviewedBy, reviewed_at = :reviewedAt
                        WHERE id = :id AND requires_manual_review AND review_outcome IS NULL
                        """)
                .param("id", paymentId)
                .param("outcome", outcome)
                .param("note", note)
                .param("reviewedBy", reviewedBy)
                .param("reviewedAt", Timestamp.from(reviewedAt))
                .update() > 0;
    }

    private static AdminPaymentRow mapAdminRow(ResultSet rs, int rowNum) throws SQLException {
        return new AdminPaymentRow(
                (UUID) rs.getObject("id"),
                (UUID) rs.getObject("subscription_id"),
                (UUID) rs.getObject("provider_id"),
                instant(rs.getTimestamp("cycle_paid_from")),
                rs.getLong("amount_cents"),
                rs.getString("currency"),
                rs.getString("status"),
                instant(rs.getTimestamp("created_at")),
                rs.getBoolean("requires_manual_review"),
                rs.getString("review_reason"),
                rs.getString("review_outcome"),
                rs.getString("reviewed_by"),
                instant(rs.getTimestamp("reviewed_at")),
                rs.getString("review_note"));
    }

    /** Linha da vista administrativa. Sem o número pagador: esse vem da subscrição, mascarado, pelo serviço. */
    public record AdminPaymentRow(UUID id, UUID subscriptionId, UUID providerId, Instant cycleStart, long amountCents,
                           String currency, String status, Instant createdAt, boolean requiresManualReview,
                           String reviewReason, String reviewOutcome, String reviewedBy, Instant reviewedAt,
                           String reviewNote) {
    }

    private static Timestamp timestamp(Instant instant) {
        return instant == null ? null : Timestamp.from(instant);
    }

    private static PaymentRow mapRow(ResultSet rs, int rowNum) throws SQLException {
        return new PaymentRow(
                (UUID) rs.getObject("id"),
                (UUID) rs.getObject("subscription_id"),
                (UUID) rs.getObject("provider_id"),
                new ChargeRef(rs.getString("transaction_id").trim()),
                instant(rs.getTimestamp("cycle_paid_from")),
                rs.getLong("amount_cents"),
                rs.getString("currency"),
                rs.getString("status"),
                instant(rs.getTimestamp("created_at")),
                instant(rs.getTimestamp("expires_at")),
                rs.getBoolean("requires_manual_review"));
    }

    private static Instant instant(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toInstant();
    }

    /** {@code subscriptionId} é anulável ({@code ON DELETE SET NULL}); {@code cycleStart} é nulo na primeira cobrança. */
    public record PaymentRow(UUID id, UUID subscriptionId, UUID providerId, ChargeRef ref, Instant cycleStart,
                             long amountCents, String currency, String status, Instant createdAt, Instant expiresAt,
                             boolean requiresManualReview) {
    }
}
