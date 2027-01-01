import { describe, expect, test } from 'vitest';
import { rng, seedFrom } from '../src/core/rng';
import { ROOM_RADIUS, step, type Input, type Walker } from '../src/core/move';
import { placeStones } from '../src/core/sampleRoom';

const still: Input = { forward: 0, right: 0, turn: 0 };
const at = (x = 0, z = 0, facing = 0): Walker => ({ x, z, facing });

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

describe('walking', () => {
  test('no input, no movement', () => expect(step(at(1, 2, 3), still, 0.1, 'behind', [])).toEqual(at(1, 2, 3)));
  test('behind view: forward follows the way you face', () => {
    const w = step(at(0, 0, Math.PI / 2), { ...still, forward: 1 }, 0.1, 'behind', []);
    expect(w.x).toBeLessThan(0); expect(w.z).toBeCloseTo(0);
  });
  test('behind view: strafing does not turn you', () => {
    const w = step(at(), { ...still, right: 1 }, 0.1, 'behind', []);
    expect(w.facing).toBe(0); expect(w.x).toBeGreaterThan(0);
  });
  test('tilted view: forward is up the screen whichever way you face', () => {
    const w = step(at(0, 0, 2), { ...still, forward: 1 }, 0.1, 'tilted', []);
    expect(w.z).toBeLessThan(0); expect(w.x).toBeCloseTo(0);
  });
  test('diagonal is not faster than straight', () => {
    const a = step(at(), { ...still, forward: 1 }, 0.1, 'tilted', []);
    const b = step(at(), { forward: 1, right: 1, turn: 0 }, 0.1, 'tilted', []);
    expect(Math.hypot(b.x, b.z)).toBeCloseTo(Math.hypot(a.x, a.z));
  });
  test('nobody leaves the room or ends up inside a stone, on 200 seeds', () => {
    for (let seed = 1; seed <= 200; seed++) {
      const r = rng(seed), stones = placeStones(seed);
      let w = at();
      for (let i = 0; i < 300; i++) w = step(w, { forward: r() * 2 - 1, right: r() * 2 - 1, turn: r() * 2 - 1 }, 0.1, 'behind', stones);
      expect(Math.hypot(w.x, w.z), `seed ${seed}`).toBeLessThanOrEqual(ROOM_RADIUS + 1e-6);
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
