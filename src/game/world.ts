import * as THREE from 'three';
import { ROOM_RADIUS, step, type Input, type View, type Walker } from '../core/move';
import { rng } from '../core/rng';
import { placeStones } from '../core/sampleRoom';
import type { Settings } from '../core/settings';
import type { Link } from './net';

type Options = { seed: number; settings: () => Settings; link: Link | null; onPlayers(n: number): void; onLost(): void };
type Body = { walker: Walker; group: THREE.Group; light: THREE.PointLight };
const COLORS = [0x7fe3d0, 0xffb26b, 0xa7b8ff, 0xff8fa3, 0xd6e27a, 0xc99bff, 0x8fd3ff, 0xf2d0a0];
const NIGHT = 0x0c141c;

/** A plain test room. It proves walking, views and shared rooms. It is not the game's look. */
export function startWorld(canvas: HTMLCanvasElement, o: Options) {
  canvas.hidden = false;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: o.settings().quality !== 'low' });
  const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(50, 1, 0.1, 200);
  scene.background = new THREE.Color(NIGHT);
  const fog = (scene.fog = new THREE.Fog(NIGHT, 10, 60));
  scene.add(new THREE.HemisphereLight(0x7f9fc8, 0x1a1816, 1.5));
  const moon = new THREE.DirectionalLight(0xa9c2ff, 1.9); moon.position.set(-12, 20, 6); scene.add(moon);

  const r = rng(o.seed + 1), stones = placeStones(o.seed);
  const floor = new THREE.CircleGeometry(ROOM_RADIUS + 1, 72, 0, Math.PI * 2).rotateX(-Math.PI / 2);
  // Contour lines on the ground, so you can feel your speed in an empty room.
  const ground = new THREE.MeshStandardMaterial({ color: 0x35443d, roughness: 1 });
  ground.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec2 spot;').replace('#include <begin_vertex>', '#include <begin_vertex>\nspot=position.xz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
varying vec2 spot;
float h2(vec2 p){p=fract(p*vec2(234.34,435.345)+${(o.seed % 977) / 977});p+=dot(p,p+34.23);return fract(p.x*p.y);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}`)
      .replace('#include <color_fragment>', `#include <color_fragment>
