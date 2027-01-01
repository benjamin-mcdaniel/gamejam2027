import * as THREE from 'three';
import { ROOM_RADIUS } from '../core/move';
import { rng } from '../core/rng';
import type { Stone } from '../core/sampleRoom';

export const SKY = { low: 0xf3cf9c, high: 0x6f9fc4, fog: 0xe3c29a };
const NOISE = `float h2(vec2 p){p=fract(p*vec2(234.34,435.345));p+=dot(p,p+34.23);return fract(p.x*p.y);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return n2(p)*.5+n2(p*2.1+7.)*.3+n2(p*4.3+3.)*.2;}`;

/** Hills start where the walkable ground ends, so the edge of the place looks natural. */
const hill = (x: number, z: number) => {
  const d = Math.max(0, Math.hypot(x, z) - ROOM_RADIUS - 2), a = Math.atan2(z, x);
  return d * d * 0.006 * (1 + 0.5 * Math.sin(a * 3 + 1) + 0.35 * Math.sin(a * 7)) * Math.min(1, 40 / (d + 1)) + Math.sin(x * 0.2) * Math.cos(z * 0.17) * Math.min(1, d / 10) * 0.8;
};

/** A painted test meadow with a sun, grass, trees and standing stones. Everything is drawn by code. */
export function buildMeadow(scene: THREE.Scene, seed: number, stones: Stone[]) {
  const r = rng(seed + 1), time = { value: 0 };
  scene.fog = new THREE.Fog(SKY.fog, 45, 210);

  const sky = new THREE.Mesh(new THREE.SphereGeometry(400, 24, 16), new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { time, low: { value: new THREE.Color(SKY.low) }, high: { value: new THREE.Color(SKY.high) }, sun: { value: new THREE.Vector3(-0.62, 0.3, -0.72).normalize() } },
    vertexShader: 'varying vec3 dir;void main(){dir=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `varying vec3 dir;uniform vec3 low,high,sun;uniform float time;${NOISE}
void main(){vec3 d=normalize(dir);float e=max(d.y,0.);vec3 c=mix(low,high,smoothstep(.0,.5,e));
vec2 p=d.xz/(e+.22)*1.5+time*.006;float f=fbm(p),edge=fbm(p+vec2(.16,.12)),cloud=smoothstep(.50,.66,f)*smoothstep(.02,.16,e);
c=mix(c,mix(vec3(.72,.56,.56),vec3(1.12,.98,.80),smoothstep(-.06,.10,f-edge)),cloud*.85);
float s=max(dot(d,sun),0.);c+=vec3(1.,.62,.28)*(pow(s,9.)*.35+pow(s,300.)*2.5);gl_FragColor=vec4(c,1.);}`,
  }));
  scene.add(sky);

  scene.add(new THREE.HemisphereLight(0xb9c6d8, 0x8a6c48, 1.45));
  const sun = new THREE.DirectionalLight(0xffc88a, 4.1);
  sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.05;
  Object.assign(sun.shadow.camera, { left: -38, right: 38, top: 38, bottom: -38, near: 1, far: 170 });
  scene.add(sun, sun.target);

  const land = new THREE.PlaneGeometry(440, 440, 150, 150).rotateX(-Math.PI / 2), lp = land.attributes.position;
  for (let i = 0; i < lp.count; i++) lp.setY(i, hill(lp.getX(i), lp.getZ(i)));
  land.computeVertexNormals();
  const ground = new THREE.MeshLambertMaterial({ color: 0xffffff });
  ground.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 spot;').replace('#include <begin_vertex>', '#include <begin_vertex>\nspot=position;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 spot;${NOISE}`).replace('#include <color_fragment>', `
float big=fbm(spot.xz*.045+11.),mid=fbm(spot.xz*.3),small=n2(spot.xz*2.6);
vec3 c=mix(vec3(.075,.135,.040),vec3(.22,.25,.062),smoothstep(.3,.68,big));c=mix(c,vec3(.33,.27,.10),smoothstep(.56,.72,mid)*.6);
c=mix(c,vec3(.27,.17,.095),smoothstep(.60,.68,fbm(spot.xz*.09+30.))*.85);c*=.72+.56*small;diffuseColor.rgb*=c;`);
  };
  const landMesh = new THREE.Mesh(land, ground); landMesh.receiveShadow = true; scene.add(landMesh);

  const rock = new THREE.MeshLambertMaterial({ color: 0xffffff });
  rock.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 spot;varying float tall;').replace('#include <begin_vertex>', '#include <begin_vertex>\nspot=position+modelMatrix[3].xyz;tall=position.y;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 spot;varying float tall;${NOISE}`).replace('#include <color_fragment>', `
