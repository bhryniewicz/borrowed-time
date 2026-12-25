// Efekty pułapek-pieczęci. 1 jednostka = 1 komórka (2 px w grze), render K px na komórkę.
// Wynik to dane: R = światło albo żar, G = część (id/16). Barwy nadaje pack.py.
import * as THREE from 'three';

const K = 8, TAU = Math.PI * 2, PITCH = 0.5;
const SIZE = { stamp: [80, 80], burn: [80, 80], share: [80, 24], share_end: [24, 24], stack: [32, 32] };
export const KINDS = { stamp: 8, burn: 6, share: 6, share_end: 6, stack: 6 };
const WAX = 1, PLATE = 2, MARK = 3, IRON = 4, HOT = 5, FLAME = 6, CORD = 7, PAPER = 8, INK = 9, CRACK = 10, EDGE = 11;
const rnd = (i, k = 0) => { const v = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return v - Math.floor(v); };

const vert = `varying vec3 vN, vW; varying vec2 vUv; void main(){ vUv=uv; vN=mat3(modelMatrix)*normal; vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`;
const frag = `uniform float id, val, clipY; varying vec3 vN, vW;
void main(){ if(vW.y<clipY) discard; vec3 n=normalize(vN); if(!gl_FrontFacing) n=-n;
 float l=clamp(.22+.85*dot(n,normalize(vec3(-.55,.7,.5))),0.,1.); gl_FragColor=vec4(val<0.?l:val, id/16., 0., 1.); }`;
const mat = (id, val = -1, clipY = -1e3) => new THREE.ShaderMaterial({ vertexShader: vert, fragmentShader: frag, side: THREE.DoubleSide,
  uniforms: { id: { value: id }, val: { value: val }, clipY: { value: clipY } } });

// język ognia na płaszczu walca: szum o okresie 1 w pionie, przesuw o cały okres na pętlę
const flameFrag = `uniform float t, seed; uniform float sideH, frontH; varying vec2 vUv; varying vec3 vN;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7))+seed)*43758.5453); }
float vn(vec2 p, vec2 per){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 float a=h(mod(i,per)), b=h(mod(i+vec2(1,0),per)), c=h(mod(i+vec2(0,1),per)), d=h(mod(i+1.,per)); return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
void main(){ float a=vUv.x, y=vUv.y; float side=pow(abs(sin(a*6.28318)),3.);  // a=0 i .5: przód i tył
 float lim=mix(frontH, sideH, side)*(.62+.6*vn(vec2(a*20., t*3.), vec2(20.,3.)));
 float q=y/lim, bend=(vn(vec2(a*16., y*4.-t*4.), vec2(16.,4.))-.5)*.05*q;
 float n=.68*vn(vec2((a+bend)*22., y*5.-t*5.), vec2(22.,5.))+.32*vn(vec2((a+bend)*44., y*10.-t*10.), vec2(44.,10.));
 float heat=n*1.35+.2-q*.9; if(heat<.28) discard;
 gl_FragColor=vec4(clamp((heat-.28)*1.25,0.,1.), 6./16., 0., 1.); }`;

const flat = (g) => g.rotateX(-Math.PI / 2); // kształt XY → leży na posadzce
const ext = (s, y, depth, bevel = .5) => flat(new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 2, curveSegments: 14 })).translate(0, y, 0);
const poly = (p) => new THREE.Shape(p.map(([x, y]) => new THREE.Vector2(x, y)));
const ringS = (a, b) => { const s = new THREE.Shape(); s.absarc(0, 0, b, 0, TAU, false); const h = new THREE.Path(); h.absarc(0, 0, a, 0, TAU, true); s.holes.push(h); return s; };

