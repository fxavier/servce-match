package pt.servimatch.modules.payments.internal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import pt.servimatch.modules.billing.ChargeTicket;
import pt.servimatch.modules.payments.ChargeRef;

import java.sql.ResultSet;
import java.sql.SQLException;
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
     * na mesma). {@code manualReview} é o motivo de revisão <b>deste</b> desfecho
     * (montante, ciclo, pago depois do terminal, subscrição apagada) e grava-se no mesmo
     * {@code UPDATE} (D16). A marca prévia, numa linha ainda não concluída, só pode ser a de
     * push preso ({@code flagForManualReview}): liquidar resolve-a, pelo que é substituída e
     * não acumulada. Os motivos de duplicado são marcados depois, por {@code flagSucceededCycle}.
     */
    public boolean markSucceeded(ChargeRef ref, boolean manualReview) {
        return jdbcClient.sql("""
                        UPDATE payment
                        SET status = 'SUCCEEDED', requires_manual_review = :review
                        WHERE transaction_id = :ref AND status IN ('SUBMITTING', 'PENDING', 'EXPIRED', 'FAILED')
                        """)
                .param("ref", ref.value())
                .param("review", manualReview)
                .update() > 0;
    }

    /** Marca um push <b>vivo</b> como preso para operações (D16); {@code true} só na transição. Sem guarda de estado, uma corrida com a liquidação deixava um pagamento concluído marcado para sempre. */
    public boolean flagForManualReview(ChargeRef ref) {
        return jdbcClient.sql("""
                UPDATE payment SET requires_manual_review = true
                WHERE transaction_id = :ref AND NOT requires_manual_review AND status IN ('SUBMITTING', 'PENDING')
                """)
                .param("ref", ref.value())
                .update() > 0;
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
     * duplicado; devolve quantos mudaram (já marcados não contam).
     */
    public int flagSucceededCycle(UUID subscriptionId, Instant cycleStart) {
        return jdbcClient.sql("""
                        UPDATE payment SET requires_manual_review = true
                        WHERE subscription_id = :subscriptionId AND transaction_id IS NOT NULL
                          AND status = 'SUCCEEDED' AND NOT requires_manual_review
                          AND COALESCE(cycle_paid_from, '-infinity'::timestamptz)
                              = COALESCE(CAST(:cycleStart AS timestamptz), '-infinity'::timestamptz)
                        """)
                .param("subscriptionId", subscriptionId)
                .param("cycleStart", timestamp(cycleStart))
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
