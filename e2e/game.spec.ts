import { expect, test, type Page } from '@playwright/test';

const world = (p: Page) => p.locator('#world');
const spot = async (p: Page, who: 'me' | 'others' = 'me') => (await world(p).getAttribute(`data-${who}`)) ?? '';
function watch(p: Page) { const bad: string[] = []; p.on('pageerror', e => bad.push(e.message)); p.on('console', m => { if (m.type() === 'error') bad.push(m.text()); }); return bad; }

// The test machine has no graphics card, so draw as little as possible.
const small = { viewport: { width: 640, height: 400 }, storageState: { cookies: [], origins: [{ origin: 'http://localhost:8787', localStorage: [{ name: 'game-settings', value: '{"quality":"low"}' }] }] } };
test.use(small);

test('menu works with the keyboard alone', async ({ page }) => {
  const bad = watch(page);
  await page.goto('/play/');
  await expect(page.getByRole('heading', { name: 'Scryer' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Play solo/ })).toBeFocused();
  await page.keyboard.press('ArrowDown');
  await expect(page.getByRole('button', { name: /Play with friends/ })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { name: 'Play with friends' })).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('heading', { name: 'Scryer' })).toBeVisible();
  expect(bad).toEqual([]);
});

test('settings are remembered', async ({ page }) => {
  await page.goto('/play/');
  await page.getByRole('button', { name: 'Settings' }).click();
  await page.getByLabel('Large').check();
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('data-text', 'large');
});

test('solo: run, jump, levitate, get knocked down, go back', async ({ page }) => {
  const bad = watch(page);
  await page.goto('/play/');
  await page.getByRole('button', { name: /Play solo/ }).click();
  await expect.poll(() => spot(page)).toBe('0.0,0.0');
  await page.keyboard.down('KeyW');
  await expect.poll(async () => Number((await spot(page)).split(',')[1])).toBeLessThan(-1);
  await page.keyboard.up('KeyW');
  const height = async () => Number(await world(page).getAttribute('data-height'));
  await page.keyboard.down('Space'); await expect.poll(height).toBeGreaterThan(0.3); await page.keyboard.up('Space');
  await expect.poll(height).toBe(0);
  await page.keyboard.press('KeyF'); await expect.poll(height).toBeGreaterThan(0.8);
  await page.keyboard.press('KeyH'); await page.keyboard.press('KeyH'); await page.keyboard.press('KeyH');
  await expect.poll(height).toBe(0);
  await page.keyboard.press('Escape');
  await expect(page.getByRole('button', { name: /Play solo/ })).toBeVisible();
  await expect(world(page)).toBeHidden();
  expect(bad).toEqual([]);
});

test('two browsers share a room and see each other move and leave', async ({ browser }) => {
  const a = await (await browser.newContext(small)).newPage(), b = await (await browser.newContext(small)).newPage();
  await a.goto('/play/');
  await a.getByRole('button', { name: /Play with friends/ }).click();
  await a.getByRole('button', { name: /Start a room/ }).click();
  const code = (await a.getByRole('button', { name: /^Room/ }).textContent())!.match(/Room (\w{5})/)![1];
  await expect(a.locator('#players')).toHaveText('Only you so far');
  await b.goto(`/play/#join-${code}`);
  await expect(a.locator('#players')).toHaveText('2 players here');
  await expect(b.locator('#players')).toHaveText('2 players here');
  await expect.poll(() => spot(a, 'others')).not.toBe('');
  const before = await spot(a, 'others');
  await b.keyboard.down('KeyD'); await b.waitForTimeout(700); await b.keyboard.up('KeyD');
  await expect.poll(async () => (await spot(a, 'others')) === (await spot(b))).toBe(true);
  expect(await spot(a, 'others')).not.toBe(before);
  await b.close();
  await expect(a.locator('#players')).toHaveText('Only you so far');
});

test('a wrong room code is explained', async ({ page }) => {
  await page.goto('/play/');
  await page.getByRole('button', { name: /Play with friends/ }).click();
  await page.getByLabel('Room code').fill('12');
  await page.getByRole('button', { name: 'Join' }).click();
  await expect(page.getByRole('alert')).toContainText('5 letters');
});
