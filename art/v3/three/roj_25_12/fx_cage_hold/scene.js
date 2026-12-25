// Pierścienie klatki (kind=cage) i wyciągana dusza (kind=soul). 1 jednostka = 1 komórka = 2 px gry.
// Wyjście: R = ton 0..1, G = numer części (×20); barwy, kontur i poświatę nadaje pack.py.
import * as THREE from '/three/build/three.module.js';
const K = 8, TAU = Math.PI * 2, N = 8, SYM = TAU / 6;
const kind = new URLSearchParams(location.search).get('kind');
const [W, H] = kind === 'cage' ? [64, 80] : [48, 64];
const cv = document.createElement('canvas');
const gl = new THREE.WebGLRenderer({ canvas: cv, antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.setSize(W * K, H * K, false); gl.setClearColor(0, 0);
gl.outputColorSpace = THREE.LinearSRGBColorSpace;
const mat = (part, o = {}) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide,
  uniforms: { part: { value: part }, half_: { value: 0 }, rune: { value: o.rune || 0 }, wear: { value: o.wear || 0 } },
  vertexShader: `varying vec3 n,w,o; void main(){ o=position; vec4 q=modelMatrix*vec4(position,1.); w=q.xyz;
    n=mat3(modelMatrix)*normal; gl_Position=projectionMatrix*viewMatrix*q; }`,
  fragmentShader: `varying vec3 n,w,o; uniform float part,half_,rune,wear;
    float h(vec2 p){ return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5); }
    void main(){
      if(half_>0. && w.z<0.) discard; if(half_<0. && w.z>=0.) discard;
      float a=mod(atan(o.z,o.x)+${TAU},${SYM});
      if(rune>0.){ float c=a/${SYM}*12.; float i=floor(c);
        if(i<3.||i>8.||mod(i,2.)<.5) { if(!(i==6.&&abs(o.y)<.5)) discard; }  // trzy znaki między klamrami
        if(i==3. && o.y<-.5) discard; if(i==7. && o.y>.5) discard; }
      vec3 m=normalize(n); if(dot(m,cameraPosition-w)<0.) m=-m;
      float s=.06+.92*max(0.,dot(m,normalize(vec3(-.55,.8,.5))));
      if(half_<0.) s*=.72;
      s+=wear*(h(floor(vec2(a*9.,o.y*.8)))-.5);
      gl_FragColor=vec4(clamp(s,0.,1.),part*20./255.,0.,1.);
    }` });
const scene = new THREE.Scene();
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
const el = kind === 'cage' ? .31 : 0;                 // kąt patrzenia z góry
cam.position.set(0, Math.sin(el) * 150, Math.cos(el) * 150); cam.lookAt(0, 0, 0); cam.updateMatrixWorld();
const mats = [];
const mk = (g, p, o) => { const m = mat(p, o); mats.push(m); return new THREE.Mesh(g, m); };
let pose;

