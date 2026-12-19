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
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public class JdbcSubscriptionRepository {

    private final JdbcClient jdbcClient;

    public JdbcSubscriptionRepository(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    /**
     * Cria uma subscrição {@code PENDING}, ou devolve vazio se o prestador já
     * tiver uma não-terminal.
     *
     * <p>{@code ON CONFLICT DO NOTHING} sobre o índice parcial
     * {@code uq_subscription_provider_non_terminal}, e <b>não</b> um
     * {@code INSERT} que rebenta e se apanha: em Postgres uma violação de
     * restrição aborta a transação inteira, e qualquer consulta seguinte na
     * mesma transação falha com "current transaction is aborted". Um bloco
     * {@code catch} que tentasse ler a linha vencedora seria código morto.
     * Assim a corrida resolve-se sem exceção e a transação continua utilizável.
     */
    public Optional<Subscription> insertPending(UUID providerId, UUID planId, String gateway) {
        UUID id = UUID.randomUUID();
        int inserted = jdbcClient.sql("""
                        INSERT INTO subscription (id, provider_id, plan_id, status, gateway)
                        VALUES (:id, :providerId, :planId, 'PENDING', :gateway)
                        ON CONFLICT (provider_id) WHERE status IN ('PENDING', 'ACTIVE', 'PAST_DUE') DO NOTHING
                        """)
                .param("id", id)
                .param("providerId", providerId)
                .param("planId", planId)
                .param("gateway", gateway)
                .update();
        return inserted == 0 ? Optional.empty() : findById(id);
    }

    public Optional<Subscription> findById(UUID id) {
        return jdbcClient.sql(SELECT + " WHERE id = :id")
                .param("id", id)
                .query(JdbcSubscriptionRepository::mapRow)
                .optional();
    }

    /** Subscrição em estado não-terminal do prestador (no máximo uma, por constraint). */
    /**
     * Reaponta uma subscrição ainda {@code PENDING} ao plano e gateway
     * pedidos. A guarda {@code status = 'PENDING'} é parte da instrução: uma
     * subscrição já paga nunca muda de plano por um pedido de checkout — se
     * alguém a ativou entretanto, o {@code UPDATE} não aplica e devolve-se a
     * linha como está.
     */
    public Subscription repointPending(UUID id, UUID planId, String gateway) {
        jdbcClient.sql("UPDATE subscription SET plan_id = :planId, gateway = :gateway WHERE id = :id AND status = 'PENDING'")
                .param("planId", planId)
                .param("gateway", gateway)
                .param("id", id)
                .update();
        return findById(id).orElseThrow();
    }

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
     * {@code EXPIRED}/{@code CANCELLED} sem qualquer filtro — a decisão de
     * quem pode operar cabe a {@link #isVisibilityEligible} /
     * {@code hasActiveSubscription}, nunca a este método.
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

    public Optional<Subscription> findByGatewaySubscriptionId(String gateway, String gatewaySubscriptionId) {
        return jdbcClient.sql(SELECT + " WHERE gateway = :gateway AND gateway_subscription_id = :gatewaySubscriptionId")
                .param("gateway", gateway)
                .param("gatewaySubscriptionId", gatewaySubscriptionId)
                .query(JdbcSubscriptionRepository::mapRow)
                .optional();
    }

    public List<Subscription> findExpiredCandidates(Instant now) {
        return jdbcClient.sql(SELECT + " WHERE status = 'ACTIVE' AND current_period_end IS NOT NULL AND current_period_end < :now")
                .param("now", Timestamp.from(now))
                .query(JdbcSubscriptionRepository::mapRow)
                .list();
    }

    public List<Subscription> findByStatus(SubscriptionStatus status) {
        return jdbcClient.sql(SELECT + " WHERE status = :status")
                .param("status", status.name())
                .query(JdbcSubscriptionRepository::mapRow)
                .list();
    }

    public List<Subscription> findPastDueCandidates() {
        return jdbcClient.sql(SELECT + " WHERE status = 'PAST_DUE'")
                .query(JdbcSubscriptionRepository::mapRow)
                .list();
    }

    public Subscription attachGatewayIds(UUID id, String gatewayCustomerId, String gatewaySubscriptionId) {
        jdbcClient.sql("""
                        UPDATE subscription
                        SET gateway_customer_id = COALESCE(:customerId, gateway_customer_id),
                            gateway_subscription_id = COALESCE(:gatewaySubscriptionId, gateway_subscription_id)
                        WHERE id = :id
                        """)
                .param("customerId", gatewayCustomerId)
                .param("gatewaySubscriptionId", gatewaySubscriptionId)
                .param("id", id)
                .update();
        return findById(id).orElseThrow();
    }

    /**
     * Transição condicional: só aplica se o estado atual estiver em
     * {@code fromStatuses} — guarda de invariante contra eventos tardios
     * que tentem mover uma subscrição já terminal ({@code EXPIRED}/
     * {@code CANCELLED}) ou já no estado-alvo por outra via. Devolve
     * {@code true} apenas se a linha foi de facto alterada.
     */
    public boolean transition(UUID id, List<SubscriptionStatus> fromStatuses, SubscriptionStatus to,
                               Instant periodStart, Instant periodEnd, Boolean cancelAtPeriodEnd) {
        String placeholders = String.join(",", fromStatuses.stream().map(s -> "'" + s.name() + "'").toList());
        int updated = jdbcClient.sql("""
                        UPDATE subscription
                        SET status = :to,
                            current_period_start = COALESCE(:periodStart, current_period_start),
                            current_period_end = COALESCE(:periodEnd, current_period_end),
                            cancel_at_period_end = COALESCE(:cancelAtPeriodEnd, cancel_at_period_end),
                            grace_ends_at = CASE WHEN :to = 'PAST_DUE' THEN grace_ends_at ELSE NULL END
                        WHERE id = :id AND status IN (%s)
                        """.formatted(placeholders))
                .param("to", to.name())
                .param("periodStart", periodStart == null ? null : Timestamp.from(periodStart))
                .param("periodEnd", periodEnd == null ? null : Timestamp.from(periodEnd))
                .param("cancelAtPeriodEnd", cancelAtPeriodEnd)
                .param("id", id)
                .update();
        return updated > 0;
    }

    // --- ADR-0018: pagador, preço acordado, ciclo de renovação ---

    /**
     * Cria uma {@code PENDING} com o preço acordado = preço do plano neste
     * instante (D8) e o pagador (D5); vazio se o prestador já tiver uma
     * não-terminal ({@code ON CONFLICT DO NOTHING}, ver {@link #insertPending}).
     * {@code gateway} fica com o {@code DEFAULT} da base de dados.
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

    /** Reaponta uma {@code PENDING} ao plano, volta a fixar o preço acordado e o pagador (só se ainda {@code PENDING}). */
    public Subscription repointPending(UUID id, UUID planId, PayerAccount payer) {
        jdbcClient.sql("""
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
                .update();
        return findById(id).orElseThrow();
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
    public boolean applyFirstPayment(UUID id, Instant periodStart, Instant periodEnd) {
        return jdbcClient.sql("""
                        UPDATE subscription
                        SET status = 'ACTIVE', current_period_start = :start, current_period_end = :end, grace_ends_at = NULL
                        WHERE id = :id AND status = 'PENDING'
                        """)
                .param("id", id)
                .param("start", Timestamp.from(periodStart))
                .param("end", Timestamp.from(periodEnd))
                .update() > 0;
    }

    /**
     * Aplica o pagamento de um ciclo de renovação: só se o ciclo ainda for o
     * corrente ({@code current_period_end = cycleStart}, âncora fixa — D15).
     */
    public boolean applyRenewalPayment(UUID id, Instant cycleStart, Instant periodEnd) {
        return jdbcClient.sql("""
                        UPDATE subscription
                        SET status = 'ACTIVE', current_period_start = :start, current_period_end = :end, grace_ends_at = NULL
                        WHERE id = :id AND status IN ('ACTIVE', 'PAST_DUE') AND current_period_end = :start
                        """)
                .param("id", id)
                .param("start", Timestamp.from(cycleStart))
                .param("end", Timestamp.from(periodEnd))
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

    /** Fim da graça sem pagamento: {@code PAST_DUE → CANCELLED} (D14). Devolve (id, providerId) de cada linha. */
    public List<CancelledRow> cancelGraceExpired(Instant now) {
        return jdbcClient.sql("""
                        UPDATE subscription SET status = 'CANCELLED', grace_ends_at = NULL
                        WHERE status = 'PAST_DUE' AND grace_ends_at <= :now
                        RETURNING id, provider_id
                        """)
                .param("now", Timestamp.from(now))
                .query((rs, n) -> new CancelledRow((UUID) rs.getObject("id"), (UUID) rs.getObject("provider_id")))
                .list();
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
            SELECT id, provider_id, plan_id, status, gateway, gateway_customer_id, gateway_subscription_id,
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
                rs.getString("gateway"),
                rs.getString("gateway_customer_id"),
                rs.getString("gateway_subscription_id"),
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