float a=fbm(spot.xy*.8+spot.z*.5),b=fbm(spot.zy*vec2(1.6,.5)+4.);vec3 c=mix(vec3(.20,.185,.17),vec3(.42,.36,.30),smoothstep(.3,.7,a));
c*=.75+.5*b;c=mix(c,vec3(.13,.19,.06),smoothstep(.52,.64,fbm(spot.xz*.9+tall*.35)+max(0.,.16-tall*.08)));diffuseColor.rgb*=c;`);
  };
  for (const s of stones) {
    const g = new THREE.IcosahedronGeometry(1, 5), p = g.attributes.position, k = r() * 90;
    for (let i = 0; i < p.count; i++) {
      let x = p.getX(i), y = p.getY(i), z = p.getZ(i);
      // Flatten a ball into a rough block, then weather it.
      const m = Math.pow(x ** 6 + y ** 6 + z ** 6, 1 / 6); x /= m; y /= m; z /= m;
      const w = 1 + 0.13 * Math.sin(x * 2.7 + k) * Math.cos(y * 3.1 + k) + 0.07 * Math.sin(z * 6.3 + y * 5 + k), taper = 0.92 - 0.26 * (y * 0.5 + 0.5);
      p.setXYZ(i, x * w * taper * s.r * 0.86, (y * 0.5 + 0.44) * s.height * (1 + 0.06 * Math.sin(x * 3 + k)), z * w * taper * s.r * 0.66);
    }
    g.computeVertexNormals();
    const m = new THREE.Mesh(g, rock); m.position.set(s.x, 0, s.z); m.rotation.set(s.lean * 0.6, s.turn, s.lean * 0.5); m.castShadow = m.receiveShadow = true; scene.add(m);
  }

  // Grass: short blades in tufts, colored like the ground so it reads as one painted field.
  const blades: number[] = [], up: number[] = [];
  for (let i = 0; i < 7; i++) {
    const a = r() * 6.28, d = r() * 0.28, x = Math.cos(a) * d, z = Math.sin(a) * d, h = 0.16 + r() * 0.26, w = 0.04, lx = (r() - 0.5) * 0.3, lz = (r() - 0.5) * 0.3, c = Math.cos(a * 3) * w, s = Math.sin(a * 3) * w;
    blades.push(x - c, 0, z - s, x + c, 0, z + s, x + lx, h, z + lz); up.push(0, 1, 0, 0, 1, 0, 0, 1, 0);
  }
  const tuft = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(blades, 3)).setAttribute('normal', new THREE.Float32BufferAttribute(up, 3));
  const blade = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  blade.onBeforeCompile = s => {
    s.uniforms.time = time;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float time;varying float tip;').replace('#include <begin_vertex>', `#include <begin_vertex>