float e=n2(spot*.11+40.)*.7+n2(spot*.27+9.)*.3,v=e*14.,w=fwidth(v);
diffuseColor.rgb*=.65+.7*e+.25*(n2(spot*3.)-.5);
diffuseColor.rgb+=vec3(.16,.30,.27)*(1.-smoothstep(w*.5,w*1.8,abs(fract(v-.5)-.5)));`);
  };
  scene.add(new THREE.Mesh(floor, ground));
  const ring = new THREE.Mesh(new THREE.RingGeometry(ROOM_RADIUS + 0.6, ROOM_RADIUS + 0.75, 96).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0x7fe3d0, transparent: true, opacity: 0.5 }));
  ring.position.y = 0.02; scene.add(ring);
  const rock = new THREE.MeshStandardMaterial({ color: 0x59636b, roughness: 0.95, flatShading: true });
  for (const s of stones) {
    const g = new THREE.CylinderGeometry(s.r * 0.62, s.r, s.height, 7, 3), p = g.attributes.position;
    const tip = r() * 6.28, slope = 0.25 + r() * 0.5;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i), high = (y / s.height + 0.5) ** 2;
      p.setXYZ(i, x * (1 + 0.14 * Math.sin(y * 2.3 + tip)), y - high * slope * (1 + Math.sin(Math.atan2(z, x) + tip)), z * (1 + 0.14 * Math.cos(y * 1.9 + tip)));
    }
    g.computeVertexNormals();
    const m = new THREE.Mesh(g, rock); m.position.set(s.x, s.height / 2 - 0.15, s.z); m.rotation.set(s.lean, s.turn, s.lean / 2); scene.add(m);
  }

  function body(id: number): Body {
    const group = new THREE.Group(), color = COLORS[id % COLORS.length];
    const cloth = new THREE.MeshStandardMaterial({ color: new THREE.Color(color).multiplyScalar(0.42), roughness: 1, side: THREE.DoubleSide });
    const outline = [[0.5, 0], [0.4, 0.4], [0.27, 1], [0.3, 1.25], [0.2, 1.42], [0.21, 1.6], [0.15, 1.78], [0.03, 1.92]].map(([x, y]) => new THREE.Vector2(x, y));
    const shape = new THREE.LatheGeometry(outline, 28), q = shape.attributes.position;
    for (let i = 0; i < q.count; i++) { const y = q.getY(i), f = 1 + 0.07 * Math.sin(Math.atan2(q.getZ(i), q.getX(i)) * 7) * Math.max(0, 1.2 - y); q.setX(i, q.getX(i) * f); q.setZ(i, q.getZ(i) * f * 0.85 - (y > 1.5 ? 0.06 : 0)); }
    shape.computeVertexNormals();
    const robe = new THREE.Mesh(shape, cloth), staff = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.028, 1.95, 6), cloth); staff.position.set(0.5, 0.97, -0.25);
    const flame = new THREE.Mesh(new THREE.SphereGeometry(0.1, 10, 8), new THREE.MeshBasicMaterial({ color })); flame.position.set(0.5, 2.03, -0.25);
    const light = new THREE.PointLight(color, 30, 15, 1.5); light.position.copy(flame.position);
    group.add(robe, staff, flame, light); scene.add(group);
    return { walker: { x: 0, z: 0, facing: 0 }, group, light };
  }
  const drop = (b: Body) => { scene.remove(b.group); b.group.traverse(c => { if (c instanceof THREE.Mesh) { c.geometry.dispose(); (c.material as THREE.Material).dispose(); } }); };

  let me = body(0), sent = 0, sentAs = '';
  const others = new Map<number, Body>(), count = () => o.onPlayers(others.size + 1);
  o.link?.listen(m => {
    if (m.t === 'welcome') {
      drop(me); me = body(m.you);
      const mine = m.players.find(p => p.id === m.you); if (mine) me.walker = { x: mine.x, z: mine.z, facing: mine.facing };
      for (const p of m.players) if (p.id !== m.you) place(p.id, p, true);
    } else if (m.t === 'move') place(m.player.id, m.player, false);
    else { const b = others.get(m.id); if (b) drop(b); others.delete(m.id); }
    count();
  }, o.onLost);
  function place(id: number, w: Walker, now: boolean) {
    let b = others.get(id);
    if (!b) { others.set(id, (b = body(id))); now = true; }
    b.walker = { x: w.x, z: w.z, facing: w.facing };
    if (now) { b.group.position.set(w.x, 0, w.z); b.group.rotation.y = w.facing; }
  }

  const held = new Set<string>();
  const KEYS = ['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'];
  const down = (e: KeyboardEvent) => { if (KEYS.includes(e.code) && !e.ctrlKey && !e.metaKey) { held.add(e.code); e.preventDefault(); } };
  const up = (e: KeyboardEvent) => held.delete(e.code), blur = () => held.clear();
  addEventListener('keydown', down); addEventListener('keyup', up); addEventListener('blur', blur);
  const on = (...k: string[]) => (k.some(c => held.has(c)) ? 1 : 0);
  const read = (view: View): Input => {
    const turn = on('ArrowRight') - on('ArrowLeft'), side = on('KeyD') - on('KeyA');
    const forward = on('KeyW', 'ArrowUp') - on('KeyS', 'ArrowDown');
    return view === 'behind' ? { forward, right: side, turn } : { forward, right: Math.sign(side + turn), turn: 0 };
  };

  const eye = new THREE.Vector3(), aim = new THREE.Vector3(), lookAt = new THREE.Vector3();
  let lastView: View | null = null, frame = 0, then = performance.now();
  function look(w: Walker, view: View, dt: number, snap: boolean) {
    const s = Math.sin(w.facing), c = Math.cos(w.facing);
    if (view === 'behind') { eye.set(w.x + s * 5.2, 2.9, w.z + c * 5.2); aim.set(w.x - s * 4, 1.3, w.z - c * 4); }
    else if (view === 'tilted') { eye.set(w.x, 14, w.z + 11); aim.set(w.x, 0.5, w.z - 1); }
    else { eye.set(w.x * 0.3, 52, w.z * 0.3 + 12); aim.set(w.x * 0.3, 0, w.z * 0.3); }
    fog.near = view === 'map' ? 50 : 10; fog.far = view === 'map' ? 140 : view === 'behind' ? 48 : 46;
    const k = snap ? 1 : 1 - Math.exp(-9 * dt);
    camera.position.lerp(eye, k); lookAt.lerp(aim, k); camera.lookAt(lookAt);
  }
  function tick(now: number) {
    frame = requestAnimationFrame(tick);
    const dt = Math.min(0.05, (now - then) / 1000), { view, quality, motion } = o.settings(); then = now;
    const ratio = { low: 0.6, medium: 1, high: Math.min(2, devicePixelRatio) }[quality];
    if (renderer.getPixelRatio() !== ratio) renderer.setPixelRatio(ratio);
    const size = renderer.getSize(new THREE.Vector2());
    if (size.x !== innerWidth || size.y !== innerHeight) { renderer.setSize(innerWidth, innerHeight); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); }
    me.walker = step(me.walker, read(view), dt, view, stones);
    me.group.position.set(me.walker.x, 0, me.walker.z); me.group.rotation.y = me.walker.facing;
    for (const b of others.values()) {
      const k = 1 - Math.exp(-12 * dt), g = b.group, turn = b.walker.facing - g.rotation.y;
      g.position.x += (b.walker.x - g.position.x) * k; g.position.z += (b.walker.z - g.position.z) * k;
      g.rotation.y += Math.atan2(Math.sin(turn), Math.cos(turn)) * k;
    }
    look(me.walker, view, dt, lastView === null || (motion === 'reduced' && view !== lastView)); lastView = view;
    renderer.render(scene, camera);
    if (o.link && now - sent > 100) {
      const text = `${me.walker.x.toFixed(2)},${me.walker.z.toFixed(2)},${me.walker.facing.toFixed(2)}`;
      if (text !== sentAs) { o.link.send(me.walker); sent = now; sentAs = text; }
    }
    // Read by the browser tests.
    canvas.dataset.me = `${me.walker.x.toFixed(1)},${me.walker.z.toFixed(1)}`;
    canvas.dataset.others = [...others.values()].map(b => `${b.walker.x.toFixed(1)},${b.walker.z.toFixed(1)}`).join(' ');
  }
  count(); frame = requestAnimationFrame(tick);
  return {
    stop() {
      cancelAnimationFrame(frame);
      removeEventListener('keydown', down); removeEventListener('keyup', up); removeEventListener('blur', blur);
      scene.traverse(c => { if (c instanceof THREE.Mesh) { c.geometry.dispose(); (c.material as THREE.Material).dispose(); } });
      renderer.dispose(); canvas.hidden = true; delete canvas.dataset.me; delete canvas.dataset.others;
    },
  };
}
