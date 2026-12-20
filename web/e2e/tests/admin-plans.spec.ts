import { expect, test } from '@playwright/test';
import { SEED_ADMIN_EMAIL } from '../fixtures.js';

test('administrador edita o preço de um plano e vê-o na lista', async ({ page }) => {
  await page.goto('/entrar');
  await page.getByLabel(/^email/i).fill(SEED_ADMIN_EMAIL);
  await page.getByLabel(/^password/i).fill('QualquerPassword123!');
  await page.getByRole('button', { name: /^entrar$/i }).click();
  await expect(page).toHaveURL(/\/admin$/, { timeout: 10_000 });

  await page.getByRole('link', { name: /planos de subscrição/i }).click();
  await expect(page.getByRole('heading', { name: /planos de subscrição/i })).toBeVisible();
  await expect(page.getByText('Legacy', { exact: true })).toBeVisible();
  await expect(page.getByText('Inativo', { exact: true })).toBeVisible();

  const row = page.getByRole('listitem').filter({ hasText: 'Basic' });
  await row.getByRole('button', { name: /editar/i }).click();

  // Abaixo de 10 MT: bloqueado no cliente.
  await page.getByLabel(/preço mensal/i).fill('5');
  await page.getByRole('button', { name: /guardar plano/i }).click();
  await expect(page.getByText('O preço mínimo é 10 MT.')).toBeVisible();

  await page.getByLabel(/preço mensal/i).fill('650,00');
  await page.getByRole('button', { name: /guardar plano/i }).click();
  await expect(page.getByText(/plano guardado/i)).toBeVisible();
  await expect(row.getByText(/650,00\s*MTn/)).toBeVisible();
});
