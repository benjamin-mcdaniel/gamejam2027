import type { Input } from '../core/move';

const KEYS = ['KeyW', 'KeyA', 'KeyS', 'KeyD', 'KeyQ', 'KeyE', 'KeyR', 'KeyF', 'KeyH', 'Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'];

/** Keyboard and mouse, the way World of Warcraft players expect (D-13). */
export function createControls(canvas: HTMLCanvasElement) {
  const held = new Set<string>(), buttons = new Set<number>();
  const camera = { yaw: 0, pitch: 0.24, distance: 6.5 };
  let auto = false, mount = false, hits = 0, spin = 0;
  const stop = new AbortController(), on = { signal: stop.signal };
  addEventListener('keydown', e => {
    if (!KEYS.includes(e.code) || e.ctrlKey || e.metaKey || e.altKey) return;
    e.preventDefault();
    if (!e.repeat) { if (e.code === 'KeyF') mount = true; if (e.code === 'KeyH') hits++; if (e.code === 'KeyR') auto = !auto; }
    if (['KeyW', 'KeyS', 'ArrowUp', 'ArrowDown'].includes(e.code)) auto = false;
    held.add(e.code);
  }, on);
  addEventListener('keyup', e => held.delete(e.code), on);
  addEventListener('blur', () => { held.clear(); buttons.clear(); }, on);
  canvas.addEventListener('contextmenu', e => e.preventDefault(), on);
  // Mouse events rather than pointer events: a second button pressed while one is down must count too.
  canvas.addEventListener('mousedown', e => { buttons.add(e.button); (document.activeElement as HTMLElement | null)?.blur(); e.preventDefault(); }, on);
  addEventListener('mouseup', e => buttons.delete(e.button), on);
  addEventListener('mousemove', e => {
    if (!buttons.has(0) && !buttons.has(2)) return;
    const turn = e.movementX * 0.0055;
    if (buttons.has(2)) spin -= turn; else camera.yaw -= turn;
    camera.pitch = Math.min(1.25, Math.max(-0.12, camera.pitch + e.movementY * 0.0045));
  }, on);
  canvas.addEventListener('wheel', e => { camera.distance = Math.min(18, Math.max(2.5, camera.distance * (1 + Math.sign(e.deltaY) * 0.1))); e.preventDefault(); }, { ...on, passive: false });
  const key = (...k: string[]) => (k.some(c => held.has(c)) ? 1 : 0);
  return {
    camera,
    /** Left button held: you are looking around without turning. */
    looking: () => buttons.has(0) && !buttons.has(2),
    /** Reads one frame of input. */
    read() {
      const ahead = key('KeyW', 'ArrowUp') || auto || (buttons.has(0) && buttons.has(2)) ? 1 : 0;
      const input: Input = { forward: ahead - key('KeyS', 'ArrowDown'), right: key('KeyD', 'KeyE') - key('KeyA', 'KeyQ'), turn: key('ArrowRight') - key('ArrowLeft'), jump: !!key('Space'), mount };
      const out = { input, spin, hits };
      mount = false; hits = 0; spin = 0;
      return out;
    },
    stop: () => stop.abort(),
  };
}
