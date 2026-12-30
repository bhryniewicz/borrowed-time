// Podmalówki klatek: ta sama bryła, światło i zapis co ikony (icons_painted/kit.js, shoot), tylko szerszy, stały kadr.
import * as THREE from 'three';
import { Icon } from '/kit.js';
import { capsule } from '/g1.js';
import { idle, trap } from '/ruch.js';
export const VIEW = { x: [-2.4, 2.4], y: [-1.6, 3.2], px: 1024 / 2.2 };  // jednostki bryły; skala jak podmalówka symbolu
const SZ = Math.round(4.8 * VIEW.px), k = new Icon(), cap = capsule(k), over = new THREE.Group(), split = [];
k.root.add(over);
const puffs = Array.from({ length: 18 }, () => k.ball(1, { ramp: 'grey', part: 12, to: over }));
const drops = Array.from({ length: 34 }, (_, i) => k.ball(1, { ramp: 'red', part: 13 + i % 6, to: over }));
puffs.forEach((m) => { m.castShadow = false; }); drops.forEach((m) => { m.castShadow = false; });
k.root.traverse((m) => { if (m.isMesh) split.push(m); });
const inside = (m, g) => { for (let q = m; q; q = q.parent) if (q === g) return true; return false; };
const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
R.setSize(SZ, SZ, false); R.setClearColor(0, 0); R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap;
const cam = new THREE.OrthographicCamera(...VIEW.x, VIEW.y[1], VIEW.y[0], 0.1, 20), scene = new THREE.Scene();
cam.position.z = 8;
const key = new THREE.DirectionalLight(0xffffff, 2.6), sky = new THREE.HemisphereLight(0xffffff, 0x222222, 0.7);
key.position.set(-4.2, 4.2, 4.4); key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = 0.02;
Object.assign(key.shadow.camera, { left: -2, right: 2, top: 2, bottom: -2 });
sky.position.set(-1, 1, 0.4);
scene.add(key, sky, k.root);
split.forEach((m) => {
  const u = m.userData;
  m.userData.lum = m.material;
  m.userData.id = new THREE.ShaderMaterial({ uniforms: { v: { value: new THREE.Vector3(u.ramp * 8 / 255, (u.part % 32) * 8 / 255, 1) } }, side: THREE.DoubleSide, clipping: true,
    vertexShader: '#include <clipping_planes_pars_vertex>\nvoid main(){ vec4 mvPosition = modelViewMatrix * vec4(position, 1.); gl_Position = projectionMatrix * mvPosition;\n#include <clipping_planes_vertex>\n}',
    fragmentShader: 'uniform vec3 v;\n#include <clipping_planes_pars_fragment>\nvoid main(){\n#include <clipping_planes_fragment>\ngl_FragColor=vec4(v,1.);}' });
});
/** name: `rest`, `idle:<u>` albo `win:<t>:<big>:<warstwa>`; warstwa over = demon w locie, dym i krople (nad polami). */
export function shoot(name, T) {
  const [kind, t, big, layer] = name.split(':');
  const p = kind === 'rest' ? {} : kind === 'idle' ? idle(Number(t)) : trap(Number(t), T, big === '1');
  cap.pose(p);
  const flying = !!p.demon && (p.demon.y ?? 0) > 1.0;
  puffs.forEach((m, i) => { const q = p.puffs?.[i]; m.visible = !!q; if (q) { m.position.set(q[0], q[1], 0.3); m.scale.setScalar(q[2]); } });
  drops.forEach((m, i) => { const q = p.drops?.[i]; m.visible = !!q; if (q) { m.position.set(q[0], q[1], 1.2); m.scale.set(q[2] / Math.sqrt(q[3]), q[2] * q[3], q[2]); m.rotation.z = q[4]; } });
  const keep = split.map((m) => m.visible);
  split.forEach((m) => { const o = inside(m, over) || (flying && inside(m, cap.demon)); if (kind !== 'win' ? inside(m, over) : o !== (layer === 'over')) m.visible = false; });
  R.clippingPlanes = kind === 'win' && layer === 'over' ? [] : [new THREE.Plane(new THREE.Vector3(0, 1, 0), 1.1 - (p.lift ?? 0) + 0.12 * Math.abs(p.rot ?? 0))];
  const out = {};
  for (const w of ['lum', 'id']) {
    R.outputColorSpace = w === 'lum' ? THREE.SRGBColorSpace : THREE.LinearSRGBColorSpace;
    split.forEach((m) => { m.material = m.userData[w]; });
    R.render(scene, cam);
    out[w] = R.domElement.toDataURL();
  }
  split.forEach((m, i) => { m.visible = keep[i]; });
  return out;
}
