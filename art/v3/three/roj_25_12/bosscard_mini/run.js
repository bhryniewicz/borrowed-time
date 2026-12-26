import { THREE, scene, camera, aim, W, H, G } from './kit.js';
await document.fonts.load('20px G');
const need = new URLSearchParams(location.search).get('g').split(',');   // buduj tylko potrzebne grupy (sala potrzebuje bossa: jego cień)
const { LAMP } = need.includes('room') ? await import('./room.js') : {}, B = need.includes('room') || need.includes('boss') ? await import('./boss.js') : { wing: [], cloth: [] }, { LANT } = need.includes('front') ? await import('./front.js') : {};
const R = new THREE.WebGLRenderer({ antialias: false }); R.setSize(W, H, false); R.toneMapping = THREE.NoToneMapping;
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.BasicShadowMap; R.setClearColor(0, 0);
const T = new THREE.WebGLRenderTarget(W, H, { type: THREE.FloatType }), buf = new Float32Array(W * H * 4);
const hal = (i, b) => { let f = 1, r = 0; while (i) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
async function accumulate(name, n, step) { const alpha = name.endsWith('_mask');   // krycie z alfy (kolor instancji nie przeszkadza)
  const acc = new Float32Array(W * H * 3);
  for (let i = 1; i <= n; i++) { aim(hal(i, 2) - .5, hal(i, 3) - .5); step(i); R.setRenderTarget(T); R.render(scene, camera); R.readRenderTargetPixels(T, 0, 0, W, H, buf); for (let p = 0, q = 0; p < buf.length; p += 4, q += 3) { for (let k = 0; k < 3; k++) acc[q + k] += buf[p + k] / n; if (alpha) acc[q] += (buf[p + 3] - buf[p]) / n; } }
  await fetch('/save/' + name, { method: 'POST', body: acc.buffer });
}
// [pozycja, cel, moc, kąt, rozmycie cienia]
const SPOT = {
  room: { red: [[1, 8, -8.6], [1, 1.5, 5], 260, 1.35, .9], green: [[5.6, 4.2, .2], [1, 0, 0], 55, 1.45, .5], warm: [LAMP, [-4.6, 0, .6], 12, 1.5, .15] },
  boss: { key: [[-6.5, 11, 9], [.8, 4.5, 0], 420, .6, .9], red: [[3.2, 10, -7.5], [.9, 4.5, 0], 420, .8, .6], green: [[7.5, 1.6, 2.2], [.9, 4.2, 0], 130, .9, .5] },
  front: { red: [[1, 6, 2], [0, 3, 11], 180, 1.3, .6], green: [LANT, [-3.3, 3, 10.6], 1.6, 1.5, .05] },
};
window.go = async (g, name, q) => {
  const t = performance.now(), key = g + '_' + name, L = []; for (const k in G) G[k].visible = k === g;
  const glows = []; G[g].traverse((o) => { if (o.material?.isMeshBasicMaterial) glows.push(o); }); const back = name === 'emit' || name === 'normal' || name === 'mask'; glows.forEach((o) => { o.visible = back; });
  const ghost = []; if (g === 'room' && !back) { G.boss.visible = true; G.boss.traverse((o) => { if (o.isMesh) { ghost.push([o, o.material]); o.material = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false, side: o.material.side }); } }); }
  if (name === 'emit') { const m = []; G[g].traverse((o) => { if (o.isMesh && !o.material.isMeshBasicMaterial) { m.push([o, o.material]); o.material = new THREE.MeshBasicMaterial({ color: 0, side: 2 }); } }); await accumulate(key, 6, () => {}); m.forEach(([o, a]) => { o.material = a; }); }
  else if (name === 'normal') { scene.overrideMaterial = new THREE.MeshNormalMaterial({ side: 2 }); await accumulate(key, 6, () => {}); scene.overrideMaterial = null; }
  else if (name === 'mask') { const m = [], w = new Set(B.wing), c = new Set(B.cloth); G[g].traverse((o) => { if (o.isMesh) { m.push([o, o.material]); o.material = new THREE.MeshBasicMaterial({ color: w.has(o) ? '#ffff00' : c.has(o) ? '#ff00ff' : '#ff0000', side: 2 }); } }); await accumulate(key, 12, () => {}); m.forEach(([o, a]) => { o.material = a; }); }
  else if (name === 'amb') {
    const d = new THREE.DirectionalLight(0xffffff, 3); L.push(d, d.target); d.castShadow = true; d.shadow.mapSize.set(1536, 1536); const S = g === 'room' ? 15 : g === 'boss' ? 6 : 5; Object.assign(d.shadow.camera, { left: -S, right: S, top: S, bottom: -S, near: 1, far: 60 }); d.shadow.bias = -.002; d.shadow.normalBias = .03; scene.add(d, d.target);
    const C = g === 'front' ? [0, 3, 11] : [0, 4, 0];
    await accumulate(key, q * 3, (i) => { const y = .1 + .9 * hal(i, 5), s = Math.sqrt(1 - y * y), a = Math.PI * (.05 + .9 * hal(i, 7)); d.target.position.set(...C); d.position.set(C[0] + Math.cos(a) * s * 26, C[1] + y * 26, C[2] + Math.sin(a) * s * 26); });
  } else {
    const [p, to, k, an, r] = SPOT[g][name], l = new THREE.SpotLight(0xffffff, k, 0, an, .5, 1.5); L.push(l, l.target); l.castShadow = true; l.shadow.mapSize.set(2048, 2048); l.shadow.camera.near = .1; l.shadow.camera.far = 40; l.shadow.bias = -.003; l.shadow.normalBias = .03; scene.add(l, l.target); l.target.position.set(...to);
    await accumulate(key, q, (i) => { const a = hal(i, 2) * 6.283, z = hal(i, 3) * 2 - 1, s = Math.sqrt(1 - z * z), R = r * Math.cbrt(hal(i, 5)); l.position.set(p[0] + Math.cos(a) * s * R, p[1] + z * R, p[2] + Math.sin(a) * s * R); });
  }
  ghost.forEach(([o, a]) => { o.material = a; }); L.forEach((l) => { scene.remove(l); l.dispose?.(); }); return Math.round(performance.now() - t);
};
window.ready = true;
