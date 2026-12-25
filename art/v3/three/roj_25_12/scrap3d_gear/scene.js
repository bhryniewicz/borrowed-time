// Zębatka-złom: jedna gruba bryła. Render „płaski": R = materiał, G = próg cienia (toon 6 stopni) – kolory tokenów nadaje pack.py.
import * as THREE from 'three';

const PX = 80;                                   // pikseli renderu na komórkę ikony
const V = {                                      // rx/ry – przechył, bad – [ząb, ile zostało wysokości, ścięcie]
  1:   { w: 22, h: 20, n: 8, r: 6.6, R: 9.2, t: 3.7, rx: .27, ry: -.36, rot: 0, b: .4, hub: 'dome', bad: { 1: [.1, .3] }, hs: .58 },
  '1s': { w: 12, h: 12, n: 8, r: 3.6, R: 5.0, t: 1.0, rx: .1, ry: -.14, rot: 0, b: .3, hub: 'dome', bad: { 1: [0, .1] }, hs: .6, lit: .17 },
  2:   { w: 22, h: 20, n: 7, r: 6.8, R: 9.4, t: 4.2, rx: .68, ry: 0, rot: .22, b: .4, hub: 'ring', bad: { 6: [.05, -.35] }, hs: .6 },
  '2s': { w: 12, h: 12, n: 8, r: 3.5, R: 5.2, t: 1.7, rx: .42, ry: 0, rot: 0, b: .25, hub: 'ring', bad: { 7: [0, .1] }, hs: .6, lit: .1 },
};

let lit = 0;
const mat = (id) => new THREE.ShaderMaterial({
  uniforms: { id: { value: id / 16 }, lit: { value: lit }, L: { value: new THREE.Vector3(-.62, .66, .43).normalize() } },
  vertexShader: 'varying vec3 n; varying vec2 q; void main(){ n=normalize(normalMatrix*normal); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); q=gl_Position.xy; }',
  fragmentShader: `uniform float id, lit; uniform vec3 L; varying vec3 n; varying vec2 q;
    void main(){ float d=dot(normalize(n),L)+(q.y-q.x)*.07+lit;    float s=d<0.?0.:d<.35?1.:d<.66?2.:d<.79?3.:d<.92?4.:5.; gl_FragColor=vec4(id,s/8.,0.,1.); }`,
});

function gearShape(p) {
  const s = new THREE.Shape(), st = Math.PI * 2 / p.n, pt = (r, a, f) => s[f || 'lineTo'](r * Math.cos(a), r * Math.sin(a));
  for (let i = 0; i < p.n; i++) {
    const a = p.rot + i * st, b = p.bad[i];
    pt(p.r, a - st * .31, i ? 'lineTo' : 'moveTo');
    if (b) {                                     // ukruszony ząb: niski, ze skośnym przełomem
      const lo = p.r + (p.R - p.r) * b[0], hi = p.r + (p.R - p.r) * (b[0] + Math.abs(b[1]));
      pt(b[1] > 0 ? hi : lo, a - st * .24); pt(p.r + (p.R - p.r) * .2, a + st * .02); pt(b[1] > 0 ? lo : hi, a + st * .24);
    } else { pt(p.R, a - st * .24); pt(p.R, a + st * .24); }
    pt(p.r, a + st * .31);
    for (let k = 1; k < 4; k++) pt(p.r, a + st * (.31 + .38 * k / 4));
  }
  s.closePath();
  return s;
}

function build(p) {
  const g = new THREE.Group(), add = (geo, id, z = 0, turn = true) => {
    const m = new THREE.Mesh(geo, mat(id)); if (turn) m.rotation.x = Math.PI / 2; m.position.z = z; g.add(m); return m; };
  const body = new THREE.ExtrudeGeometry(gearShape(p), { depth: p.t - 2 * p.b, bevelThickness: p.b, bevelSize: p.b, bevelOffset: -p.b, bevelSegments: 1 });
  body.translate(0, 0, p.b - p.t / 2);
  add(body, 1, 0, false);
  const f = p.t / 2, h = p.r * (p.hs || .56);
  if (p.hub === 'dome') {                        // czerwona emaliowana piasta – wypukła, w czarnym rowku
    if (p.w > 12) add(new THREE.CylinderGeometry(h + .75, h + .75, .1, 64), 3, f);
    const d = new THREE.SphereGeometry(h, 64, 32, 0, Math.PI * 2, 0, Math.PI / 2); d.scale(1, .62, 1);
    add(d, 2, f);
  } else {                                       // czerwony kołnierz jak rura: wysoki walec z otworem na oś
    if (p.w > 12) add(new THREE.CylinderGeometry(h + .75, h + .75, .1, 64), 3, f);
    const hh = p.w > 12 ? 2.4 : 1.2, q = h * .56, c = p.w > 12 ? .5 : .1;
    const prof = [[h, 0], [h, hh - c], [h - c, hh], [q, hh], [q, 0]].map(([x, y]) => new THREE.Vector2(x, y));
    add(new THREE.LatheGeometry(prof, 64).toNonIndexed(), 2, f);
    g.children.at(-1).geometry.computeVertexNormals();
    add(new THREE.CylinderGeometry(q, q, .1, 48), 3, f + hh * .6);
  }
  g.rotation.set(-p.rx, p.ry, 0);                // lico zwrócone w górę-lewo, do światła
  return g;
}

const p = V[new URLSearchParams(location.search).get('kind')];
const scene = new THREE.Scene(); lit = p.lit || 0; scene.add(build(p)); scene.updateMatrixWorld(true);
const box = new THREE.Box3().setFromObject(scene, true), c = box.getCenter(new THREE.Vector3());
const sz = box.getSize(new THREE.Vector3());
const k = Math.max(sz.x / (p.w - 2), sz.y / (p.h - 2));    // bryła wypełnia kadr, 1 komórka na kontur
const cam = new THREE.OrthographicCamera(c.x - p.w * k / 2, c.x + p.w * k / 2, c.y + p.h * k / 2, c.y - p.h * k / 2, -100, 100);
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setSize(p.w * PX, p.h * PX); r.setClearColor(0, 0);
window.api = { frames: 1, render: () => { r.render(scene, cam); return { raw: r.domElement.toDataURL() }; } };
window.ready = true;
