import { ROOM_RADIUS, type Walker } from './move';

/** Technical limit for the test room. The party size is a design choice and is still open. */
export const MAX_PLAYERS = 8;

/** What other players need to draw you. */
export type Pose = Pick<Walker, 'x' | 'y' | 'z' | 'facing' | 'mounted'>;
export type Player = Pose & { id: number };
export type FromServer =
  | { t: 'welcome'; you: number; players: Player[] }
  | { t: 'move'; player: Player }
  | { t: 'left'; id: number };

/** Reads a message from a player. Anything odd returns null. */
export function parseMove(text: string): Pose | null {
  if (text.length > 200) return null;
  try {
    const m = JSON.parse(text);
    if (m?.t !== 'move') return null;
    const { x, y, z, facing, mounted } = m;
    if (![x, y, z, facing].every(Number.isFinite) || typeof mounted !== 'boolean' || y < 0 || y > 5 || Math.hypot(x, z) > ROOM_RADIUS + 0.5) return null;
    return { x, y, z, facing, mounted };
  } catch { return null; }
}
