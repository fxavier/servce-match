import { Seo } from '../../components/Seo';
import { AdminPlansConsole } from '../../features/admin/AdminPlansConsole';

/** `/admin/planos` — gestão dos planos de subscrição (ADR-0019). A autoridade é o servidor (`ADMIN`). */
export function AdminPlansPage() {
  return (
    <div className="mx-auto max-w-4xl px-5 py-10 sm:px-8 lg:px-10">
      <Seo title="Planos de subscrição" description="Edita preços e limites dos planos." canonicalPath="/admin/planos" />
      <p className="font-mono text-eyebrow tracking-[0.08em] text-muted">ADMINISTRAÇÃO</p>
      <h1 className="mt-1 text-h2 font-display font-bold text-foreground">Planos de subscrição</h1>
      <div className="mt-8">
        <AdminPlansConsole />
      </div>
    </div>
  );
}