tip=position.y*2.;vec2 root=instanceMatrix[3].xz;transformed.xz+=position.y*position.y*vec2(.9,.5)*(sin(time*1.7+root.x*.22+root.y*.3)+.5*sin(time*3.1+root.x*.7));`);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying float tip;').replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=.62+tip*.75;')
      .replace('#include <normal_fragment_begin>', 'vec3 normal=normalize(vNormal);vec3 nonPerturbedNormal=normal;');
  };
  const COUNT = 21000, grass = new THREE.InstancedMesh(tuft, blade, COUNT), at = new THREE.Matrix4(), q = new THREE.Quaternion(), Y = new THREE.Vector3(0, 1, 0), tint = new THREE.Color();
  for (let i = 0; i < COUNT; i++) {
    const a = r() * 6.283, d = Math.sqrt(r()) * (ROOM_RADIUS + 22), x = Math.cos(a) * d, z = Math.sin(a) * d, k = 0.7 + r() * 0.9;
    at.compose(new THREE.Vector3(x, hill(x, z) - 0.02, z), q.setFromAxisAngle(Y, r() * 6.28), new THREE.Vector3(k, k * (0.7 + r() * 0.7), k));
    grass.setMatrixAt(i, at); grass.setColorAt(i, tint.setRGB(0.17 + r() * 0.16, 0.22 + r() * 0.09, 0.045 + r() * 0.03));
  }
  grass.receiveShadow = true; grass.frustumCulled = false; scene.add(grass);

  // Trees stand outside the walkable ground. Each crown is many small leaf dabs lit as one round shape.
  const dab = new THREE.CircleGeometry(0.62, 5), leaf = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  leaf.onBeforeCompile = s => {
    s.uniforms.time = time;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float time;attribute vec3 away;')
      .replace('#include <defaultnormal_vertex>', 'vec3 transformedNormal=normalize(normalMatrix*away);')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed.x+=.12*sin(time*1.3+instanceMatrix[3].x+instanceMatrix[3].y);');
    // Both faces of a dab catch the light the same way.
    s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', 'vec3 normal=normalize(vNormal);vec3 nonPerturbedNormal=normal;');
  };
  const TREES = 78, DABS = 130, crown = new THREE.InstancedMesh(dab, leaf, TREES * DABS), away = new Float32Array(TREES * DABS * 3);
  const trunk = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.16, 0.42, 1, 7).translate(0, 0.5, 0), new THREE.MeshLambertMaterial({ color: 0x4a3325 }), TREES);
  const hues = [[0.20, 0.22, 0.05], [0.33, 0.24, 0.05], [0.42, 0.20, 0.05], [0.13, 0.19, 0.06]], n = new THREE.Vector3(), e = new THREE.Euler();
  for (let t = 0; t < TREES; t++) {
    const a = (t / TREES) * 6.283 + (r() - 0.5) * 0.12, d = ROOM_RADIUS + 5 + r() * r() * 48, x = Math.cos(a) * d, z = Math.sin(a) * d, y = hill(x, z), h = 7 + r() * 7, hue = hues[Math.floor(r() * hues.length)], wide = 2.1 + r() * 1.5;
    trunk.setMatrixAt(t, at.compose(new THREE.Vector3(x, y - 0.4, z), q.setFromEuler(e.set((r() - 0.5) * 0.15, 0, (r() - 0.5) * 0.15)), new THREE.Vector3(1.2, h * 0.8, 1.2)));
    const lumps = Array.from({ length: 5 }, (_, i) => ({ x: (r() - 0.5) * wide * 1.7, y: h * (0.55 + i * 0.11) + r(), z: (r() - 0.5) * wide * 1.7, r: wide * (0.95 - i * 0.1) }));
    for (let i = 0; i < DABS; i++) {
      const l = lumps[i % 5], u = r() * 2 - 1, v = r() * 6.283, f = Math.sqrt(1 - u * u), j = t * DABS + i;
      n.set(Math.cos(v) * f, u, Math.sin(v) * f);
      away.set([n.x, n.y * 0.9 + 0.25, n.z], j * 3);
      const k = 1 + r() * 0.9, shade = 0.72 + 0.4 * (u * 0.5 + 0.5) + (r() - 0.5) * 0.25;
      crown.setMatrixAt(j, at.compose(new THREE.Vector3(x + l.x + n.x * l.r, y + l.y + n.y * l.r * 0.8, z + l.z + n.z * l.r), q.setFromEuler(e.set(r() * 6.28, r() * 6.28, 0)), new THREE.Vector3(k, k, k)));
      crown.setColorAt(j, tint.setRGB(hue[0] * shade, hue[1] * shade, hue[2] * shade));
    }
  }
  dab.setAttribute('away', new THREE.InstancedBufferAttribute(away, 3));
  trunk.frustumCulled = crown.frustumCulled = false; crown.castShadow = trunk.castShadow = true; scene.add(crown, trunk);

  return {
    update(seconds: number, x: number, z: number, simple: boolean) {
      sun.castShadow = !simple; grass.count = simple ? COUNT / 3 : COUNT;
      time.value = seconds; sky.position.set(x, 0, z);
      // Move the shadow area with the player in whole steps, so shadows do not crawl.
      const sx = Math.round(x / 4) * 4, sz = Math.round(z / 4) * 4;
      sun.position.set(sx - 50, 34, sz - 58); sun.target.position.set(sx, 0, sz);
    },
  };
}
