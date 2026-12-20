package pt.servimatch.modules.billing.internal;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pt.servimatch.modules.billing.PlanChanges;
import pt.servimatch.modules.billing.SubscriptionPlan;
import pt.servimatch.modules.billing.SubscriptionPlanAdministration;
import pt.servimatch.platform.audit.AuditLogWriter;
import pt.servimatch.platform.audit.AuditMetadata;

import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.UUID;

@Service
public class DefaultSubscriptionPlanAdministration implements SubscriptionPlanAdministration {

    static final String ACTION = "subscription_plan.updated";

    private final JdbcSubscriptionPlanRepository plans;
    private final AuditLogWriter auditLogWriter;

    public DefaultSubscriptionPlanAdministration(JdbcSubscriptionPlanRepository plans, AuditLogWriter auditLogWriter) {
        this.plans = plans;
        this.auditLogWriter = auditLogWriter;
    }

    @Override
    @Transactional(readOnly = true)
    public List<SubscriptionPlan> listAll() {
        return plans.findAll();
    }

    @Override
    @Transactional
    public Optional<SubscriptionPlan> update(String code, PlanChanges changes, UUID adminUserId) {
        Optional<SubscriptionPlan> current = plans.findByCodeForUpdate(code);
        if (current.isEmpty()) {
            return Optional.empty();
        }
        SubscriptionPlan before = current.get();
        List<String> changed = changedFields(before, changes);
        if (changed.isEmpty()) {
            return current;
        }
        plans.update(before.id(), changes);
        auditLogWriter.record(adminUserId, ACTION, "subscription_plan", before.id(), AuditMetadata.builder()
                .put("code", before.code())
                .put("changed", String.join(",", changed))
                .put("from_price", before.priceAmountCents())
                .put("to_price", changes.priceAmountCents())
                .build());
        return plans.findByCodeForUpdate(code);
    }

    private static List<String> changedFields(SubscriptionPlan plan, PlanChanges changes) {
        List<String> changed = new ArrayList<>();
        addIf(changed, "name", !plan.name().equals(changes.name()));
        addIf(changed, "price", plan.priceAmountCents() != changes.priceAmountCents());
        addIf(changed, "maxCategories", !Objects.equals(plan.maxCategories(), changes.maxCategories()));
        addIf(changed, "maxAreas", !Objects.equals(plan.maxAreas(), changes.maxAreas()));
        addIf(changed, "rankingBoost", plan.rankingBoost() != changes.rankingBoost());
        addIf(changed, "hasBadge", plan.hasBadge() != changes.hasBadge());
        addIf(changed, "active", plan.active() != changes.active());
        return changed;
    }

    private static void addIf(List<String> changed, String field, boolean differs) {
        if (differs) {
            changed.add(field);
        }
    }
}
