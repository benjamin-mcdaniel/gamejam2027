/** Movement (D-13) and levitation (D-14). One unit is one yard. No graphics, so tests and the server can run it. */
export type Walker = {
  x: number; /** Height of the feet. */ y: number; z: number;
  /** Radians. 0 looks toward -z. */ facing: number;
  /** Upward speed in yards a second. Sideways there is no momentum: you move only while you hold a key. */ vy: number;
  mounted: boolean;
  /** Share of health lost recently. It fades, so only hits close together add up. */ shaken: number;
};
/** forward, right and turn run from -1 to 1. jump is held, mount is one press. */
export type Input = { forward: number; right: number; turn: number; jump: boolean; mount: boolean };
export type Circle = { x: number; z: number; r: number };

export const ROOM_RADIUS = 60;
export const RUN = 7, BACK = 4.5, MOUNT_SPEED = 2;
export const HOVER = 0.9;
/** Health lost within a few seconds that ends levitation. A starting value to tune by playing. */
export const KNOCK_DOWN = 0.25;
const TURN = Math.PI, JUMP = 7.96, GRAVITY = 19.3, BODY = 0.45, CALM = KNOCK_DOWN / 5;

export const start = (x = 0, z = 0, facing = 0): Walker => ({ x, y: 0, z, facing, vy: 0, mounted: false, shaken: 0 });

export function step(w: Walker, input: Input, dt: number, solids: readonly Circle[]): Walker {
  const n = { ...w };
  n.facing -= input.turn * TURN * dt;
  n.shaken = Math.max(0, n.shaken - CALM * dt);
  if (input.mount) { n.mounted = !n.mounted && n.y === 0; n.vy = 0; }

  const size = Math.hypot(input.forward, input.right);
  if (size) {
    const go = ((input.forward < 0 ? BACK : RUN) * (n.mounted ? MOUNT_SPEED : 1) * dt) / size;
    const s = Math.sin(n.facing), c = Math.cos(n.facing);
    n.x += (-s * input.forward + c * input.right) * go;
    n.z += (-c * input.forward - s * input.right) * go;
  }
  if (input.jump && !n.mounted && n.y === 0) n.vy = JUMP;
  if (n.mounted) n.y += (HOVER - n.y) * (1 - Math.exp(-8 * dt));
  else if (n.y > 0 || n.vy > 0) {
    n.y += n.vy * dt - (GRAVITY * dt * dt) / 2; n.vy -= GRAVITY * dt;
    if (n.y <= 0) { n.y = 0; n.vy = 0; }
  }

  // Two passes, in case the way out of one stone leads into another.
  for (let i = 0; i < 2; i++) for (const o of solids) {
    const d = Math.hypot(n.x - o.x, n.z - o.z), min = o.r + BODY;
    if (d >= min) continue;
    const ux = d ? (n.x - o.x) / d : 1, uz = d ? (n.z - o.z) / d : 0;
    n.x = o.x + ux * min; n.z = o.z + uz * min;
  }
  const far = Math.hypot(n.x, n.z);
  if (far > ROOM_RADIUS) { n.x *= ROOM_RADIUS / far; n.z *= ROOM_RADIUS / far; }
  return n;
}

/** Takes a hit, given as a share of full health. Enough of it in a short time pulls you out of levitation. */
export function hurt(w: Walker, share: number): Walker {
  if (!w.mounted) return w;
  const shaken = w.shaken + share;
  return shaken >= KNOCK_DOWN - 1e-9 ? { ...w, mounted: false, shaken: 0, vy: 0 } : { ...w, shaken };
}
