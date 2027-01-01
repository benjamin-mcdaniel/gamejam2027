import * as THREE from 'three';
import type { Pose } from '../core/protocol';

const ROBES = [0x8c2f26, 0x2f5f78, 0x6b5a2a, 0x5b3a78, 0x2f6b4c, 0x9a5a24, 0x44506e, 0x7a3350];
const GLOWS = [0x7ff0dc, 0xffb26b, 0xa7b8ff, 0xff8fa3, 0xd6e27a, 0xc99bff, 0x8fd3ff, 0xf2d0a0];

function turned(points: number[][], folds: number, squash: number) {
  const g = new THREE.LatheGeometry(points.map(([x, y]) => new THREE.Vector2(x, y)), 40), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), f = 1 + folds * Math.sin(Math.atan2(z, x) * 9 + y * 1.5) * Math.max(0, 1.15 - y);
    p.setX(i, x * f); p.setZ(i, z * f * squash + Math.max(0, 0.7 - y) * 0.16);
  }
  g.computeVertexNormals();
  return g;
}

/** A plain robed figure, drawn by code. A stand-in until the real characters are designed. */
export function createWizard(scene: THREE.Scene, id: number) {
  const root = new THREE.Group(), figure = new THREE.Group(), glow = new THREE.Color(GLOWS[id % GLOWS.length]);
  const cloth = (c: number, k = 1) => new THREE.MeshLambertMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide });
  const robe = cloth(ROBES[id % ROBES.length]), dark = cloth(ROBES[id % ROBES.length], 0.8), leather = cloth(0x4a2f1c), skin = cloth(0xc98f68);
  const add = (g: THREE.BufferGeometry, m: THREE.Material, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); o.rotation.set(rx, ry, rz); o.castShadow = o.receiveShadow = true; figure.add(o); return o; };
  const skirt = add(turned([[0.47, 0.04], [0.4, 0.35], [0.3, 0.8], [0.22, 1.06]], 0.09, 0.85), robe);
  add(turned([[0.22, 1.02], [0.25, 1.2], [0.27, 1.38], [0.17, 1.52], [0.07, 1.56]], 0, 0.72), robe);
  add(new THREE.TorusGeometry(0.225, 0.035, 8, 24).scale(1, 0.8, 1), leather, 0, 1.05, 0.005, Math.PI / 2);
  const cape = add(turned([[0.5, 0.16], [0.43, 0.6], [0.35, 1.1], [0.31, 1.42], [0.13, 1.56]], 0.07, 0.95), dark, 0, 0, 0.05);
  // Keep only the back of the cape.
  const index = cape.geometry.index!, p = cape.geometry.attributes.position, kept: number[] = [];
  for (let i = 0; i < index.count; i += 3) { const t = [index.getX(i), index.getX(i + 1), index.getX(i + 2)]; if (t.every(v => p.getZ(v) > -0.02)) kept.push(...t); }
  cape.geometry.setIndex(kept);
  add(new THREE.SphereGeometry(0.13, 16, 12), skin, 0, 1.67, -0.03);
  const hood = add(new THREE.SphereGeometry(0.19, 24, 16, 0, Math.PI * 2, 0, 2.2).scale(0.95, 1.12, 1.1), dark, 0, 1.68, 0.02, 0.28);
  add(new THREE.ConeGeometry(0.11, 0.3, 12), dark, 0, 1.76, 0.19, 1.95); hood.receiveShadow = false;
  const arm = (side: number, rx: number, rz: number) => add(new THREE.CylinderGeometry(0.06, 0.12, 0.62, 12).translate(0, -0.28, 0), robe, side * 0.25, 1.4, 0, rx, 0, rz);
  const left = arm(-1, 0.1, -0.22); arm(1, 1.05, 0.35);
  add(new THREE.SphereGeometry(0.055, 10, 8), skin, 0.46, 1.1, -0.5);
  add(new THREE.CylinderGeometry(0.022, 0.03, 2, 8), leather, 0.46, 1.02, -0.5);
  add(new THREE.TorusGeometry(0.1, 0.022, 6, 16, 4.6), leather, 0.46, 2.1, -0.5, 0, 0, -0.75);
  const gem = add(new THREE.OctahedronGeometry(0.075), new THREE.MeshBasicMaterial({ color: glow.clone().multiplyScalar(1.7) }), 0.46, 2.1, -0.5); gem.castShadow = false;

  const under = new THREE.Group(), motes: THREE.Mesh[] = [], light = new THREE.PointLight(glow, 0, 6, 1.6);
  const halo = new THREE.Mesh(new THREE.RingGeometry(0.34, 0.6, 40).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: glow, transparent: true, opacity: 0.4, side: THREE.DoubleSide, depthWrite: false }));
  const pebble = new THREE.DodecahedronGeometry(0.07), dust = new THREE.MeshLambertMaterial({ color: 0x8a7d6c });
  for (let i = 0; i < 7; i++) { const m = new THREE.Mesh(pebble, dust); m.castShadow = true; motes.push(m); under.add(m); }
  under.add(halo, light); root.add(figure, under); scene.add(root);

  let lift = 0, lean = 0, tilt = 0, stride = 0;
  return {
    root,
    /** Moves the figure. fwd and side are its speed along and across the way it faces, in yards a second. */
    pose(w: Pose, fwd: number, side: number, seconds: number, dt: number) {
      const k = 1 - Math.exp(-9 * dt), speed = Math.hypot(fwd, side), walking = w.y < 0.02 && !w.mounted;
      root.position.set(w.x, w.y, w.z); root.rotation.y = w.facing;
      lift += ((w.mounted ? 1 : 0) - lift) * k;
      lean += (Math.max(-0.1, fwd * (w.mounted ? 0.027 : 0.016)) - lean) * k; tilt += (-side * (w.mounted ? 0.018 : 0.008) - tilt) * k;
      if (walking) stride += speed * dt * 1.35;
      const step = walking ? Math.min(1, speed / 7) : 0;
      figure.rotation.set(-lean, 0, tilt + Math.sin(stride) * 0.035 * step);
      figure.position.y = Math.abs(Math.cos(stride)) * 0.07 * step + lift * Math.sin(seconds * 2.1) * 0.05;
      skirt.rotation.x = Math.sin(stride) * 0.09 * step + lift * 0.06; cape.rotation.x = lean * 1.1 + step * 0.05 + Math.sin(seconds * 3.3) * 0.02;
      left.rotation.x = 0.1 + Math.sin(stride) * 0.5 * step;
      gem.rotation.y = seconds;
      under.visible = lift > 0.02; under.position.y = -w.y * 0.55; halo.scale.setScalar(0.6 + lift * 0.5 + Math.sin(seconds * 3) * 0.04); light.intensity = lift * 4;
      motes.forEach((m, i) => { const a = seconds * (0.9 + i * 0.13) + i * 0.9; m.position.set(Math.cos(a) * (0.45 + i * 0.05), Math.sin(seconds * 1.7 + i) * 0.14 + 0.05, Math.sin(a) * (0.45 + i * 0.05)); m.rotation.set(a, a * 1.3, 0); m.scale.setScalar(lift * (0.6 + (i % 3) * 0.35)); });
    },
    remove() { scene.remove(root); root.traverse(c => { if (c instanceof THREE.Mesh) { c.geometry.dispose(); (c.material as THREE.Material).dispose(); } }); },
  };
}