if (kind === 'cage') {
  const band = (r, h, t) => new THREE.LatheGeometry([[r - t, -h], [r, -h], [r, h], [r - t, h], [r - t, -h]].map((p) => new THREE.Vector2(...p)), 96);
  const rings = [
    { y: 5, r: 26.5, tilt: .27, ax: .4, dir: 1, ph: 0 },
    { y: -18, r: 25, tilt: -.17, ax: -.4, dir: -1, ph: .4 }].map((d) => {
    const lean = new THREE.Group(), spin = new THREE.Group();
    lean.add(spin); scene.add(lean);
    spin.add(mk(band(d.r, 2.2, 1.6), 1, { wear: .22 }));
    for (const s of [-1, 1]) {                         // kryzy na obu krawędziach obręczy
      const e = mk(band(d.r + .7, .55, 3), 2, { wear: .12 }); e.position.y = s * 2.1; spin.add(e);
    }
    spin.add(mk(new THREE.CylinderGeometry(d.r + .25, d.r + .25, 2.9, 96, 1, true), 4, { rune: 1 }));
    spin.add(mk(new THREE.CylinderGeometry(d.r - 1.85, d.r - 1.85, 2.9, 96, 1, true), 4, { rune: 1 }));
    for (let i = 0; i < 6; i++) {
      const g = new THREE.Group(); g.rotation.y = -i * SYM; spin.add(g);
      const c = mk(new THREE.BoxGeometry(4.6, 7.4, 4.2), 3); c.position.x = d.r - .6; g.add(c);           // klamra
      const b = mk(new THREE.CylinderGeometry(1.15, 1.15, 1.4, 8), 5); b.rotation.z = Math.PI / 2; b.position.x = d.r + 2.4; g.add(b); // nit
      const s = mk(new THREE.ConeGeometry(1.7, 6.5, 6), 6); s.rotation.z = Math.PI / 2; s.position.x = d.r - 6; g.add(s);             // kolec do środka
    }
    return { d, lean, spin };
  });
  pose = (f) => rings.forEach(({ d, lean, spin }) => {
    const t = f / N, p = TAU * (t + d.ph);
    spin.rotation.y = d.dir * SYM * t + d.ph;
    lean.position.y = d.y + Math.sin(p) * .9;
    lean.rotation.set(d.tilt * d.ax + Math.cos(p) * .05, 0, d.tilt + Math.sin(p) * .05);
    const k = 1 - .07 * Math.pow(.5 + .5 * Math.cos(TAU * t), 2);  // zacisk raz na pętlę, wszystkie naraz
    lean.scale.set(k, 1, k);
  });
} else {
  // dusza: rura o zmiennym promieniu; głowa u góry, ogon zostaje na dole i odrywa się
  const S = 40, R = 20, geo = new THREE.BufferGeometry(), idx = [];
  geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array((S + 1) * (R + 1) * 3), 3));
  for (let i = 0; i < S; i++) for (let j = 0; j < R; j++) { const a = i * (R + 1) + j, b = a + R + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
  geo.setIndex(idx);
  const body = mk(geo, 7); body.frustumCulled = false; scene.add(body);
  const ball = (p, x, y, z) => { const m = mk(new THREE.SphereGeometry(1, 16, 12), p); m.scale.set(x, y, z); scene.add(m); return m; };
  const eyes = [ball(8, 1.35, 2, 1), ball(8, 1.35, 2, 1)], mouth = ball(8, 1.2, 1.9, 1), arms = [ball(7, 1.9, 4.6, 1.9), ball(7, 1.9, 4.6, 1.9)];
  //        głowa  ogon  promień wychylenie otwarcie ust
  const KEY = [[-19, -31, 7.0, .3, .6], [-11, -31, 7.6, .8, 1], [-3, -30, 7.4, 1.3, 1.3], [5, -26, 7.0, 1.6, 1.6],
    [12, -18, 6.5, 1.5, 1.8], [18, -8, 5.7, 1.2, 1.8], [23, 3, 4.6, .8, 1.5], [27, 14, 3.2, .4, 1]];
  pose = (f) => {
    const [top, bot, rad, sw, mo] = KEY[f], L = top + rad - bot, at = geo.attributes.position;
    const cx = (y) => Math.sin((y - top) * .2 + f * .9) * sw * Math.min(1, Math.max(0, (top - y) / 14)) * 1.6;
    for (let i = 0; i <= S; i++) {
      const u = i / S, y = top + rad - u * L, q = Math.min(1, (u * L) / rad);
      const k = u * L < rad ? Math.sqrt(1 - (1 - q) ** 2) : Math.max(.02, 1 - ((u * L - rad) / (L - rad)) ** 1.25);
      for (let j = 0; j <= R; j++) { const a = j / R * TAU; at.setXYZ(i * (R + 1) + j, cx(y) + Math.cos(a) * rad * k, y, Math.sin(a) * rad * k); }
    }
    at.needsUpdate = true; geo.computeVertexNormals();
    const s = rad / 7.4;
    eyes.forEach((e, i) => { e.position.set((i ? 2.6 : -2.6) * s, top + .8 * s, 9); e.scale.set(1.45 * s, 2.1 * s, 1); });
    mouth.position.set(0, top - 4.2 * s, 9); mouth.scale.set(1.3 * s, 1.5 * mo * s, 1);
    arms.forEach((e, i) => { const d = i ? 1 : -1; e.position.set(d * rad * 1.12, top - 3 * s + (f < 3 ? 1 : 3), 2); e.rotation.z = d * -.55; e.scale.set(1.9 * s, 4.8 * s, 1.9); });
  };
}
window.api = { frames: N, render(f) {
  const out = {}; pose(f); scene.updateMatrixWorld(true);
  for (const [n, h] of kind === 'cage' ? [['front', 1], ['back', -1]] : [['soul', 0]]) {
    mats.forEach((m) => { m.uniforms.half_.value = h; });
    gl.render(scene, cam); out[n] = cv.toDataURL('image/png');
  }
  return out;
} };
window.ready = true;
