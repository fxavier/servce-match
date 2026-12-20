import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { Seo } from '../../components/Seo';
import { ErrorState } from '../../components/ui/ErrorState';
import { SkeletonText } from '../../components/ui/Skeleton';
import { PricingCard } from '../../features/subscriptions/PricingCard';
import { PushCheckout } from '../../features/subscriptions/PushCheckout';
import { SUBSCRIPTION_QUERY_KEY } from '../../features/subscriptions/pushFlow';
import { SubscriptionManager } from '../../features/subscriptions/SubscriptionManager';
import { toProblem } from '../../lib/problem';
import { services } from '../../services';
import type { SubscriptionPlan } from '../../services/types';

export function ProviderSubscriptionPage() {
  const [selectedPlan, setSelectedPlan] = useState<SubscriptionPlan | undefined>(undefined);
  const [checkoutInFlight, setCheckoutInFlight] = useState(false);

  const currentQuery = useQuery({
    queryKey: SUBSCRIPTION_QUERY_KEY,
    queryFn: () => services.subscriptions.current(),
  });

  const plansQuery = useQuery({
    queryKey: ['subscription-plans'],
    queryFn: () => services.subscriptions.listPlans(),
  });

  return (
    <div className="max-w-3xl">
      <Seo title="A minha subscrição" description="Estado da subscrição e planos disponíveis." />
      <h1 className="text-h2 font-display font-bold text-foreground">A minha subscrição</h1>

      {currentQuery.isLoading ? (
        <div className="mt-6">
          <SkeletonText lines={3} />
        </div>
      ) : currentQuery.error ? (
        <div className="mt-6">
          <ErrorState problem={toProblem(currentQuery.error)} onRetry={() => void currentQuery.refetch()} />
        </div>
      ) : currentQuery.data ? (
        <SubscriptionManager subscription={currentQuery.data} checkoutInFlight={checkoutInFlight} />
      ) : (
        <p className="mt-4 text-body text-muted">Ainda sem subscrição associada a este perfil.</p>
      )}

      <section className="mt-10">
        <h2 className="text-h2 font-display font-bold text-foreground">Mudar de plano</h2>

        {plansQuery.error ? (
          <div className="mt-6">
            <ErrorState problem={toProblem(plansQuery.error)} onRetry={() => void plansQuery.refetch()} />
          </div>
        ) : plansQuery.isLoading ? (
          <div className="mt-6">
            <SkeletonText lines={4} />
          </div>
        ) : plansQuery.data?.length === 0 ? (
          <p className="mt-4 text-body text-muted">Sem planos disponíveis de momento.</p>
        ) : (
          <div className="mt-6 grid gap-4 sm:grid-cols-3">
            {plansQuery.data?.map((plan) => (
              <div key={plan.id} className="flex flex-col gap-3">
                <PricingCard plan={plan} highlighted={plan.code === 'professional'} />
                <button
                  type="button"
                  onClick={() => setSelectedPlan(plan)}
                  aria-pressed={selectedPlan?.id === plan.id}
                  className="inline-flex h-10 items-center justify-center rounded-full border border-line text-sm font-medium text-foreground hover:border-orange-500/40"
                >
                  Escolher este plano
                </button>
              </div>
            ))}
          </div>
        )}

        {selectedPlan ? <PushCheckout key={selectedPlan.id} plan={selectedPlan} onPendingChange={setCheckoutInFlight} /> : null}
      </section>
    </div>
  );
}
