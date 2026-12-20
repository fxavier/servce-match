import type { ConflictGate } from './useConflictCooldown';

/**
 * Região viva sempre montada: leitores de ecrã só anunciam de forma fiável
 * alterações de texto numa região que já existia. Vazia, fica fora da vista.
 */
export function ConflictNotice({ gate }: { gate: ConflictGate }) {
  return (
    <p id={gate.messageId} role="status" aria-live="polite" className={gate.message ? 'text-body text-foreground' : 'sr-only'}>
      {gate.message}
    </p>
  );
}
