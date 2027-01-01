export type View = 'tilted' | 'behind' | 'map';
export type Walker = { x: number; z: number; /** Radians. 0 looks toward -z, up the screen. */ facing: number };
/** Each value runs from -1 to 1. */
export type Input = { forward: number; right: number; turn: number };
export type Circle = { x: number; z: number; r: number };

export const ROOM_RADIUS = 26;
const WALK = 6, TURN = 2.6, BODY = 0.45;

/** One step of walking. No graphics, so the browser, the server and tests can all run it. */
export function step(w: Walker, input: Input, dt: number, view: View, solids: readonly Circle[]): Walker {
  const size = Math.hypot(input.forward, input.right);
  if (!size && !input.turn) return w;
  let { x, z, facing } = w;
  const k = (WALK * dt) / Math.max(1, size);
  if (view === 'behind') {
    facing += -input.turn * TURN * dt;
    const s = Math.sin(facing), c = Math.cos(facing);
    x += (-s * input.forward + c * input.right) * k;
    z += (-c * input.forward - s * input.right) * k;
  } else if (size) {
    x += input.right * k;
    z -= input.forward * k;
    facing = Math.atan2(-input.right, input.forward);
  }
  for (const o of solids) {
    const d = Math.hypot(x - o.x, z - o.z), min = o.r + BODY;
    if (d < min) { const q = d || 1; x = o.x + ((d ? x - o.x : 1) / q) * min; z = o.z + ((z - o.z) / q) * min; }
  }
  const far = Math.hypot(x, z);
  if (far > ROOM_RADIUS) { x *= ROOM_RADIUS / far; z *= ROOM_RADIUS / far; }
  return { x, z, facing };
}
