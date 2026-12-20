import { expect, test } from '@playwright/test';

/**
 * Prestador subscreve por push de carteira móvel (ADR-0018): escolhe o plano,
 * escreve o número, vê "Confirme o pagamento no telemóvel" com o número
 * mascarado, e a página passa a "Ativa" quando o servidor (mock) confirma.
 */
test('prestador paga a subscrição por push e vê o estado Ativa', async ({ page }) => {
  const email = `prestador.e2e+${Date.now()}@example.com`;

  await page.goto('/registar');
  await page.getByLabel(/^nome/i).fill('Rita Nogueira');
  await page.getByLabel(/^email/i).fill(email);
  await page.getByLabel(/^password/i).fill('ServiMatch2026!');
  await page.getByLabel(/^confirmar password/i).fill('ServiMatch2026!');
  await page.getByRole('radio', { name: /sou prestador/i }).click();
  await page.getByRole('button', { name: /criar conta/i }).click();
  await expect(page.getByRole('link', { name: /painel do prestador/i })).toBeVisible({ timeout: 10_000 });

  await page.goto('/pro/subscricao');
  await expect(page.getByRole('heading', { name: /a minha subscrição/i })).toBeVisible();
  await expect(page.locator('body')).not.toContainText(/stripe|multibanco/i);

  await page.getByRole('button', { name: /escolher este plano/i }).nth(1).click();
  await expect(page.getByRole('radio')).toHaveCount(3);

  await page.getByLabel(/número de telemóvel/i).fill('841234512');
  await expect(page.getByRole('radio', { name: 'M-Pesa' })).toBeChecked();
  await page.getByRole('button', { name: /^pagar/i }).click();

  await expect(page.getByText(/confirme o pagamento no telemóvel/i)).toBeVisible();
  await expect(page.getByText(/84 ••• ••12/).first()).toBeVisible();
  await expect(page.locator('body')).not.toContainText('841234512');

  await expect(page.getByText(/subscrição ativa/i)).toBeVisible({ timeout: 15_000 });
});
