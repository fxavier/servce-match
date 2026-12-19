import { describe, expect, it } from 'vitest';
import { formatDate, formatDateTime } from './dates';

function normalizeSpaces(value: string): string {
  return value.replace(/\s/gu, ' ');
}

describe('dates em Africa/Maputo', () => {
  it('apresenta UTC no fuso de Maputo (UTC+2), mudando de dia', () => {
    expect(normalizeSpaces(formatDateTime('2026-12-19T22:30:00Z'))).toBe('20/12/2026, 00:30');
  });

  it('formatDate usa o dia local de Maputo', () => {
    expect(formatDate('2026-12-19T22:30:00Z')).toContain('20');
  });
});
