// Rekwizyty ekranu „kurs udziałów”: pinezka (pin) i pióro rejestratora umoczone we krwi (pen). three.js = aparat poza
// grą: PNG z przezroczystym tłem, potem kreska tuszu w art/v3/gen_share_track.py. Światło z lewej-góry.
import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';

const SIZE = 1024;
const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
r.setSize(SIZE, SIZE);
r.setClearColor(0, 0);
r.toneMapping = THREE.ACESFilmicToneMapping;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
scene.environment = new THREE.PMREMGenerator(r).fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.45;
const key = new THREE.DirectionalLight(0xffe2d8, 3.6);
key.position.set(-4, 6, 5);
key.castShadow = true;
key.shadow.mapSize.set(2048, 2048);
Object.assign(key.shadow.camera, { left: -4, right: 4, top: 4, bottom: -4 });
scene.add(key);
const rim = new THREE.DirectionalLight(0x8a6cc0, 1.6);
rim.position.set(5, -1, 2);
scene.add(rim);
const cam = new THREE.OrthographicCamera(-2, 2, 2, -2, 0.1, 40);
cam.position.set(0, 0, 12);

const mat = (color, metalness, roughness, more = {}) => new THREE.MeshPhysicalMaterial({ color, metalness, roughness, ...more });
const lathe = (pts, m) => new THREE.Mesh(new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(p[0], p[1])), 96), m);
const blood = mat(0x9c0a0d, 0, 0.12, { clearcoat: 1 });

function pin() {
  const g = new THREE.Group();
  const red = mat(0xb01216, 0, 0.28, { clearcoat: 0.8, clearcoatRoughness: 0.2 });
  g.add(lathe([[0, 1.12], [0.5, 1.1], [0.66, 1.0], [0.68, 0.88], [0.58, 0.78], [0.36, 0.7], [0.3, 0.45], [0.34, 0.2],
    [0.62, 0.06], [0.78, -0.04], [0.78, -0.14], [0.6, -0.2], [0, -0.2]], red));
  g.add(lathe([[0.075, -0.18], [0.07, -0.9], [0.0, -1.25]], mat(0xb8b4c4, 1, 0.25)));
  g.rotation.set(0.62, 0, -0.42);
  g.position.set(-0.1, 0.12, 0);
  return g;
}

function pen() {
  const g = new THREE.Group();  // stalówka w (0,0,0), trzonek w górę osi Y
  const s = new THREE.Shape();
  s.moveTo(0, 0);
  s.bezierCurveTo(0.05, 0.25, 0.23, 0.5, 0.25, 0.85);
  s.lineTo(0.2, 1.25);
  s.lineTo(-0.2, 1.25);
  s.lineTo(-0.25, 0.85);
  s.bezierCurveTo(-0.23, 0.5, -0.05, 0.25, 0, 0);
  const hole = new THREE.Path();
  hole.absarc(0, 0.7, 0.055, 0, Math.PI * 2);
  s.holes.push(hole);
  const slit = new THREE.Path();
  slit.moveTo(-0.008, 0.06); slit.lineTo(0.008, 0.06); slit.lineTo(0.008, 0.63); slit.lineTo(-0.008, 0.63);
  s.holes.push(slit);
  const geo = new THREE.ExtrudeGeometry(s, { depth: 0.03, bevelEnabled: true, bevelSize: 0.012, bevelThickness: 0.012, curveSegments: 40 });
  const p = geo.attributes.position;  // blacha stalówki wygięta w łuk
  for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) - p.getX(i) ** 2 * 1.9);
  geo.computeVertexNormals();
  g.add(new THREE.Mesh(geo, mat(0xb39a86, 1, 0.3)));
  // krew na czubku: zanurzona stalówka
  const wet = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), blood);
  wet.scale.set(0.105, 0.24, 0.08);
  wet.position.set(0, 0.27, 0.0);
  g.add(wet);
  const bead = new THREE.Mesh(new THREE.SphereGeometry(0.06, 32, 24), blood);
  bead.position.set(0.0, 0.05, 0.02);
  g.add(bead);
  g.add(lathe([[0.0, 1.02], [0.2, 1.04], [0.225, 1.1], [0.225, 1.5], [0.25, 1.53], [0.25, 1.6], [0.2, 1.64]], mat(0x6e6a7c, 1, 0.34)));
  const wood = mat(0x2a1a20, 0, 0.38, { clearcoat: 0.6 });
  g.add(lathe([[0.19, 1.6], [0.23, 1.75], [0.26, 2.1], [0.2, 2.6], [0.16, 3.2], [0.12, 4.2], [0.07, 4.75], [0, 4.8]], wood));
  g.add(lathe([[0.265, 2.06], [0.285, 2.1], [0.265, 2.14]], mat(0xa9927f, 1, 0.3)));
  g.rotation.set(-0.3, 0.3, -2.25, 'ZXY');  // trzonek w prawy dół: nie zasłania karteczek nad linią
  g.position.set(-1.75, 1.4, 0);
  return g;
}

const things = { pin, pen };
window.shot = (id) => {
  const g = things[id]();
  g.traverse((o) => { if (o.isMesh) { o.castShadow = o.receiveShadow = true; o.material.side = THREE.DoubleSide; } });
  scene.add(g);
  r.render(scene, cam);
  scene.remove(g);
  return r.domElement.toDataURL('image/png');
};
window.ready = true;
