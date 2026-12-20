import { Field } from '../../../components/ui/Field';
import { Input } from '../../../components/ui/Input';
import { DistrictPicker } from '../../regions/DistrictPicker';

export interface StepAddressValue {
  line1: string;
  line2: string;
  city: string;
  provinceCode: string;
  regionCode: string;
}

export interface StepAddressProps {
  value: StepAddressValue;
  onChange: (patch: Partial<StepAddressValue>) => void;
  errors: Partial<Record<keyof StepAddressValue, string>>;
}

/**
 * O distrito vem de `GET /v1/regions`. O backend não geocodifica nem a API
 * devolve coordenadas por distrito, pelo que o pedido segue sem `location`
 * (o pino no mapa fica adiado — ver plano 006).
 */
export function StepAddress({ value, onChange, errors }: StepAddressProps) {
  return (
    <div className="flex flex-col gap-5">
      <div>
        <h2 className="text-h2 font-display font-bold text-foreground">Onde é o serviço?</h2>
        <p className="mt-2 text-body text-muted">A morada exata só é partilhada com o prestador depois de aceitar uma proposta.</p>
      </div>

      <DistrictPicker
        idPrefix="wizard"
        value={{ provinceCode: value.provinceCode, regionCode: value.regionCode }}
        onChange={(next) => onChange(next)}
        error={errors.regionCode ?? errors.provinceCode}
      />

      <Field id="wizard-line1" label="Rua/avenida e bairro" required error={errors.line1}>
        <Input
          id="wizard-line1"
          value={value.line1}
          onChange={(event) => onChange({ line1: event.target.value })}
          invalid={Boolean(errors.line1)}
          placeholder="Av. Julius Nyerere, bairro da Polana"
        />
      </Field>

      <Field id="wizard-line2" label="Ponto de referência" hint="Opcional. Ex.: junto à farmácia.">
        <Input id="wizard-line2" value={value.line2} onChange={(event) => onChange({ line2: event.target.value })} />
      </Field>

      <Field id="wizard-city" label="Localidade" required error={errors.city}>
        <Input id="wizard-city" value={value.city} onChange={(event) => onChange({ city: event.target.value })} invalid={Boolean(errors.city)} />
      </Field>
    </div>
  );
}
