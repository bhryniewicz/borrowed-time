// Dzwon Komornika (podmalówka): bryła obrotowa, ucho, dwa ogniwa i serce; 9 klatek wychyłu. Kadr W×H, zawieszenie w (W/2, HANG).
import * as THREE from 'three';

const W = 640, H = 640, HANG = 56, PX = 200;
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false, antialias: true });
r.setSize(W, H); r.setClearColor(0, 0); document.body.appendChild(r.domElement);
const sc = new THREE.Scene();
const cam = new THREE.OrthographicCamera(-W / 2 / PX, W / 2 / PX, HANG / PX, (HANG - H) / PX, -10, 10);
cam.position.set(0, -0.36, 1).normalize(); cam.lookAt(0, 0, 0); // lekko od dołu: widać wnętrze i serce
sc.add(new THREE.HemisphereLight(0x8d7aa8, 0x1c1420, 1.5));
const key = new THREE.DirectionalLight(0xf0cfd0, 3.4); key.position.set(-2, 2.6, 2.4); sc.add(key);
const rim = new THREE.DirectionalLight(0x8a5fc0, 2.2); rim.position.set(2.5, 0.4, -1.2); sc.add(rim);
const noise = (p) => Math.sin(p.x * 9 + p.y * 5) * Math.sin(p.y * 11 - p.z * 7) * Math.sin(p.z * 13 + p.x * 3);
const metal = (c, s = 0.55) => new THREE.MeshStandardMaterial({ color: c, roughness: s, metalness: 0.35, side: THREE.DoubleSide, vertexColors: true });
function stain(g, amp) { // zacieki i wgniecenia w kolorze wierzchołków
  const a = g.attributes.position, c = [], v = new THREE.Vector3();
  for (let i = 0; i < a.count; i++) { v.fromBufferAttribute(a, i); const n = 1 + amp * noise(v) - amp * 0.7 * Math.max(0, Math.sin(v.x * 23 + v.z * 19)) * Math.max(0, -v.y);
    c.push(n, n * 0.97, n); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); return g;
}
const prof = [[0.02, -0.40], [0.20, -0.41], [0.32, -0.47], [0.385, -0.60], [0.40, -0.63], [0.385, -0.66], [0.41, -0.90], [0.45, -1.15], [0.53, -1.36],
  [0.56, -1.40], [0.55, -1.44], [0.66, -1.56], [0.74, -1.62], [0.75, -1.69], [0.70, -1.72], [0.62, -1.66], [0.50, -1.42], [0.40, -1.10], [0.36, -0.70], [0.02, -0.52]];
const bell = new THREE.Group(), clap = new THREE.Group(), swing = new THREE.Group();
bell.add(new THREE.Mesh(stain(new THREE.LatheGeometry(prof.map((p) => new THREE.Vector2(...p)), 72), 0.30), metal(0x8a6a86)));
for (const x of [-0.13, 0.13]) { const e = new THREE.Mesh(stain(new THREE.TorusGeometry(0.12, 0.045, 10, 28), 0.2), metal(0x6d5570)); e.position.set(x * 0.6, -0.33, 0); e.rotation.y = x > 0 ? 0.6 : -0.6; bell.add(e); }
const link = new THREE.Mesh(stain(new THREE.TorusGeometry(0.12, 0.04, 10, 28), 0.2), metal(0x4b3f52)); link.scale.set(0.75, 1.25, 1); link.position.y = -0.12; swing.add(link);
const rod = new THREE.Mesh(stain(new THREE.CylinderGeometry(0.035, 0.05, 1.0, 10), 0.1), metal(0x5a4a5e)); rod.position.y = -0.5; clap.add(rod);
const ball = new THREE.Mesh(stain(new THREE.SphereGeometry(0.15, 24, 18), 0.2), metal(0xa8848c)); ball.position.y = -1.08; ball.scale.y = 1.2; clap.add(ball);
clap.position.y = -0.62; bell.add(clap); swing.add(bell); sc.add(swing);
window.api = { n: 9, shot(i) { // i 0…8 → wychył −1…1; serce zostaje z tyłu i na skraju bije o wieniec
    const k = (i - 4) / 4, a = Math.sin(k * Math.PI / 2) * 0.60;
    swing.rotation.set(0.05, 0.25, a); clap.rotation.z = -a * 0.35 + (Math.abs(k) > 0.9 ? Math.sign(k) * 0.42 : 0);
    r.render(sc, cam); return r.domElement.toDataURL('image/png'); } };
