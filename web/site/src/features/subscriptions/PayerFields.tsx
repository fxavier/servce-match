import { useState } from 'react';
import { Field } from '../../components/ui/Field';
import { Input } from '../../components/ui/Input';
import type { PaymentWallet } from '../../services/types';
import { COUNTRY_PREFIX, WALLET_OPTIONS, onlyDigits, walletForDigits } from './payer';

export interface PayerValue {
  /** Os 9 dígitos escritos pelo utilizador (sem +258). */
  digits: string;
  wallet: PaymentWallet | undefined;
}

export interface PayerFieldsProps {
  /** Prefixo único dos ids (permite dois formulários na mesma página). */
  id: string;
  numberLabel: string;
  value: PayerValue;
  onChange: (value: PayerValue) => void;
  error?: string;
  hint?: string;
  required?: boolean;
}

/**
 * Número pagador + carteira (M-Pesa/e-Mola/mKesh, ledger D22). A carteira é
 * sugerida pelo prefixo até o utilizador a escolher à mão (portabilidade — D5).
 */
export function PayerFields({ id, numberLabel, value, onChange, error, hint, required }: PayerFieldsProps) {
  const [walletTouched, setWalletTouched] = useState(false);

  function handleDigits(raw: string) {
    const digits = onlyDigits(raw);
    const suggested = walletForDigits(digits);
    onChange({ digits, wallet: !walletTouched && suggested ? suggested : value.wallet });
  }

  return (
    <>
      <Field id={`${id}-number`} label={numberLabel} required={required} error={error} hint={hint}>
        <div className="flex items-center gap-2">
          <span aria-hidden="true" className="font-mono text-body text-muted">
            {COUNTRY_PREFIX}
          </span>
          <Input
            id={`${id}-number`}
            inputMode="numeric"
            autoComplete="off"
            maxLength={9}
            value={value.digits}
            onChange={(event) => handleDigits(event.target.value)}
            invalid={Boolean(error)}
            placeholder="841234567"
          />
        </div>
      </Field>

      <fieldset>
        <legend className="text-sm font-medium text-foreground">Carteira móvel</legend>
        <div className="mt-2 flex flex-wrap gap-4">
          {WALLET_OPTIONS.map((option) => (
            <label key={option.value} className="flex min-h-11 items-center gap-2 text-body text-foreground">
              <input
                type="radio"
                name={`${id}-wallet`}
                value={option.value}
                checked={value.wallet === option.value}
                onChange={() => {
                  setWalletTouched(true);
                  onChange({ ...value, wallet: option.value });
                }}
              />
              {option.label}
            </label>
          ))}
        </div>
      </fieldset>
    </>
  );
}
