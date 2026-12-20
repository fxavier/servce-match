import { Seo } from '../../components/Seo';
import { AdminPaymentReviewsConsole } from '../../features/admin/AdminPaymentReviewsConsole';

/** `/admin/pagamentos` — pagamentos marcados para revisão manual (ADR-0018 D16). A autoridade é o servidor (`ADMIN`). */
export function AdminPaymentReviewsPage() {
  return (
    <div className="mx-auto max-w-5xl px-5 py-10 sm:px-8 lg:px-10">
      <Seo title="Pagamentos em revisão" description="Revê e resolve pagamentos marcados para revisão manual." canonicalPath="/admin/pagamentos" />
      <p className="font-mono text-eyebrow tracking-[0.08em] text-muted">ADMINISTRAÇÃO</p>
      <h1 className="mt-1 text-h2 font-display font-bold text-foreground">Pagamentos em revisão</h1>
      <div className="mt-8">
        <AdminPaymentReviewsConsole />
      </div>
    </div>
  );
}
