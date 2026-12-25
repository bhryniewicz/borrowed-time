// Pieczęć-tarcza: 1 jednostka = 1 komórka (klatka 80×80 komórek, render 16 px na komórkę).
// Wynik to dane, nie obraz: R = światło, G = część (id/16), B = rozżarzenie. Barwy nadaje pack.py.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const CELLS = 80, K = 16, TAU = Math.PI * 2;
export const LOOP = 8, BREAK = 6;
const RING = 1, TOOTH = 2, ARC = 3, SHIELD = 4, MARK = 5, FILM = 6;

const ext = (shape, z, depth = 1.6, bevel = 0.55) => new THREE.ExtrudeGeometry(shape,
  { depth, bevelEnabled: true, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 2, curveSegments: 10 }).translate(0, 0, z);
const tag = (g, id) => {
  g = g.index ? g.toNonIndexed() : g; g.deleteAttribute('uv');
  g.setAttribute('part', new THREE.BufferAttribute(new Float32Array(g.attributes.position.count).fill(id), 1));
  return g;
};
const arc = (r0, r1, a0, a1) => {
  const s = new THREE.Shape(); s.absarc(0, 0, r1, a0, a1, false); s.absarc(0, 0, r0, a1, a0, true); s.closePath(); return s;
};
const ring = (r0, r1) => {
  const s = new THREE.Shape(); s.absarc(0, 0, r1, 0, TAU, false);
  const h = new THREE.Path(); h.absarc(0, 0, r0, 0, TAU, true); s.holes.push(h); return s;
};
const poly = (p) => new THREE.Shape(p.map(([x, y]) => new THREE.Vector2(x, y)));
const bar = (x0, y0, x1, y1) => poly([[x0, y0], [x1, y0], [x1, y1], [x0, y1]]);

function parts(rot) { // rot 0..1 = jeden sektor (45°); 8 jednakowych sektorów = pętla bez szwu
  const g = [], a = rot * TAU / 8;
  g.push(tag(ext(ring(32.2, 33.6), 0, 2), RING));
  for (let i = 0; i < 8; i++) {
    const t = i * TAU / 8 - a;
    // ząb klucza: trzonek z haczykiem i kropka obok (własny znak)
    for (const s of [bar(-3, 24.6, -1.7, 30), bar(-1.7, 28.7, 2.6, 30), bar(.8, 24.6, 2.6, 26.4)])
      g.push(tag(ext(s, .4, 1.2, .35).rotateZ(t), TOOTH));
    g.push(tag(ext(poly([[-1.6, 35.2], [0, 37.6], [1.6, 35.2]]), 0, 1.2, .4).rotateZ(t + TAU / 16), TOOTH));
    g.push(tag(ext(arc(20.6, 21.7, 0, TAU / 8 * .7), .8, 1.2, .35).rotateZ(i * TAU / 8 + a), ARC));
  }
  // tarcza heraldyczna w środku (sam obrys)
  const heater = (k) => {
    const s = new THREE.Shape(); s.moveTo(-12 * k, 13 * k); s.lineTo(0, 15 * k); s.lineTo(12 * k, 13 * k); s.lineTo(12 * k, 1 * k);
    s.quadraticCurveTo(11 * k, -10 * k, 0, -16 * k); s.quadraticCurveTo(-11 * k, -10 * k, -12 * k, 1 * k); s.closePath(); return s;
  };
  const sh = heater(1); sh.holes.push(new THREE.Path(heater(.87).getPoints(12).reverse()));
  g.push(tag(ext(sh, 2.5, 1.6, .5), SHIELD));
  // znak własny: oko-romb, u góry jeden hak w prawo, u dołu trzonek klucza z dwoma zębami w lewo
  const eye = poly([[0, 6.4], [4.6, 1.8], [0, -2.8], [-4.6, 1.8]]);
  eye.holes.push(new THREE.Path([[0, 3.6], [-1.8, 1.8], [0, 0], [1.8, 1.8]].map(([x, y]) => new THREE.Vector2(x, y))));
  for (const s of [eye, bar(-.7, 6, .7, 10.4), bar(.7, 9.2, 5.6, 10.4), bar(4.4, 7, 5.6, 9.2), bar(-.7, -10.6, .7, -2.6),
    bar(-4.6, -6.2, -.7, -5), bar(-3.4, -9.6, -.7, -8.4)]) g.push(tag(ext(s, 4, 1.6, .4), MARK));
  return mergeGeometries(g);
}
function film() { // wypukła szyba
  const R = 60, g = new THREE.SphereGeometry(R, 96, 48, 0, TAU, 0, Math.asin(31.8 / R)).rotateX(Math.PI / 2);
  return tag(g.translate(0, 0, -R * Math.cos(Math.asin(31.8 / R))), FILM);
}

