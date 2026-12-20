package pt.servimatch.modules.billing;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Gestão administrativa dos planos existentes (ADR-0019). Não cria nem apaga planos (D9) e
 * nunca toca no preço acordado das subscrições (D8): um preço novo só vale para subscrições novas.
 */
public interface SubscriptionPlanAdministration {

    /** Todos os planos, incluindo inativos. */
    List<SubscriptionPlan> listAll();

    /**
     * Aplica {@code changes} ao plano {@code code} e regista a auditoria na mesma transação.
     * Um pedido idêntico ao estado atual não escreve nem audita.
     *
     * @return o plano resultante, ou vazio se o código não existir
     */
    Optional<SubscriptionPlan> update(String code, PlanChanges changes, UUID adminUserId);
}
