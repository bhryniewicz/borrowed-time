import { THREE, st } from './kit.js'; import { build } from './ui.js'; import { office } from './office.js';
const R = new THREE.WebGLRenderer({ antialias: false }); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.toneMapping = THREE.NoToneMapping; R.shadowMap.enabled = true; R.shadowMap.type = THREE.BasicShadowMap; R.setClearColor(0, 0);
const hal = (i, b) => { let f = 1, r = 0; while (i) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const depthM = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying float d; void main(){ vec4 p=modelViewMatrix*vec4(position,1.); d=-p.z; gl_Position=projectionMatrix*p; }', fragmentShader: 'varying float d; void main(){ gl_FragColor=vec4(d,1.,0.,1.); }' });
let T, buf;
window.make = (name, a) => { name === 'office' ? office() : build(name, a || {}); T?.dispose(); R.setSize(st.W, st.H, false); T = new THREE.WebGLRenderTarget(st.W, st.H, { type: THREE.FloatType }); buf = new Float32Array(st.W * st.H * 4); return [st.W, st.H, st.keyK || 1]; };
window.layer = async (file, name, n) => {
  const { scene, cam, W, H } = st, acc = new Float32Array(W * H * 4), L = [], o = st.office, ctr = o ? [0, 1.5, -5] : [W / 2, H / 2, 0], D = o ? 40 : Math.max(W, H) * 1.2; let step = () => {};
  st.on.value = name === 'emit' ? 1 : 0; scene.overrideMaterial = name === 'depth' ? depthM : null; if (name === 'emit' || name === 'depth') n = 8;
  if (name === 'amb' || name === 'key') {
    const d = new THREE.DirectionalLight(0xffffff, 3), e = o ? 12 : Math.max(W, H) * .62; d.castShadow = true; d.shadow.mapSize.set(2048, 2048); Object.assign(d.shadow.camera, { left: -e, right: e, top: e, bottom: -e, near: D * .02, far: D * 2.4 }); d.shadow.bias = -.002; d.shadow.normalBias = o ? .03 : 1.0; d.target.position.set(...ctr); L.push(d, d.target);
    step = (i) => { let v; const a = hal(i, 5) * 6.283, u = hal(i, 7); if (name === 'key') { const j = .16 * Math.sqrt(u); v = (o ? st.key : [-.55, .72, .62]).slice(); v[0] += j * Math.cos(a); v[1] += j * Math.sin(a); } else { const z = o ? -.1 + 1.05 * u : .12 + .85 * u, s = Math.sqrt(Math.max(0, 1 - z * z)); v = o ? [Math.cos(a) * s, z, Math.sin(a) * s] : [Math.cos(a) * s, Math.sin(a) * s, z]; }
      const l = Math.hypot(...v); d.position.set(ctr[0] + v[0] / l * D, ctr[1] + v[1] / l * D, ctr[2] + v[2] / l * D); };
  } else if (st.lights[name]) {
    const P = st.lights[name].map(([x, y, z, r, sh = 1]) => { const l = new THREE.PointLight(0xffffff, r * r * 3.1, 0, 2); l.castShadow = !!sh; l.shadow.mapSize.set(512, 512); l.shadow.camera.near = r * .05; l.shadow.camera.far = r * 30; l.shadow.bias = -.004; l.shadow.normalBias = o ? .02 : .8; L.push(l); return [l, x, o ? y : H - y, z, r * (o ? .06 : .16)]; });
    step = (i) => P.forEach(([l, x, y, z, r]) => { const a = hal(i, 5) * 6.283, c = hal(i, 7) * 2 - 1, s = Math.sqrt(1 - c * c); l.position.set(x + Math.cos(a) * s * r, y + c * r, z + Math.sin(a) * s * r); }); if (!P.length) n = 0;
  }
  L.forEach((l) => scene.add(l));
  for (let i = 1; i <= n; i++) { cam.setViewOffset(W, H, hal(i, 2) - .5, hal(i, 3) - .5, W, H); cam.updateProjectionMatrix(); step(i); R.setRenderTarget(T); R.clear(); R.render(scene, cam); R.readRenderTargetPixels(T, 0, 0, W, H, buf); for (let p = 0; p < buf.length; p++) acc[p] += buf[p] / n; }
  L.forEach((l) => { scene.remove(l); l.dispose?.(); }); await fetch('/save/' + file, { method: 'POST', body: acc.buffer });
};
window.ready = true;
