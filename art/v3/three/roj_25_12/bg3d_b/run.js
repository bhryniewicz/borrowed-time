import { THREE, scene, camera, aim, flush, W, H } from './kit.js';
await document.fonts.load('20px G');
const { LIGHTS } = await import('./room.js'); flush();
const R = new THREE.WebGLRenderer({ antialias: false }); R.setSize(W, H, false); R.toneMapping = THREE.NoToneMapping;
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.BasicShadowMap; R.setClearColor(0);
const T = new THREE.WebGLRenderTarget(W, H, { type: THREE.FloatType });
const buf = new Float32Array(W * H * 4);
const hal = (i, b) => { let f = 1, r = 0; while (i) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const g3 = (i, r) => { const a = hal(i, 2) * 6.283, z = hal(i, 3) * 2 - 1, s = Math.sqrt(1 - z * z); return [Math.cos(a) * s * r, z * r, Math.sin(a) * s * r]; };
async function accumulate(name, n, step) {
  const acc = new Float32Array(W * H * 3);
  for (let i = 1; i <= n; i++) { aim(hal(i, 2) - .5, hal(i, 3) - .5); step(i); R.setRenderTarget(T); R.render(scene, camera); R.readRenderTargetPixels(T, 0, 0, W, H, buf); for (let p = 0, q = 0; p < buf.length; p += 4, q += 3) { acc[q] += buf[p] / n; acc[q + 1] += buf[p + 1] / n; acc[q + 2] += buf[p + 2] / n; } }
  await fetch('/save/' + name, { method: 'POST', body: acc.buffer });
}
window.go = async (name, q) => {
  const t = performance.now(), L = [], clear = () => L.forEach((l) => { scene.remove(l); l.dispose(); });
  const glows = []; scene.traverse((o) => { if (o.material?.isMeshBasicMaterial) glows.push(o); });
  glows.forEach((o) => { o.visible = name === 'emit' || name === 'normal'; });
  if (name === 'emit') await accumulate(name, 8, () => {});
  else if (name === 'normal') { scene.overrideMaterial = new THREE.MeshNormalMaterial(); await accumulate(name, 4, () => {}); scene.overrideMaterial = null; }
  else if (name === 'amb') { // wiele kierunkowych z półsfery = miękkie światło z okluzją
    const d = new THREE.DirectionalLight(0xffffff, 3); L.push(d, d.target); scene.add(d, d.target); d.castShadow = true; d.shadow.mapSize.set(2048, 2048);
    Object.assign(d.shadow.camera, { left: -11, right: 11, top: 11, bottom: -11, near: 1, far: 50 }); d.shadow.bias = -.002; d.shadow.normalBias = .03;
    await accumulate(name, q * 3, (i) => { const u = hal(i, 5), v = hal(i, 7), y = .12 + .88 * u, s = Math.sqrt(1 - y * y), a = Math.PI * (.08 + .97 * v); d.target.position.set(0, 0, 4); d.position.set(Math.cos(a) * s * 22, y * 22, 4 + Math.abs(Math.sin(a)) * s * 22); });
  } else {
    const P = LIGHTS[name].map(([x, y, z, k]) => { const l = new THREE.PointLight(0xffffff, k, 0, 1.7); l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.camera.near = .05; l.shadow.camera.far = 25; l.shadow.bias = -.004; l.shadow.normalBias = .02; l.position.set(x, y, z); L.push(l); scene.add(l); return l; });
    await accumulate(name, q, (i) => P.forEach((l, k) => { const [x, y, z, , r] = LIGHTS[name][k], o = g3(i, r * Math.cbrt(hal(i, 5))); l.position.set(x + o[0], y + o[1], z + o[2]); }));
  }
  clear(); return Math.round(performance.now() - t);
};
window.ready = true;
