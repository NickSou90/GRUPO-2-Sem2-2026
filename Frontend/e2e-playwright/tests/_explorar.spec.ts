import { test } from '@playwright/test';
import { iniciarSesion, irA } from '../harness/e2e_ui';

test('explorar esfera', async ({ page }) => {
  await iniciarSesion(page, 'funcionario');
  await irA(page, 'Alta de turno', '/funcionario/alta-turno');
  await page.getByRole('textbox', { name: 'Hora de inicio' }).click();
  const d = page.getByRole('alertdialog');
  await d.getByRole('button', { name: 'PM', exact: true }).click();
  const visor = async () => (await d.ariaSnapshot()).split('\n').find((l) => l.includes(' : '));
  console.log('tras PM', await visor());
  const x = 592 + 128 + 104 * Math.sin(Math.PI / 3);
  const y = 348 + 128 - 104 * Math.cos(Math.PI / 3);
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x + 2, y + 1, { steps: 3 });
  await page.mouse.move(x, y, { steps: 3 });
  await page.mouse.up();
  await page.waitForTimeout(500);
  console.log('tras drag a 2', await visor());
  await page.mouse.click(592 + 128 + 104 * Math.sin((4 * Math.PI) / 6), 348 + 128 - 104 * Math.cos((4 * Math.PI) / 6));
  await page.waitForTimeout(500);
  console.log('tras click a 4', await visor());
});