const SEEDS = [[3, 6], [-9, 13], [13, 12], [-15, -3], [16, -6], [0, -13], [-24, 14], [-8, 28], [12, 27], [27, 13], [29, -9],
  [16, -25], [-5, -29], [-21, -20], [-30, -2]];
const vert = `attribute float part; uniform mat4 pre; varying vec3 vN; varying vec2 vP; varying float vId;
void main(){ vId=part; vec4 p=pre*vec4(position,1.); vP=position.xy; vN=normalize(normalMatrix*mat3(pre)*normal);
gl_Position=projectionMatrix*modelViewMatrix*p; }`;
const frag = `uniform vec2 seeds[15]; uniform int shard; uniform float crack; varying vec3 vN; varying vec2 vP; varying float vId;
void main(){ float hot=0.;
 if(shard>=0){ vec2 q=vP+vec2(sin(vP.y*.7),cos(vP.x*.6))*.5; float a=1e9,b=1e9; int id=0;
  for(int i=0;i<15;i++){ float d=distance(q,seeds[i]); if(d<a){b=a;a=d;id=i;} else if(d<b) b=d; }
  if(id!=shard) discard; hot=1.-smoothstep(crack*.5,crack,b-a); }
 vec3 n=normalize(vN); if(!gl_FrontFacing) n=-n;
 float l=clamp(dot(n,normalize(vec3(-.55,.7,.5))),0.,1.);
 if(vId>5.5){ vec3 h=normalize(vec3(-.30,.34,1.)); l=smoothstep(.975,1.,dot(n,h)); }
 gl_FragColor=vec4(l,vId/16.,hot,1.); }`;

export async function make() {
  const cv = document.createElement('canvas'), r = new THREE.WebGLRenderer({ canvas: cv, alpha: true, antialias: false, preserveDrawingBuffer: true });
  r.setSize(CELLS * K, CELLS * K, false); r.setClearColor(0, 0);
  const cam = new THREE.OrthographicCamera(-40, 40, 40, -40, 1, 400); cam.position.z = 200;
  const scene = new THREE.Scene(), root = new THREE.Group(); root.rotation.set(-.24, .2, 0); root.scale.setScalar(.93); scene.add(root);
  const filmGeo = film(), solid0 = parts(0);
  const add = (geo, shard, pre, crack) => root.add(new THREE.Mesh(geo, new THREE.ShaderMaterial({ vertexShader: vert, fragmentShader: frag,
    side: THREE.DoubleSide, uniforms: { pre: { value: pre }, shard: { value: shard }, crack: { value: crack },
      seeds: { value: SEEDS.map(([x, y]) => new THREE.Vector2(x, y)) } } })));
  const shoot = () => { r.render(scene, cam); const u = cv.toDataURL('image/png'); root.children.forEach((m) => m.material.dispose()); root.clear(); return u; };
  const I = new THREE.Matrix4();
  const shardM = (i, f) => { // f = klatka pęknięcia 0..5; 0 = tylko rysy
    const [x, y] = SEEDS[i], d = Math.hypot(x, y) || 1, e = [0, .22, .5, .74, .9, 1][f], rnd = (k) => { const v = Math.sin(i * 12.9 + k * 78.2) * 43758.5; return v - Math.floor(v); };
    const go = e * (5 + 5 * rnd(1)) * (1.15 - d / 40), s = 1 - .38 * e;
    return new THREE.Matrix4().makeTranslation(x + x / d * go, y + y / d * go * .8 - e * e * (4 + 4 * rnd(2)) * (y < -20 ? .4 : 1.6), e * 8)
      .multiply(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler((rnd(3) - .5) * 3 * e, (rnd(4) - .5) * 3 * e, (rnd(5) - .5) * 1.8 * e)))
      .multiply(new THREE.Matrix4().makeScale(s, s, s)).multiply(new THREE.Matrix4().makeTranslation(-x, -y, 0));
  };
  return { loop: LOOP, brk: BREAK, render(kind, f) {
    const res = {};
    if (kind === 'loop') {
      const g = parts(f / LOOP); add(g, -1, I, 0); res.solid = shoot(); g.dispose(); add(filmGeo, -1, I, 0); res.film = shoot();
    } else for (const [n, g] of [['solid', solid0], ['film', filmGeo]]) {
      SEEDS.forEach((_, i) => add(g, i, shardM(i, f), n === 'film' ? 1.6 : 1.2)); res[n] = shoot();
    }
    return res;
  } };
}
