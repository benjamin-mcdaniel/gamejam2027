import { describe, expect, test } from 'vitest';
import { rng, seedFrom } from '../src/core/rng';
import { HOVER, KNOCK_DOWN, ROOM_RADIUS, hurt, start, step, type Input, type Walker } from '../src/core/move';
import { placeStones } from '../src/core/sampleRoom';

const still: Input = { forward: 0, right: 0, turn: 0, jump: false, mount: false };

describe('seeds', () => {
  test('the same seed gives the same numbers', () => {
    const a = rng(42), b = rng(42);
    expect(Array.from({ length: 20 }, a)).toEqual(Array.from({ length: 20 }, b));
  });
  test('numbers stay from 0 up to 1', () => {
    const r = rng(7);
    for (let i = 0; i < 5000; i++) { const n = r(); expect(n >= 0 && n < 1).toBe(true); }
  });
  test('different room codes give different seeds', () => {
    expect(seedFrom('ABCDE')).not.toBe(seedFrom('ABCDF'));
  });
});

const go = (w: Walker, input: Partial<Input>, seconds: number, solids: Parameters<typeof step>[3] = []) => {
  for (let t = 0; t < Math.round(seconds * 60); t++) w = step(w, { ...still, ...input }, 1 / 60, solids);
  return w;
};
const moved = (w: Walker) => Math.hypot(w.x, w.z);

describe('movement (D-13)', () => {
  test('no input, no movement', () => expect(go(start(1, 2, 3), {}, 1)).toEqual(start(1, 2, 3)));
  test('runs 7 yards a second', () => expect(moved(go(start(), { forward: 1 }, 2))).toBeCloseTo(14, 1));
  test('strafes at full speed without turning', () => {
    const w = go(start(), { right: 1 }, 1);
    expect(w.x).toBeCloseTo(7, 1); expect(w.facing).toBe(0);
  });
  test('diagonal is not faster', () => expect(moved(go(start(), { forward: 1, right: 1 }, 1))).toBeCloseTo(7, 1));
  test('walks backward at 4.5 yards a second', () => expect(moved(go(start(), { forward: -1 }, 1))).toBeCloseTo(4.5, 1));
  test('forward follows the way you face', () => { const w = go(start(0, 0, Math.PI / 2), { forward: 1 }, 1); expect(w.x).toBeCloseTo(-7, 1); expect(w.z).toBeCloseTo(0, 5); });
  test('jumps up, lands, and can jump again', () => {
    let w = step(start(), { ...still, jump: true }, 1 / 60, []), top = 0, frames = 0;
    while (w.y > 0 && frames++ < 200) { top = Math.max(top, w.y); w = step(w, still, 1 / 60, []); }
    expect(top).toBeGreaterThan(1.4); expect(top).toBeLessThan(1.9);
    expect(frames / 60).toBeGreaterThan(0.6); expect(frames / 60).toBeLessThan(1);
    expect(step(w, { ...still, jump: true }, 1 / 60, []).y).toBeGreaterThan(0);
  });
  test('no momentum: let go in the air and you stop sideways at once', () => {
    let w = go(step(start(), { ...still, forward: 1, jump: true }, 1 / 60, []), { forward: 1 }, 0.2);
    const z = w.z; w = go(w, {}, 0.2);
    expect(w.y).toBeGreaterThan(0); expect(w.z).toBe(z);
  });
  test('you can change direction in the air', () => {
    const w = go(step(start(), { ...still, forward: 1, jump: true }, 1 / 60, []), { right: 1 }, 0.3);
    expect(w.y).toBeGreaterThan(0); expect(w.x).toBeCloseTo(2.1, 1);
  });
  test('you can turn in the air', () => {
    const w = go(step(start(), { ...still, jump: true }, 1 / 60, []), { turn: 1 }, 0.3);
    expect(w.facing).not.toBe(0);
  });
});

describe('levitation (D-14)', () => {
  const up = (w = start()) => go(step(w, { ...still, mount: true }, 1 / 60, []), {}, 1);
  test('raises you off the ground', () => { const w = up(); expect(w.mounted).toBe(true); expect(w.y).toBeCloseTo(HOVER, 1); });
  test('is exactly 100% faster', () => expect(moved(go(up(), { forward: 1 }, 1.5))).toBeCloseTo(21, 1));
  test('ends when asked, and you come down', () => { const w = go(step(up(), { ...still, mount: true }, 1 / 60, []), {}, 1); expect(w.mounted).toBe(false); expect(w.y).toBe(0); });
  test('a small hit does not end it', () => expect(hurt(up(), KNOCK_DOWN * 0.5).mounted).toBe(true));
  test('enough damage in a short time does', () => { const w = hurt(hurt(up(), KNOCK_DOWN * 0.5), KNOCK_DOWN * 0.5); expect(w.mounted).toBe(false); expect(go(w, {}, 1).y).toBe(0); });
  test('small hits far apart do not add up', () => expect(hurt(go(hurt(up(), KNOCK_DOWN * 0.6), {}, 6), KNOCK_DOWN * 0.6).mounted).toBe(true));
  test('damage on foot changes nothing', () => expect(hurt(start(), 1).mounted).toBe(false));
});

describe('staying inside', () => {
  test('nobody leaves the room, sinks or ends up inside a stone, on 200 seeds', () => {
    for (let seed = 1; seed <= 200; seed++) {
      const r = rng(seed), stones = placeStones(seed);
      let w = start(), input = still;
      for (let i = 0; i < 1500; i++) {
        if (i % 20 === 0) input = { forward: Math.round(r() * 2 - 1), right: Math.round(r() * 2 - 1), turn: r() * 2 - 1, jump: r() < 0.2, mount: false };
        w = step(w, { ...input, mount: r() < 0.005 }, 1 / 30, stones);
        if (r() < 0.01) w = hurt(w, r() * 0.3);
        expect(w.y, `seed ${seed}`).toBeGreaterThanOrEqual(0);
      }
      expect(moved(w), `seed ${seed}`).toBeLessThanOrEqual(ROOM_RADIUS + 1e-6);
      for (const s of stones) expect(Math.hypot(w.x - s.x, w.z - s.z), `seed ${seed}`).toBeGreaterThanOrEqual(s.r - 1e-6);
    }
  });
});

describe('sample room', () => {
  test('the start is always clear and stones never touch, on 500 seeds', () => {
    for (let seed = 1; seed <= 500; seed++) {
      const stones = placeStones(seed);
      expect(stones.length, `seed ${seed}`).toBeGreaterThan(5);
      stones.forEach((a, i) => {
        expect(Math.hypot(a.x, a.z), `seed ${seed}`).toBeGreaterThan(a.r + 3);
        for (const b of stones.slice(i + 1)) expect(Math.hypot(a.x - b.x, a.z - b.z), `seed ${seed}`).toBeGreaterThan(a.r + b.r);
      });
    }
  });
});