function seal(R, hot = 0) { // lakowa pieczęć z krzyżem w obręczy – znak jak na bębnach i pułapkach
  const g = new THREE.Group(), add = (geo, id, v = -1) => g.add(new THREE.Mesh(geo, mat(id, v, 0)));
  const lob = []; for (let i = 0; i < 64; i++) { const a = i / 64 * TAU, r = R * (1 + .055 * Math.cos(a * 9 + .6) + .03 * Math.sin(a * 4 + 1)); lob.push([Math.cos(a) * r, Math.sin(a) * r]); }
  add(ext(poly(lob), 0, R * .16, R * .05), WAX);
  add(flat(new THREE.CircleGeometry(R * .74, 40)).translate(0, R * .225, 0), PLATE, hot ? .8 : .35);
  add(ext(ringS(R * .7, R * .8), R * .2, R * .07, R * .02), WAX);
  const b = R * .11, L = R * .52;
  add(ext(poly([[-b, -L], [b, -L], [b, b * .4], [L * .8, b * .4], [L * .8, b * 2.4], [b, b * 2.4], [b, L], [-b, L], [-b, b * 2.4], [-L * .8, b * 2.4], [-L * .8, b * .4], [-b, b * .4]]), R * .22, R * .08, .3), MARK, hot ? 1 : .72);
  return g;
}
const M = (geo, id, v = -1, c = -1e3) => new THREE.Mesh(geo, mat(id, v, c));

