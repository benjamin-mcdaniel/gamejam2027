import { ROOM_RADIUS, type Walker } from './move';

/** Technical limit for the test room. The party size is a design choice and is still open. */
export const MAX_PLAYERS = 8;

export type Player = Walker & { id: number };
export type FromServer =
  | { t: 'welcome'; you: number; players: Player[] }
  | { t: 'move'; player: Player }
  | { t: 'left'; id: number };

/** Reads a message from a player. Anything odd returns null. */
export function parseMove(text: string): Walker | null {
  if (text.length > 200) return null;
  try {
    const m = JSON.parse(text);
    if (m?.t !== 'move') return null;
    const { x, z, facing } = m;
    if (![x, z, facing].every(Number.isFinite) || Math.hypot(x, z) > ROOM_RADIUS + 0.5) return null;
    return { x, z, facing };
  } catch { return null; }
}
