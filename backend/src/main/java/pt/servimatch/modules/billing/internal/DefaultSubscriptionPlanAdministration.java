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
        AuditMetadata.Builder metadata = AuditMetadata.builder()
                .put("code", before.code())
                .put("changed", String.join(",", changed));
        for (String field : changed) {
            metadata.put("from_" + field, valueOf(before, field));
            metadata.put("to_" + field, valueOf(changes, field));
        }
        auditLogWriter.record(adminUserId, ACTION, "subscription_plan", before.id(), metadata.build());
        return plans.findByCodeForUpdate(code);
    }

    /** Valor de um campo editável como texto para a auditoria; limite nulo = ilimitado. Nenhum campo é PII. */
    private static String valueOf(SubscriptionPlan plan, String field) {
        return switch (field) {
            case "name" -> plan.name();
            case "price" -> Long.toString(plan.priceAmountCents());
            case "maxCategories" -> limit(plan.maxCategories());
            case "maxAreas" -> limit(plan.maxAreas());
            case "rankingBoost" -> Integer.toString(plan.rankingBoost());
            case "hasBadge" -> Boolean.toString(plan.hasBadge());
            case "active" -> Boolean.toString(plan.active());
            default -> throw new IllegalArgumentException("unknown plan field: " + field);
        };
    }

    private static String valueOf(PlanChanges changes, String field) {
        return switch (field) {
            case "name" -> changes.name();
            case "price" -> Long.toString(changes.priceAmountCents());
            case "maxCategories" -> limit(changes.maxCategories());
            case "maxAreas" -> limit(changes.maxAreas());
            case "rankingBoost" -> Integer.toString(changes.rankingBoost());
            case "hasBadge" -> Boolean.toString(changes.hasBadge());
            case "active" -> Boolean.toString(changes.active());
            default -> throw new IllegalArgumentException("unknown plan field: " + field);
        };
    }

    private static String limit(Integer value) {
        return value == null ? "unlimited" : value.toString();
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
