import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { useState } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { jsonResponse, problemResponse } from '../../test/mockFetch';
import { renderWithProviders } from '../../test/renderWithProviders';
import { DistrictPicker, type DistrictSelection } from './DistrictPicker';

const PROVINCES = [
  {
    code: 'MZ-MPM',
    name: 'Cidade de Maputo',
    districts: [
      { code: 'MOZ.011.001', name: 'KaMpfumo' },
      { code: 'MOZ.011.002', name: 'Nlhamankulu' },
    ],
  },
  { code: 'MZ-S', name: 'Sofala', districts: [{ code: 'MOZ.009.001', name: 'Beira' }] },
];

function Harness({ onChange }: { onChange: (value: DistrictSelection) => void }) {
  const [value, setValue] = useState<DistrictSelection>({ regionCode: '', provinceCode: '' });
  return (
    <DistrictPicker
      idPrefix="t"
      value={value}
      onChange={(next) => {
        setValue(next);
        onChange(next);
      }}
    />
  );
}

describe('DistrictPicker', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('filtra os distritos pela província escolhida e emite {regionCode, provinceCode}', async () => {
    vi.stubGlobal('fetch', vi.fn(() => jsonResponse(PROVINCES)));
    const onChange = vi.fn();
    renderWithProviders(<Harness onChange={onChange} />);
    const user = userEvent.setup();

    const province = await screen.findByLabelText(/^Província/);
    const district = screen.getByLabelText(/^Distrito/);
    expect(district).toBeDisabled();

    await user.selectOptions(province, 'MZ-MPM');
    expect(screen.getByRole('option', { name: 'KaMpfumo' })).toBeInTheDocument();
    expect(screen.queryByRole('option', { name: 'Beira' })).toBeNull();
    expect(onChange).toHaveBeenLastCalledWith({ provinceCode: 'MZ-MPM', regionCode: '' });

    await user.selectOptions(screen.getByLabelText(/^Distrito/), 'MOZ.011.001');
    expect(onChange).toHaveBeenLastCalledWith({ provinceCode: 'MZ-MPM', regionCode: 'MOZ.011.001' });
  });

  it('limpa o distrito ao mudar de província', async () => {
    vi.stubGlobal('fetch', vi.fn(() => jsonResponse(PROVINCES)));
    const onChange = vi.fn();
    renderWithProviders(<Harness onChange={onChange} />);
    const user = userEvent.setup();

    await user.selectOptions(await screen.findByLabelText(/^Província/), 'MZ-MPM');
    await user.selectOptions(screen.getByLabelText(/^Distrito/), 'MOZ.011.002');
    await user.selectOptions(screen.getByLabelText(/^Província/), 'MZ-S');
    expect(onChange).toHaveBeenLastCalledWith({ provinceCode: 'MZ-S', regionCode: '' });
  });

  it('mostra o estado de erro quando a lista não carrega', async () => {
    vi.stubGlobal('fetch', vi.fn(() => problemResponse(429, 'https://errors.servimatch.pt/rate-limited', 'Limite excedido.')));
    renderWithProviders(<Harness onChange={vi.fn()} />);
    expect(await screen.findByRole('alert')).toBeInTheDocument();
  });
});
