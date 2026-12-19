import { ErrorState } from '../../components/ui/ErrorState';
import { Field } from '../../components/ui/Field';
import { Select } from '../../components/ui/Select';
import { SkeletonText } from '../../components/ui/Skeleton';
import { toProblem } from '../../lib/problem';
import { provinceOf, useRegions } from './useRegions';

export interface DistrictSelection {
  /** Código do distrito (P-code admin2); vazio = por escolher. */
  regionCode: string;
  /** Código ISO 3166-2:MZ da província; vazio = por escolher. */
  provinceCode: string;
}

export interface DistrictPickerProps {
  idPrefix: string;
  value: DistrictSelection;
  onChange: (value: DistrictSelection) => void;
  error?: string;
}

/** Província, depois distrito — ambos vindos de `GET /v1/regions`, nunca de uma lista local. */
export function DistrictPicker({ idPrefix, value, onChange, error }: DistrictPickerProps) {
  const regionsQuery = useRegions();

  if (regionsQuery.isLoading) return <SkeletonText lines={2} />;
  if (regionsQuery.error) {
    return <ErrorState problem={toProblem(regionsQuery.error)} onRetry={() => void regionsQuery.refetch()} />;
  }

  const provinces = regionsQuery.data ?? [];
  const provinceCode = value.provinceCode || provinceOf(provinces, value.regionCode)?.code || '';
  const districts = provinces.find((province) => province.code === provinceCode)?.districts ?? [];

  return (
    <div className="grid gap-4 sm:grid-cols-2">
      <Field id={`${idPrefix}-province`} label="Província" required>
        <Select
          id={`${idPrefix}-province`}
          value={provinceCode}
          onChange={(event) => onChange({ provinceCode: event.target.value, regionCode: '' })}
        >
          <option value="">Escolha a província</option>
          {provinces.map((province) => (
            <option key={province.code} value={province.code}>
              {province.name}
            </option>
          ))}
        </Select>
      </Field>
      <Field id={`${idPrefix}-district`} label="Distrito" required error={error}>
        <Select
          id={`${idPrefix}-district`}
          value={value.regionCode}
          disabled={provinceCode === ''}
          onChange={(event) => onChange({ provinceCode, regionCode: event.target.value })}
          invalid={Boolean(error)}
        >
          <option value="">Escolha o distrito</option>
          {districts.map((district) => (
            <option key={district.code} value={district.code}>
              {district.name}
            </option>
          ))}
        </Select>
      </Field>
    </div>
  );
}