const build = {
  stamp(root, f) {
    const h = [50, 22, 0, 0, 0, 0, 0, 0][f], tilt = [.42, .16, 0, 0, 0, 0, 0, 0][f];
    const s = seal(18, f === 2 || f === 3); s.position.y = h; s.rotation.set(tilt, [-.5, -.2, 0, 0, 0, 0, 0, 0][f], tilt * .5);
    if (f === 2) s.scale.set(1.12, .6, 1.12);
    root.add(s);
    if (f < 2) { // kolec pod pieczęcią i smugi pędu
      const p = M(new THREE.ConeGeometry(4.6, 27, 6).rotateX(Math.PI).translate(0, -13.5, 0), IRON, -1, 0); s.add(p);
      const n = f ? 9 : 5;
      for (let i = 0; i < n; i++) { const a = (i + .5) / n * TAU, L = f ? 16 + 16 * rnd(i) : 7 + 5 * rnd(i);
        root.add(M(new THREE.BoxGeometry(1.1, L, 1.1).translate(Math.cos(a) * 16.5, h + 9 + L / 2, Math.sin(a) * 16.5), HOT, .3 + .4 * rnd(i, 2))); }
      const w = f ? 19 : 11; root.add(M(ext(ringS(w - (f ? 2.2 : 1.6), w), .1, .1, .05), HOT, f ? .55 : .3)); // cel na posadzce
    }
    if (f >= 2 && f <= 5) { // fala, promienie, okruchy laku
      const r = [23, 27, 29.5, 30.5][f - 2], t = [3.6, 2.4, 1.6, 1][f - 2];
      root.add(M(ext(ringS(r - t, r), .1, .1, .05), HOT, [1, .75, .5, .25][f - 2]));
      if (f < 4) for (let i = 0; i < 13; i++) { const a = i / 13 * TAU + .2, L = (f === 2 ? 20 : 13) * (.7 + .6 * rnd(i, 3)), c = new THREE.ConeGeometry(f === 2 ? 1.9 : 1.2, L, 4).translate(0, L / 2, 0);
        const m = M(c, HOT, f === 2 ? .95 : .6); m.position.set(Math.cos(a) * (f === 2 ? 18 : 22), 1, Math.sin(a) * (f === 2 ? 18 : 22)); m.rotation.set(Math.sin(a) * .62, 0, -Math.cos(a) * .62); root.add(m); }
      const tt = [.12, .4, .7, 1][f - 2];
      for (let i = 0; i < 16; i++) { const a = rnd(i, 5) * TAU, d = 17 + tt * (8 + 11 * rnd(i, 6)), y = 1 + tt * (62 + 50 * rnd(i, 7)) - tt * tt * (72 + 34 * rnd(i, 7));
        if (y < 0) continue; const z = 1.3 + 1.5 * rnd(i, 8), m = M(new THREE.BoxGeometry(z * 1.5, z, z), WAX); m.position.set(Math.cos(a) * d * .92, y, Math.sin(a) * d * .9); m.rotation.set(i + tt * 5, i * 2, tt * 4); root.add(m); }
    }
    if (f >= 3) for (let i = 0; i < 9; i++) { // pęknięcia posadzki
      let a = i / 9 * TAU + .3 * rnd(i, 9), x = Math.cos(a) * 17, z = Math.sin(a) * 17; const n = 2 + (rnd(i, 4) > .5);
      for (let k = 0; k < n; k++) { a += (rnd(i, 20 + k) - .5) * 1.1; const L = 4 + 2.5 * rnd(i, 30 + k), nx = x + Math.cos(a) * L, nz = z + Math.sin(a) * L;
        const m = M(new THREE.BoxGeometry(L + .6, .2, 2.2 - k * .5), CRACK, [0, 0, 0, .9, .7, .5, .3, .15][f]); m.position.set((x + nx) / 2, .15, (z + nz) / 2); m.rotation.y = -a; root.add(m); x = nx; z = nz; }
    }
  },
  burn(root, f) {
    const t = f / 6;
    root.add(M(ext(ringS(23.5, 25.5), 0, .1, .05), HOT, .45));
    for (const [r, H, seed, sh, fh] of [[25, 62, 1.7, 1., .15], [20, 46, 9.3, .9, .1]]) {
      const g = new THREE.CylinderGeometry(r * .72, r, H, 96, 60, true).translate(0, H / 2, 0);
      root.add(new THREE.Mesh(g, new THREE.ShaderMaterial({ vertexShader: vert, fragmentShader: flameFrag, side: THREE.DoubleSide,
        uniforms: { t: { value: t }, seed: { value: seed }, sideH: { value: sh }, frontH: { value: fh } } })));
    }
    for (let i = 0; i < 14; i++) { // iskry w górę, każda jeden obieg na pętlę
      const p = (rnd(i, 1) + t) % 1, a = rnd(i, 2) * TAU, s = 1.9 * (1 - p * .75), r = 24 - 7 * p;
      const m = M(new THREE.OctahedronGeometry(s), HOT, 1 - p * .8); m.position.set(Math.cos(a) * r + Math.sin(p * TAU + i) * 2, 18 + p * 52, Math.sin(a) * r * .6); root.add(m); }
  },
  share(root, f) { // skręcona nić; wszystko okresowe co 80 komórek
    const t = f / 6, base = (x) => 1.6 * Math.sin(x / 80 * TAU) * Math.cos(t * TAU);
    for (let s = 0; s < 2; s++) {
      const pts = []; for (let i = -10; i <= 170; i++) { const x = i / 2, a = x / 16 * TAU + s * Math.PI - t * TAU; pts.push(new THREE.Vector3(x, base(x) + Math.sin(a) * 2.7, Math.cos(a) * 2.7)); }
      root.add(M(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 720, 1.55, 8), s ? CORD : WAX));
    }
    for (let k = -1; k < 3; k++) { const c = (k + t) * 40; // impuls klątwy: co 40 komórek, jeden skok na pętlę
      for (let j = 0; j < 7; j++) { const x = c - j * 1.9, m = M(new THREE.OctahedronGeometry(3.3 - j * .4), HOT, 1 - j * .13); m.position.set(x, base(x), 5); root.add(m); } }
    for (let i = 0; i < 10; i++) { const p = (rnd(i, 1) + t) % 1, x = i * 8 + 3, m = M(new THREE.BoxGeometry(1.5, 1.5, 1.5), HOT, .8 - p * .6);
      m.position.set(x, (i % 2 ? 1 : -1) * (5 + p * 5), 0); root.add(m); }
  },
  share_end(root, f) {
    const t = f / 6, pu = .5 + .5 * Math.cos(t * TAU), s = seal(8.2, pu > .7); s.rotation.x = Math.PI / 2 - .12; s.traverse((m) => { if (m.material) m.material.uniforms.clipY.value = -1e3; }); root.add(s);
    for (let k = 0; k < 2; k++) root.add(M(new THREE.TorusGeometry(8.7, .75, 6, 40).rotateZ(k).rotateX(.5 - k).rotateY(.4 - k * .8), CORD));
    for (let i = 0; i < 4; i++) { const a = i * TAU / 4 + TAU / 8, r = 9.8 + 1.2 * pu, m = M(new THREE.OctahedronGeometry(.7 + .7 * pu), HOT, .4 + .6 * pu); m.position.set(Math.cos(a) * r, Math.sin(a) * r, 9); root.add(m); }
  },
  stack(root, f) { // poziom 1..6 = tyle kart; karta to druk z czerwonym pasem i szarpanym brzegiem
    const n = f + 1, W = 11.2, D = 7.6, TH = 2.2, STEP = 3.3;
    for (let i = 0; i < n; i++) {
      const g = new THREE.Group(), p = [], N = 9;
      for (let k = 0; k <= N; k++) p.push([-W + 2 * W * k / N, -D + .7 * rnd(i * 31 + k, 3)]);
      for (let k = 0; k <= N; k++) p.push([W - 2 * W * k / N, D - .5 * rnd(i * 37 + k, 4)]);
      g.add(M(flat(new THREE.ExtrudeGeometry(poly(p), { depth: TH, bevelEnabled: false })), EDGE));
      g.add(M(flat(new THREE.ShapeGeometry(poly(p))).translate(0, TH + .02, 0), PAPER, .8));
      g.add(M(flat(new THREE.PlaneGeometry(W * 1.74, 3)).translate(0, TH + .05, -D + 2.9), INK, .7));
      if (i === n - 1) {
        if (n < 6) for (const [z, w] of [[1.2, 13], [4.6, 9]]) g.add(M(flat(new THREE.PlaneGeometry(w, 1.5)).translate(-9 + w / 2, TH + .05, z), INK, .25));
        const s = seal(n < 6 ? 3.6 : 6.2, n === 6); s.position.set(n < 6 ? 6.2 : 0, n < 6 ? TH : TH + 3, 2.6); if (n === 6) s.rotation.x = .75; s.traverse((m) => { if (m.material) m.material.uniforms.clipY.value = -1e3; }); g.add(s);
      }
      g.position.set((rnd(i, 1) - .5) * 5, i * STEP, (rnd(i, 2) - .5) * 1); g.rotation.y = (rnd(i, 5) - .5) * .07; root.add(g);
      if (i) root.add(M(new THREE.BoxGeometry(W * 1.94, STEP - TH, D * 1.94).translate(g.position.x, i * STEP - (STEP - TH) / 2, g.position.z), CRACK, 0));
    }
  },
};

export async function make() {
  const cv = document.createElement('canvas'), r = new THREE.WebGLRenderer({ canvas: cv, alpha: true, antialias: false, preserveDrawingBuffer: true });
  r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return { kinds: KINDS, render(kind, f) {
    const [w, h] = SIZE[kind], scene = new THREE.Scene(); r.setSize(w * K, h * K, false);
    let cam;
    if (kind === 'share') { cam = new THREE.OrthographicCamera(0, 80, 12, -12, 1, 400); cam.position.set(0, 0, 200); }
    else if (kind === 'share_end') { cam = new THREE.OrthographicCamera(-12, 12, 12, -12, 1, 400); cam.position.set(0, 0, 200); }
    else { const [p, base] = kind === 'stack' ? [.66, 7.8] : [PITCH, 15]; cam = new THREE.OrthographicCamera(-w / 2, w / 2, h - base, -base, 1, 400);
      cam.position.set(0, 200 * Math.sin(p), 200 * Math.cos(p)); cam.lookAt(0, 0, 0); }
    build[kind](scene, f); r.render(scene, cam); const u = cv.toDataURL('image/png');
    scene.traverse((m) => { m.geometry?.dispose(); m.material?.dispose(); }); return u;
  } };
}
