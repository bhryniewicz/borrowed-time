import { THREE, scene, camera, aim, flush, W, H, G, EMIT } from './kit.js';
const { LIGHTS } = await import('./room.js'); const { bossReady } = await import('./boss.js'); await bossReady; flush();
const S = +new URLSearchParams(location.search).get('s') || 1, w = Math.round(W * S), h = Math.round(H * S);
const R = new THREE.WebGLRenderer({ antialias: false }); R.setSize(w, h, false); R.toneMapping = THREE.NoToneMapping;
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.BasicShadowMap; R.setClearColor(0, 0);
const T = new THREE.WebGLRenderTarget(w, h, { type: THREE.FloatType }), buf = new Float32Array(w * h * 4);
const hal = (i, b) => { let f = 1, r = 0; while (i) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const g3 = (i, r) => { const a = hal(i, 2) * 6.283, z = hal(i, 3) * 2 - 1, s = Math.sqrt(1 - z * z); return [Math.cos(a) * s * r, z * r, Math.sin(a) * s * r]; };
const depthM = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: `varying float d; void main(){ vec4 p=vec4(position,1.);
#ifdef USE_INSTANCING
 p=instanceMatrix*p;
#endif
 p=modelViewMatrix*p; d=-p.z; gl_Position=projectionMatrix*p; }`, fragmentShader: 'varying float d; void main(){ gl_FragColor=vec4(d,1.,0.,1.); }' });
async function accumulate(name, n, step) {
  const acc = new Float32Array(w * h * 3);
  for (let i = 1; i <= n; i++) { aim(hal(i, 2) - .5, hal(i, 3) - .5); step(i); R.setRenderTarget(T); R.clear(); R.render(scene, camera); R.readRenderTargetPixels(T, 0, 0, w, h, buf); for (let p = 0, q = 0; p < buf.length; p += 4, q += 3) { acc[q] += buf[p] / n; acc[q + 1] += buf[p + 1] / n; acc[q + 2] += buf[p + 2] / n; } }
  await fetch('/save/' + name, { method: 'POST', body: acc.buffer });
}
window.go = async (full, q) => {
  const t = performance.now(), [grp, name] = full.split('_'), L = [], glows = [];
  for (const k in G) G[k].visible = k === grp;
  scene.traverse((o) => { if (o.material?.isMeshBasicMaterial) glows.push(o); });
  glows.forEach((o) => { o.visible = ['emit', 'normal', 'depth'].includes(name); }); EMIT.value = name === 'emit' ? 1 : 0;
  if (name === 'emit') await accumulate(full, 8, () => {});
  else if (name === 'normal' || name === 'depth') { scene.overrideMaterial = name === 'depth' ? depthM : new THREE.MeshNormalMaterial({ side: THREE.DoubleSide }); await accumulate(full, name === 'depth' ? 8 : 4, () => {}); scene.overrideMaterial = null; }
  else if (name === 'amb') {
    const d = new THREE.DirectionalLight(0xffffff, 3), e = grp === 'bg' ? 26 : 12, z0 = { bg: -6, boss: 0, front: 13 }[grp]; L.push(d, d.target); scene.add(d, d.target); d.castShadow = true; d.shadow.mapSize.set(2048, 2048);
    Object.assign(d.shadow.camera, { left: -e, right: e, top: e, bottom: -e, near: 1, far: 90 }); d.shadow.bias = -.003; d.shadow.normalBias = .04;
    await accumulate(full, q * 2, (i) => { const y = -.15 + 1.12 * hal(i, 5), s = Math.sqrt(Math.max(0, 1 - y * y)), a = Math.PI * (.02 + .96 * hal(i, 7)); d.target.position.set(0, 5, z0); d.position.set(Math.cos(a) * s * 40, 5 + y * 40, z0 + Math.sin(a) * s * 40); });
  } else {
    const def = LIGHTS[grp][name], P = def.map(([x, y, z, k]) => { const l = new THREE.PointLight(0xffffff, k, 0, 1.6); l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.camera.near = .1; l.shadow.camera.far = 60; l.shadow.bias = -.004; l.shadow.normalBias = .03; l.position.set(x, y, z); L.push(l); scene.add(l); return l; });
    await accumulate(full, q, (i) => P.forEach((l, k) => { const [x, y, z, , r] = def[k], o = g3(i, r * Math.cbrt(hal(i, 5))); l.position.set(x + o[0], y + o[1], z + o[2]); }));
  }
  L.forEach((l) => { scene.remove(l); l.dispose?.(); }); return Math.round(performance.now() - t);
};
window.ready = true;
