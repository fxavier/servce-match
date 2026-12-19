import { describe, expect, it } from 'vitest';
import { knownRegionCode } from './useRegions';

const PROVINCES = [{ code: 'MZ-MPM', name: 'Cidade de Maputo', districts: [{ code: 'MOZ.011.001', name: 'KaMpfumo' }] }];

describe('knownRegionCode', () => {
  it('mantém um distrito conhecido', () => {
    expect(knownRegionCode(PROVINCES, 'MOZ.011.001')).toBe('MOZ.011.001');
  });
  it('limpa um código desconhecido ou vazio', () => {
    expect(knownRegionCode(PROVINCES, 'lisboa')).toBe('');
    expect(knownRegionCode(PROVINCES, '')).toBe('');
  });
});
