import { expect, test } from '@playwright/test';

test('a visitor can leave an email', async ({ page }) => {
  await page.goto('/');
  await page.getByLabel(/Want to know/).fill('ann@example.com');
  await page.getByRole('button', { name: 'Tell me' }).click();
  await expect(page.getByRole('status')).toContainText('You are on the list');
});

test('the server refuses junk and then too many tries', async ({ request }) => {
  const from = { 'cf-connecting-ip': `10.0.0.${Date.now() % 250}` };
  expect((await request.get('/api/signup', { headers: from })).status()).toBe(405);
  expect((await request.post('/api/signup', { data: { email: 'nope' }, headers: from })).status()).toBe(400);
  expect((await request.post('/api/signup', { data: 'null', headers: { ...from, 'content-type': 'application/json' } })).status()).toBe(400);
  expect((await request.get('/api/room/zz')).status()).toBe(404);
  expect((await request.get('/api/room/K7M2P')).status()).toBe(426);
  const many = await Promise.all(Array.from({ length: 12 }, () => request.post('/api/signup', { data: { email: 'bob@example.com' }, headers: from })));
  expect(many.some(r => r.status() === 429)).toBe(true);
});
