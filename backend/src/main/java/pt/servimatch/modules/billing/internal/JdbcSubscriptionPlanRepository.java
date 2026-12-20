package pt.servimatch.modules.billing.internal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import pt.servimatch.modules.billing.PlanChanges;
import pt.servimatch.modules.billing.SubscriptionPlan;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public class JdbcSubscriptionPlanRepository {

    private static final String SELECT = """
            SELECT id, code, name, price_amount_cents, price_currency, billing_interval,
                   max_categories, max_areas, ranking_boost, has_badge, active
            FROM subscription_plan""";

    private final JdbcClient jdbcClient;

    public JdbcSubscriptionPlanRepository(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    public List<SubscriptionPlan> findActive() {
        return jdbcClient.sql("""
                        SELECT id, code, name, price_amount_cents, price_currency, billing_interval,
                               max_categories, max_areas, ranking_boost, has_badge, active
                        FROM subscription_plan
                        WHERE active = true
                        ORDER BY price_amount_cents ASC, code ASC
                        """)
                .query(JdbcSubscriptionPlanRepository::mapRow)
                .list();
    }

    public Optional<SubscriptionPlan> findById(UUID id) {
        return jdbcClient.sql("""
                        SELECT id, code, name, price_amount_cents, price_currency, billing_interval,
                               max_categories, max_areas, ranking_boost, has_badge, active
                        FROM subscription_plan
                        WHERE id = :id
                        """)
                .param("id", id)
                .query(JdbcSubscriptionPlanRepository::mapRow)
                .optional();
    }

    /**
     * Plano da subscrição que concede visibilidade agora: o literal único
     * {@link pt.servimatch.modules.billing.SubscriptionVisibilitySql} (estado, fim do período e graça,
     * contra o {@code now()} da base de dados), sem segunda cópia da regra. Não filtra {@code p.active} (D9).
     */
    public Optional<SubscriptionPlan> findInForceByProvider(UUID providerId, int visibilityToleranceSeconds) {
        return jdbcClient.sql("""
                        SELECT p.id, p.code, p.name, p.price_amount_cents, p.price_currency, p.billing_interval,
                               p.max_categories, p.max_areas, p.ranking_boost, p.has_badge, p.active
                        FROM subscription s JOIN subscription_plan p ON p.id = s.plan_id
                        WHERE s.provider_id = :providerId AND\s"""
                        + pt.servimatch.modules.billing.SubscriptionVisibilitySql.grantsVisibilityPredicate("s")
                        + " ORDER BY s.created_at DESC, s.id DESC LIMIT 1")
                .param("providerId", providerId)
                .param("visibilityToleranceSeconds", visibilityToleranceSeconds)
                .query(JdbcSubscriptionPlanRepository::mapRow)
                .optional();
    }

    public List<SubscriptionPlan> findAll() {
        return jdbcClient.sql(SELECT + " ORDER BY price_amount_cents ASC, code ASC")
                .query(JdbcSubscriptionPlanRepository::mapRow)
                .list();
    }

    /** Bloqueia a linha até ao fim da transação: duas edições concorrentes não se misturam nem duplicam a auditoria. */
    public Optional<SubscriptionPlan> findByCodeForUpdate(String code) {
        return jdbcClient.sql(SELECT + " WHERE code = :code FOR UPDATE")
                .param("code", code)
                .query(JdbcSubscriptionPlanRepository::mapRow)
                .optional();
    }

    /** Só os campos editáveis (ADR-0019 D9); a moeda e o intervalo nunca mudam aqui. */
    public void update(UUID id, PlanChanges changes) {
        jdbcClient.sql("""
                        UPDATE subscription_plan
                        SET name = :name, price_amount_cents = :price, max_categories = :maxCategories,
                            max_areas = :maxAreas, ranking_boost = :rankingBoost, has_badge = :hasBadge,
                            active = :active
                        WHERE id = :id
                        """)
                .param("id", id)
                .param("name", changes.name())
                .param("price", changes.priceAmountCents())
                .param("maxCategories", changes.maxCategories(), java.sql.Types.INTEGER)
                .param("maxAreas", changes.maxAreas(), java.sql.Types.INTEGER)
                .param("rankingBoost", changes.rankingBoost())
                .param("hasBadge", changes.hasBadge())
                .param("active", changes.active())
                .update();
    }

    private static SubscriptionPlan mapRow(java.sql.ResultSet rs, int rowNum) throws java.sql.SQLException {
        return new SubscriptionPlan(
                (UUID) rs.getObject("id"),
                rs.getString("code"),
                rs.getString("name"),
                rs.getLong("price_amount_cents"),
                rs.getString("price_currency"),
                rs.getString("billing_interval"),
                (Integer) rs.getObject("max_categories"),
                (Integer) rs.getObject("max_areas"),
                rs.getInt("ranking_boost"),
                rs.getBoolean("has_badge"),
                rs.getBoolean("active"));
    }
}
