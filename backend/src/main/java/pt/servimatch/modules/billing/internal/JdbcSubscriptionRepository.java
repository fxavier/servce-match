package pt.servimatch.modules.billing.internal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import pt.servimatch.modules.billing.MobileWallet;
import pt.servimatch.modules.billing.Msisdn;
import pt.servimatch.modules.billing.PayerAccount;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.billing.SubscriptionStatus;
import pt.servimatch.modules.billing.SubscriptionVisibilitySql;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public class JdbcSubscriptionRepository {

    private final JdbcClient jdbcClient;

    public JdbcSubscriptionRepository(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    public Optional<Subscription> findById(UUID id) {
        return jdbcClient.sql(SELECT + " WHERE id = :id")
                .param("id", id)
                .query(JdbcSubscriptionRepository::mapRow)
                .optional();
    }

    /** Subscrição em estado não-terminal do prestador (no máximo uma, por constraint). */
    public Optional<Subscription> findNonTerminalByProvider(UUID providerId) {
        return jdbcClient.sql(SELECT + " WHERE provider_id = :providerId AND status IN ('PENDING','ACTIVE','PAST_DUE')")
                .param("providerId", providerId)
                .query(JdbcSubscriptionRepository::mapRow)
                .optional();
    }

    /**
     * Subscrição mais recente do prestador, em <b>qualquer</b> estado
     * (inclui terminal) — usada por {@code GET /v1/subscriptions/me}
     * (contrato: "subscrição mais recente ... não só a ativa"). Um prestador
     * pode ter várias linhas ao longo do tempo (uma por ciclo de
     * subscrever/cancelar/subscrever de novo); "mais recente" é definida por
     * {@code created_at DESC}, com {@code id DESC} como desempate
     * determinístico (nenhum dos dois pode empatar sozinho: {@code id} é
     * único; {@code created_at} pode coincidir só sob concorrência
     * extrema, nunca observada nestes testes, mas o {@code ORDER BY}
     * teria de ser estável de qualquer forma).
     *
     * <p><b>Não é um método de gating.</b> Devolve subscrições
     * {@code CANCELLED} sem qualquer filtro — a decisão de quem pode operar
     * cabe a {@link #isVisibilityEligible}, nunca a este método.
     */
    public Optional<Subscription> findMostRecentByProvider(UUID providerId) {
        return jdbcClient.sql(SELECT + " WHERE provider_id = :providerId ORDER BY created_at DESC, id DESC LIMIT 1")
                .param("providerId", providerId)
                .query(JdbcSubscriptionRepository::mapRow)
                .optional();
    }

    /**
     * Gating de visibilidade resolvido em SQL, usando o fragmento único
     * {@link pt.servimatch.modules.billing.SubscriptionVisibilitySql}
     * (ADR-0011 D4/D5) — a mesma definição que
     * {@code matching}/{@code search} devem consumir, para que a regra não
     * volte a divergir entre este módulo e os seus leitores.
     */
    public boolean isVisibilityEligible(UUID providerId, int visibilityToleranceSeconds) {
        String sql = "SELECT EXISTS (SELECT 1 FROM subscription WHERE provider_id = :providerId AND "
                + SubscriptionVisibilitySql.grantsVisibilityPredicate(null) + ")";
        return Boolean.TRUE.equals(jdbcClient.sql(sql)
                .param("providerId", providerId)
                .param("visibilityToleranceSeconds", visibilityToleranceSeconds)
                .query(Boolean.class)
                .single());
    }

    // --- ADR-0018: pagador, preço acordado, ciclo de renovação ---

    /**
     * Cria uma {@code PENDING} com o preço acordado = preço do plano neste
     * instante (D8) e o pagador (D5); vazio se o prestador já tiver uma
     * não-terminal.
     *
     * <p>{@code ON CONFLICT DO NOTHING} sobre o índice parcial
     * {@code uq_subscription_provider_non_terminal}, e <b>não</b> um
     * {@code INSERT} que rebenta e se apanha: em Postgres uma violação de
     * restrição aborta a transação inteira e a leitura da linha vencedora, na
     * mesma transação, falharia. O pagador e o preço acordado são
     * gravados na própria linha.
     */
    public Optional<Subscription> insertPending(UUID providerId, UUID planId, PayerAccount payer) {
        UUID id = UUID.randomUUID();
        int inserted = jdbcClient.sql("""
                        INSERT INTO subscription (id, provider_id, plan_id, status,
                                                  agreed_amount_cents, agreed_currency, payer_msisdn, payer_wallet)
                        SELECT :id, :providerId, p.id, 'PENDING',
                               p.price_amount_cents, p.price_currency, :msisdn, :wallet
                        FROM subscription_plan p WHERE p.id = :planId
                        ON CONFLICT (provider_id) WHERE status IN ('PENDING', 'ACTIVE', 'PAST_DUE') DO NOTHING
                        """)
                .param("id", id)
                .param("providerId", providerId)
                .param("planId", planId)
                .param("msisdn", payer == null ? null : payer.msisdn().e164())
                .param("wallet", payer == null ? null : payer.wallet().name())
                .update();
        return inserted == 0 ? Optional.empty() : findById(id);
    }

    /**
     * Reaponta uma {@code PENDING} ao plano, volta a fixar o preço acordado e o pagador — só se ainda
     * {@code PENDING}. Quem chama já bloqueou a linha ({@link #lockById}) e já decidiu, com o facto vindo
     * de {@code payments}, que não há push vivo. {@code true} se a linha foi alterada.
     */
    public boolean repointPending(UUID id, UUID planId, PayerAccount payer) {
        return jdbcClient.sql("""
                        UPDATE subscription s
                        SET plan_id = p.id,
                            agreed_amount_cents = p.price_amount_cents,
                            agreed_currency = p.price_currency,
                            payer_msisdn = :msisdn,
                            payer_wallet = :wallet
                        FROM subscription_plan p
                        WHERE s.id = :id AND s.status = 'PENDING' AND p.id = :planId
                        """)
                .param("id", id)
                .param("planId", planId)
                .param("msisdn", payer == null ? null : payer.msisdn().e164())
                .param("wallet", payer == null ? null : payer.wallet().name())
                .update() > 0;
    }

    /**
     * Bloqueia a linha ({@code SELECT … FOR UPDATE}, instrução própria) até ao fim da transação: serializa quem
     * lê o preço acordado para cobrar ({@code beginCharge}) com quem o reaponta (checkout). Só depois deste
     * bloqueio se avalia o facto "push vivo", numa instrução nova. {@code false} se a subscrição não existe.
     */
    public boolean lockById(UUID id) {
        return !jdbcClient.sql("SELECT id FROM subscription WHERE id = :id FOR UPDATE")
                .param("id", id)
                .query(UUID.class)
                .list()
                .isEmpty();
    }

    /** Troca o pagador de uma subscrição não-terminal; {@code true} se a linha foi alterada. */
    public boolean updatePayer(UUID id, PayerAccount payer) {
        return jdbcClient.sql("""
                        UPDATE subscription SET payer_msisdn = :msisdn, payer_wallet = :wallet
                        WHERE id = :id AND status IN ('PENDING', 'ACTIVE', 'PAST_DUE')
                        """)
                .param("id", id)
                .param("msisdn", payer.msisdn().e164())
                .param("wallet", payer.wallet().name())
                .update() > 0;
    }

    /**
     * Abre o ciclo de renovação: {@code ACTIVE → PAST_DUE} com
     * {@code grace_ends_at = current_period_end + graça} (D4/D14). Uma única
     * instrução condicional; {@code true} só para quem ganhou a corrida.
     */
    public boolean openRenewalCycle(UUID id, Instant now, long graceSeconds) {
        return jdbcClient.sql("""
                        UPDATE subscription
                        SET status = 'PAST_DUE',
                            grace_ends_at = current_period_end + make_interval(secs => :graceSeconds)
                        WHERE id = :id AND status = 'ACTIVE'
                          AND current_period_end <= :now AND NOT cancel_at_period_end
                        """)
                .param("id", id)
                .param("now", Timestamp.from(now))
                .param("graceSeconds", (double) graceSeconds)
                .update() > 0;
    }

    /**
     * Aplica o pagamento da primeira cobrança: {@code PENDING → ACTIVE} com o
     * período calculado por {@code billing}. {@code true} só se alterou a linha.
     */
    public boolean applyFirstPayment(UUID id, Instant periodStart, Instant periodEnd, long paidAmountCents) {
        return jdbcClient.sql("""
                        UPDATE subscription
                        SET status = 'ACTIVE', current_period_start = :start, current_period_end = :end, grace_ends_at = NULL
                        WHERE id = :id AND status = 'PENDING' AND agreed_amount_cents = :paidAmountCents
                        """)
                .param("id", id)
                .param("paidAmountCents", paidAmountCents)
                .param("start", Timestamp.from(periodStart))
                .param("end", Timestamp.from(periodEnd))
                .update() > 0;
    }

    /**
     * Aplica o pagamento de um ciclo de renovação: só se o ciclo ainda for o
     * corrente ({@code current_period_end = cycleStart}, âncora fixa — D15) e
     * a subscrição estiver {@code ACTIVE} ou {@code PAST_DUE} com
     * {@code paidAt < grace_ends_at + tolerância} (D28). O resultado depende só
     * da linha e de {@code paidAt}, nunca de o {@code GraceExpiryJob} já ter
     * corrido.
     */
    public boolean applyRenewalPayment(UUID id, Instant cycleStart, Instant periodEnd, Instant paidAt, long toleranceSeconds,
                                       long paidAmountCents) {
        return jdbcClient.sql("""
                        UPDATE subscription
                        SET status = 'ACTIVE', current_period_start = :start, current_period_end = :end, grace_ends_at = NULL
                        WHERE id = :id AND status IN ('ACTIVE', 'PAST_DUE') AND current_period_end = :start
                          AND agreed_amount_cents = :paidAmountCents
                          AND (status = 'ACTIVE' OR grace_ends_at + make_interval(secs => :toleranceSeconds) > :paidAt)
                        """)
                .param("id", id)
                .param("paidAmountCents", paidAmountCents)
                .param("start", Timestamp.from(cycleStart))
                .param("end", Timestamp.from(periodEnd))
                .param("paidAt", Timestamp.from(paidAt))
                .param("toleranceSeconds", (double) toleranceSeconds)
                .update() > 0;
    }

    public List<UUID> findDueForRenewal(Instant now, int limit) {
        return jdbcClient.sql("""
                        SELECT id FROM subscription
                        WHERE status = 'ACTIVE' AND current_period_end <= :now AND NOT cancel_at_period_end
                        ORDER BY current_period_end LIMIT :limit
                        """)
                .param("now", Timestamp.from(now))
                .param("limit", limit)
                .query(UUID.class)
                .list();
    }

    /** Define/limpa a não-renovação nos estados indicados; {@code true} se a linha foi alterada. */
    public boolean setNonRenewal(UUID id, boolean declared, List<SubscriptionStatus> allowedStatuses) {
        String statuses = String.join(",", allowedStatuses.stream().map(s -> "'" + s.name() + "'").toList());
        return jdbcClient.sql("UPDATE subscription SET cancel_at_period_end = :declared WHERE id = :id AND status IN (" + statuses + ")")
                .param("declared", declared)
                .param("id", id)
                .update() > 0;
    }

    /**
     * Candidatas ao fim da graça (D14, D30): {@code PAST_DUE} com
     * {@code grace_ends_at + atraso < now} (atraso = tolerância + folga de cancelamento). Sem {@code LIMIT}.
     */
    public List<GraceCandidate> findGraceCancellationCandidates(Instant now, long delaySeconds) {
        return jdbcClient.sql("""
                        SELECT id, provider_id, grace_ends_at FROM subscription
                        WHERE status = 'PAST_DUE' AND grace_ends_at + make_interval(secs => :delaySeconds) < :now
                        """)
                .param("now", Timestamp.from(now))
                .param("delaySeconds", (double) delaySeconds)
                .query((rs, n) -> new GraceCandidate((UUID) rs.getObject("id"), (UUID) rs.getObject("provider_id"),
                        rs.getTimestamp("grace_ends_at").toInstant()))
                .list();
    }

    /**
     * Fim da graça sem pagamento: {@code PAST_DUE → CANCELLED} (D14) para os {@code ids} escolhidos, em
     * <i>compare-and-set</i>: o predicado temporal repete-se no {@code UPDATE}, e uma subscrição que entretanto
     * saiu de {@code PAST_DUE} não é tocada (D34). Devolve (id, providerId) de cada linha cancelada.
     */
    public List<CancelledRow> cancelGraceExpired(Collection<UUID> ids, Instant now, long delaySeconds) {
        if (ids.isEmpty()) {
            return List.of();
        }
        return jdbcClient.sql("""
                        UPDATE subscription SET status = 'CANCELLED', grace_ends_at = NULL
                        WHERE id IN (:ids) AND status = 'PAST_DUE'
                          AND grace_ends_at + make_interval(secs => :delaySeconds) < :now
                        RETURNING id, provider_id
                        """)
                .param("ids", ids)
                .param("now", Timestamp.from(now))
                .param("delaySeconds", (double) delaySeconds)
                .query((rs, n) -> new CancelledRow((UUID) rs.getObject("id"), (UUID) rs.getObject("provider_id")))
                .list();
    }

    public record GraceCandidate(UUID id, UUID providerId, Instant graceEndsAt) {
    }

    /** Não-renovação alcançada: {@code ACTIVE/PAST_DUE} com {@code cancel_at_period_end} e período terminado → {@code CANCELLED}. */
    public List<CancelledRow> cancelNonRenewed(Instant now) {
        return jdbcClient.sql("""
                        UPDATE subscription SET status = 'CANCELLED', grace_ends_at = NULL
                        WHERE status IN ('ACTIVE', 'PAST_DUE') AND cancel_at_period_end AND current_period_end <= :now
                        RETURNING id, provider_id
                        """)
                .param("now", Timestamp.from(now))
                .query((rs, n) -> new CancelledRow((UUID) rs.getObject("id"), (UUID) rs.getObject("provider_id")))
                .list();
    }

    public record CancelledRow(UUID id, UUID providerId) {
    }

    private static final String SELECT = """
            SELECT id, provider_id, plan_id, status,
                   current_period_start, current_period_end, cancel_at_period_end, created_at, updated_at,
                   agreed_amount_cents, agreed_currency, payer_msisdn, payer_wallet, grace_ends_at
            FROM subscription
            """;

    private static Subscription mapRow(ResultSet rs, int rowNum) throws SQLException {
        return new Subscription(
                (UUID) rs.getObject("id"),
                (UUID) rs.getObject("provider_id"),
                (UUID) rs.getObject("plan_id"),
                SubscriptionStatus.valueOf(rs.getString("status")),
                toInstant(rs.getTimestamp("current_period_start")),
                toInstant(rs.getTimestamp("current_period_end")),
                rs.getBoolean("cancel_at_period_end"),
                toInstant(rs.getTimestamp("created_at")),
                toInstant(rs.getTimestamp("updated_at")),
                (Long) rs.getObject("agreed_amount_cents"),
                rs.getString("agreed_currency"),
                mapPayer(rs.getString("payer_msisdn"), rs.getString("payer_wallet")),
                toInstant(rs.getTimestamp("grace_ends_at")));
    }

    private static PayerAccount mapPayer(String msisdn, String wallet) {
        return msisdn == null ? null : new PayerAccount(Msisdn.parse(msisdn), MobileWallet.valueOf(wallet));
    }

    private static Instant toInstant(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toInstant();
    }
}
