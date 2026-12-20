import type { ConflictGate } from './useConflictCooldown';

/** Aviso anunciado a leitores de ecrã (região viva); o texto só muda por minuto para não ser ruidoso. */
export function ConflictNotice({ gate }: { gate: ConflictGate }) {
  if (!gate.message) return null;
  return (
    <p id={gate.messageId} role="status" aria-live="polite" className="text-body text-foreground">
      {gate.message}
    </p>
  );
}
