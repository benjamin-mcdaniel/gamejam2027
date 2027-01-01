import * as THREE from 'three';
import { hurt, start, step } from '../core/move';
import type { Pose } from '../core/protocol';
import { placeStones } from '../core/sampleRoom';
import type { Settings } from '../core/settings';
import { createControls } from './controls';
import { buildMeadow } from './meadow';
import type { Link } from './net';
import { createPainter } from './paint';
import { createWizard } from './wizard';

type Options = { seed: number; settings: () => Settings; link: Link | null; onPlayers(n: number): void; onStatus(text: string): void; onLost(): void };
/** One test hit, as a share of full health. */
const TEST_HIT = 0.1;

/** The test meadow: real movement and the painted look in a place that means nothing yet. */
export function startWorld(canvas: HTMLCanvasElement, o: Options) {
  canvas.hidden = false;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(58, 1, 0.1, 700), painter = createPainter(renderer);
  const stones = placeStones(o.seed), meadow = buildMeadow(scene, o.seed, stones), controls = createControls(canvas, () => o.settings().mouse);

  let me = start(), mine = createWizard(scene, 0), sent = 0, sentAs = '', note = '', noteUntil = 0;
  type Other = { pose: Pose; shown: Pose; figure: ReturnType<typeof createWizard> };
  const others = new Map<number, Other>(), count = () => o.onPlayers(others.size + 1);
  const place = ({ id, ...pose }: Pose & { id: number }) => {
    const b = others.get(id);
    if (b) b.pose = pose; else others.set(id, { pose, shown: { ...pose }, figure: createWizard(scene, id) });
  };
  o.link?.listen(m => {
    if (m.t === 'welcome') {
      mine.remove(); mine = createWizard(scene, m.you);
      const p = m.players.find(p => p.id === m.you); if (p) me = start(p.x, p.z, p.facing);
      for (const p of m.players) if (p.id !== m.you) place(p);
    } else if (m.t === 'move') place(m.player);
    else { others.get(m.id)?.figure.remove(); others.delete(m.id); }
    count();
  }, o.onLost);

  const eye = new THREE.Vector3(), head = new THREE.Vector3();
  let pace = 60, frame = 0, then = performance.now(), height = 0, distance = controls.camera.distance;
  function follow(dt: number, moving: boolean) {
    const cam = controls.camera;
    // With camera lock on, moving puts the camera back behind you. The left mouse button still lets you look around.
    if (moving && !controls.looking() && o.settings().follow === 'on') cam.yaw *= Math.exp(-16 * dt);
    height += (me.y - height) * (1 - Math.exp(-25 * dt));
    const yaw = me.facing + cam.yaw, flat = Math.cos(cam.pitch);
    head.set(me.x, height + 1.75, me.z);
    let free = cam.distance;
    for (let d = 0.6; d < cam.distance; d += 0.2) {
      const x = me.x + Math.sin(yaw) * flat * d, z = me.z + Math.cos(yaw) * flat * d, y = head.y + Math.sin(cam.pitch) * d;
      if (stones.some(s => y < s.height && Math.hypot(x - s.x, z - s.z) < s.r + 0.25)) { free = Math.max(1, d - 0.3); break; }
    }
    distance = free < distance ? free : distance + (free - distance) * (1 - Math.exp(-5 * dt));
    eye.set(Math.sin(yaw) * flat, Math.sin(cam.pitch), Math.cos(yaw) * flat).multiplyScalar(distance).add(head);
    eye.y = Math.max(0.3, eye.y);
    camera.position.copy(eye); camera.lookAt(head);
  }
  function tick(now: number) {
    frame = requestAnimationFrame(tick);
    const dt = Math.min(0.25, (now - then) / 1000), seconds = now / 1000, { quality } = o.settings(); then = now;
    const ratio = { low: 0.55, medium: 0.85, high: Math.min(1.5, Math.max(1, devicePixelRatio)) }[quality];
    if (renderer.getPixelRatio() !== ratio) renderer.setPixelRatio(ratio);
    const size = renderer.getSize(new THREE.Vector2());
    if (size.x !== innerWidth || size.y !== innerHeight) { renderer.setSize(innerWidth, innerHeight); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); }

    if (dt) pace += (1 / dt - pace) * 0.05;
    const { input, spin, hits } = controls.read(), before = me;
    me = { ...me, facing: me.facing + spin + (spin ? controls.camera.yaw : 0) };
    // Small equal steps, so a slow computer still moves at the right speed.
    const parts = Math.max(1, Math.ceil(dt * 30));
    for (let i = 0; i < parts; i++) me = step(me, i ? { ...input, mount: false } : input, dt / parts, stones);
    if (spin) controls.camera.yaw = 0;
    const was = me.mounted;
    for (let i = 0; i < hits; i++) me = hurt(me, TEST_HIT);
    if (hits) { note = was && !me.mounted ? 'Knocked out of levitation' : was ? 'Hit, still levitating' : 'Hit'; noteUntil = now + 2000; }

    const s = Math.sin(me.facing), c = Math.cos(me.facing), vx = dt ? (me.x - before.x) / dt : 0, vz = dt ? (me.z - before.z) / dt : 0, speed = Math.hypot(vx, vz);
    mine.pose(me, -s * vx - c * vz, c * vx - s * vz, seconds, dt);
    for (const b of others.values()) {
      const k = 1 - Math.exp(-12 * dt), a = b.shown, t = b.pose, x = a.x, z = a.z, turn = t.facing - a.facing;
      a.x += (t.x - a.x) * k; a.y += (t.y - a.y) * k; a.z += (t.z - a.z) * k; a.facing += Math.atan2(Math.sin(turn), Math.cos(turn)) * k; a.mounted = t.mounted;
      const os = Math.sin(a.facing), oc = Math.cos(a.facing), ox = dt ? (a.x - x) / dt : 0, oz = dt ? (a.z - z) / dt : 0;
      b.figure.pose(a, -os * ox - oc * oz, oc * ox - os * oz, seconds, dt);
    }
    follow(dt, speed > 0.5);
    meadow.update(seconds, me.x, me.z, quality === 'low');
    painter.draw(scene, camera);

    o.onStatus(now < noteUntil ? note : `${me.mounted ? 'Levitating' : me.y > 0 ? 'In the air' : 'On foot'}, ${Math.round(speed * 2) / 2} yards a second, ${Math.round(pace / 5) * 5} frames a second`);
    if (o.link && now - sent > 100) {
      const text = [me.x, me.y, me.z, me.facing].map(v => v.toFixed(2)).join() + me.mounted;
      if (text !== sentAs) { o.link.send(me); sent = now; sentAs = text; }
    }
    // Read by the browser tests.
    canvas.dataset.me = `${me.x.toFixed(1)},${me.z.toFixed(1)}`;
    canvas.dataset.height = me.y.toFixed(2);
    canvas.dataset.others = [...others.values()].map(b => `${b.pose.x.toFixed(1)},${b.pose.z.toFixed(1)}`).join(' ');
  }
  count(); frame = requestAnimationFrame(tick);
  return {
    stop() {
      cancelAnimationFrame(frame); controls.stop(); painter.dispose();
      scene.traverse(c => { if (c instanceof THREE.Mesh) { c.geometry.dispose(); (c.material as THREE.Material).dispose(); } });
      renderer.dispose(); canvas.hidden = true;
      for (const k of ['me', 'height', 'others']) delete canvas.dataset[k];
    },
  };
}
