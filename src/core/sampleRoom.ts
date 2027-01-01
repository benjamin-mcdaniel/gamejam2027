import { ROOM_RADIUS, type Circle } from './move';
import { rng } from './rng';

export type Stone = Circle & { height: number; lean: number; turn: number };

/** Placeholder room so there is somewhere to walk. Real places replace this once the design is approved. */
export function placeStones(seed: number): Stone[] {
  const r = rng(seed), out: Stone[] = [];
  for (let tries = 0; tries < 200 && out.length < 16; tries++) {
    const a = r() * Math.PI * 2, d = 6 + Math.sqrt(r()) * (ROOM_RADIUS - 11);
    const s: Stone = { x: Math.cos(a) * d, z: Math.sin(a) * d, r: 0.7 + r() * 0.8, height: 2.2 + r() * 4.2, lean: (r() - 0.5) * 0.3, turn: r() * 6.28 };
    if (out.every(o => Math.hypot(o.x - s.x, o.z - s.z) > o.r + s.r + 2.2)) out.push(s);
  }
  return out;
}
