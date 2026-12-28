// Podmalówki efektów Głównego destylatora: ssawka, odcinek węża, mosiężna oprawa kolby; maluje fx.py. Szkło i mapę kolby
// robi ../mapa.py z tych samych buforów co figura.
import * as THREE from 'three';
const r = new THREE.WebGLRenderer({ alpha: true, premultipliedAlpha: false, preserveDrawingBuffer: true, antialias: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; document.body.append(r.domElement);

// --- bryły z mosiądzu i gumy
const brass = new THREE.MeshStandardMaterial({ color: 0x9a7a72, roughness: 0.55, metalness: 0.25 });
const dark = new THREE.MeshStandardMaterial({ color: 0x4b3a44, roughness: 0.8 });
const rubber = new THREE.MeshStandardMaterial({ color: 0x6d3f62, roughness: 0.6 });
const flesh = new THREE.MeshStandardMaterial({ color: 0x8c4a58, roughness: 0.45 });
const put = (g, geo, m, x = 0, y = 0, z = 0, rx = 0, rz = 0) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.rotation.set(rx, 0, rz); g.add(o); return o; };
const lathe = (pts) => new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(...p)), 72);
const PARTS = {
  // ssawka pijawki: otwór w górę, wieniec haczyków, u dołu wąż
  cup(g) {
    put(g, lathe([[0.62, -4.9], [0.62, -2.6], [0.9, -2.5], [0.9, -2.1], [0.7, -2.0], [0.8, -1.2], [1.5, 0.2], [2.7, 1.3], [3.3, 1.9], [3.35, 2.3], [2.9, 2.35], [2.3, 1.5], [0.5, 0]]), brass, 0, 0, 0, 0.42);
    put(g, new THREE.TorusGeometry(2.75, 0.34, 20, 80), flesh, 0, 2.05, 0.85, Math.PI / 2 + 0.42);
    put(g, new THREE.CircleGeometry(2.7, 60), dark, 0, 2.0, 0.85, -Math.PI / 2 + 0.42);
    for (let i = 0; i < 9; i++) { const a = i / 9 * Math.PI * 2 + 0.17, c = Math.cos(a), s = Math.sin(a);
      put(g, new THREE.ConeGeometry(0.24, 1.35, 10), brass, c * 2.95, 2.35 - s * 1.1 + 0.35, 0.9 + s * 2.4, 0, c * 0.35); }
    for (let i = 0; i < 3; i++) put(g, new THREE.TorusGeometry(0.68, 0.15, 14, 48), rubber, 0, -3.1 - i * 0.62, 0, Math.PI / 2 + 0.42);
  },
  // odcinek węża: 4 żebra na kadr, powtarza się w poziomie
  hose(g) {
    put(g, new THREE.CylinderGeometry(1.15, 1.15, 14, 48), rubber, 0, 0, 0, 0, Math.PI / 2);
    for (let i = -3; i <= 3; i++) put(g, new THREE.TorusGeometry(1.2, 0.3, 18, 48), i % 2 ? rubber : flesh, i * 2.56, 0, 0).rotation.set(0, Math.PI / 2, 0);
  },
  // oprawa kolby (kula w środku kadru, promień 3): szyjka z kołnierzem u góry, uchwyt i trzy łapy
  mount(g) {
    put(g, lathe([[0.95, 2.75], [1.25, 2.8], [1.25, 3.15], [0.85, 3.25], [0.8, 4.2], [1.05, 4.3], [1.05, 4.65], [0.7, 4.7]]), brass);
    put(g, new THREE.TorusGeometry(3.12, 0.2, 18, 96), dark, 0, 0, 0);
    for (const a of [-2.3, -1.57, -0.84]) { const c = Math.cos(a), s = Math.sin(a);
      put(g, new THREE.ConeGeometry(0.42, 1.7, 14), brass, c * 3.25, s * 3.25, 0.4, 0, a + Math.PI / 2);
      put(g, new THREE.SphereGeometry(0.4, 20, 14), brass, c * 3.75, s * 3.75, 0.3); }
    for (const x of [-1, 1]) put(g, new THREE.SphereGeometry(0.34, 20, 14), brass, x * 3.2, 0, 0.4);
  },
};
function part(id) {
  const g = new THREE.Group(), s = new THREE.Scene(), cam = new THREE.OrthographicCamera(-5.12, 5.12, 5.12, -5.12, 0.1, 60); cam.position.z = 25;
  s.add(g, new THREE.AmbientLight(0x9080a8, 0.9));
  for (const [c, p, x, y, z] of [[0xffe6ea, 2.6, -5, 8, 6], [0xa04058, 1.4, 8, -2, 3], [0x64a070, 1.0, -3, -7, 4]]) {
    const l = new THREE.DirectionalLight(c, p); l.position.set(x, y, z); s.add(l); }
  PARTS[id](g); r.setPixelRatio(1); r.setSize(768, 768, false); r.setClearColor(0, 0); r.clear(); r.outputColorSpace = THREE.SRGBColorSpace; r.render(s, cam);
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return r.domElement.toDataURL('image/png');
}
window.api = { parts: Object.keys(PARTS), part };
