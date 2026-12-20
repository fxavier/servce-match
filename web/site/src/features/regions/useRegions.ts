import { useQuery } from '@tanstack/react-query';
import { services } from '../../services';
import type { Province } from '../../services/types';

/** Dado de referência (o servidor envia `max-age` de 1 dia): nunca fica obsoleto durante a sessão. */
export function useRegions() {
  return useQuery({
    queryKey: ['regions'],
    queryFn: () => services.regions.list(),
    staleTime: Infinity,
  });
}

/** Nome do distrito a partir do código, para apresentação. */
export function districtName(provinces: Province[] | undefined, regionCode: string | undefined): string | undefined {
  if (!provinces || !regionCode) return undefined;
  for (const province of provinces) {
    const district = province.districts.find((candidate) => candidate.code === regionCode);
    if (district) return district.name;
  }
  return undefined;
}

/** Província a que um distrito pertence. */
export function provinceOf(provinces: Province[] | undefined, regionCode: string | undefined): Province | undefined {
  return provinces?.find((province) => province.districts.some((district) => district.code === regionCode));
}

/** Devolve o código só se for um distrito conhecido (ex. vindo de `?zona=`); senão vazio, para a validação obrigatória aparecer. */
export function knownRegionCode(provinces: Province[], regionCode: string): string {
  return districtName(provinces, regionCode) === undefined ? '' : regionCode;
}
