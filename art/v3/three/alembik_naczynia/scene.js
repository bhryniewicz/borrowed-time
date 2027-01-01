// Małe naczynia Alembiku: żelazna kapsuła w obręczach, za szkłem zielona mgła i czarna sylwetka demona (wzorzec autora:
// art/v3/autor/alembik/). Rzut równoległy, 1 jednostka = 1 px ikony 192×184 (y w dół), render ×S.
// shot(row, frame): 0 pusta, 1–BREW warzenie (poziom mgły), dalej gotowa po 0, 1, 2, 3+ udanych destylacjach.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { demon, W, H } from './demon.js';

THREE.ColorManagement.enabled = false;
export const BREW = 6, FRAMES = 6, LEVELS = 4, ROWS = 1 + BREW + LEVELS, S = 6;
const P = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const M = (v, rx = 0, ry = 0, rz = 0) => new THREE.Matrix4().compose(v, new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)), new THREE.Vector3(1, 1, 1));
const TAU = Math.PI * 2;

// --- szkło: x0…x1, łuk od SP w górę do TOP, dół BOT ---
const CX = 96, HW = 47, TOP = 33, SP = 72, BOT = 147;
const NOISE = `float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,r=0.;for(int i=0;i<4;i++){r+=a*vn(p);p=p*2.03+17.1;a*=.5;}return r;}`;
const VS = 'varying vec2 q; void main(){ q=vec2(position.x+96.,92.-position.y); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }';
const GU = { uBody: { value: null }, uEyes: { value: null }, uFill: { value: 0 }, uPow: { value: 0 }, uHot: { value: 0 }, uDark: { value: 1 }, uPh: { value: 0 }, uCrack: { value: 0 }, uEmit: { value: 0 }, uHole: { value: 0 } };
const glassMat = new THREE.ShaderMaterial({ uniforms: GU, vertexShader: VS, transparent: true, fragmentShader: `varying vec2 q; uniform sampler2D uBody,uEyes; uniform float uFill,uPow,uHot,uDark,uPh,uCrack,uEmit,uHole; ${NOISE}
 float seg(vec2 p,vec2 a,vec2 b,float w0,float w1){ vec2 d=b-a; float t=clamp(dot(p-a,d)/dot(d,d),0.,1.); return length(p-a-d*t)-mix(w0,w1,t); }
 float cracks(vec2 p,vec2 c,float n){ float d=99.; for(float i=0.;i<9.;i++){ if(i>=n) break; float a=i*2.399+.5, l=17.+15.*h21(vec2(i,3.)); vec2 e=c+vec2(cos(a),sin(a))*l, m=mix(c,e,.5)+vec2(-sin(a),cos(a))*(h21(vec2(i,9.))-.5)*9.;
   d=min(d,min(seg(p,c,m,.62,.45),seg(p,m,e,.45,.05))); vec2 f=m+vec2(cos(a+.9),sin(a+.9))*l*.42; d=min(d,seg(p,m,f,.35,.05)); } return d; }
 void main(){ vec2 p=(q-vec2(${CX}.,0.))/vec2(${HW}.,1.); float ey=q.y<${SP}.?(${SP}.-q.y)/(${SP}.-${TOP}.):0.;
  float r=max(length(vec2(p.x,ey)), smoothstep(${BOT}.-26.,${BOT}.+4.,q.y)*.9);                                // 0 środek … 1 brzeg szkła
  vec2 c=vec2(cos(uPh),sin(uPh)); vec2 w=q/30.;
  float n=fbm(w*vec2(1.1,.8)+c*.16+fbm(w*1.4+c.yx*.2)*1.3), v=fbm(w*vec2(2.1,.9)+7.-c*.22);
  float lvl=mix(${BOT}.+4.,${TOP}.-14.,uFill)+ (n-.5)*16., mist=uFill<=0.?0.:smoothstep(lvl-7.,lvl+9.,q.y);
  vec3 cold=vec3(.065,.088,.085), deep=vec3(.10,.23,.15), mid=vec3(.25,.56,.29), lit=vec3(.48,.90,.43), hot=vec3(.83,1.,.68);
  float core=exp(-pow(length((q-vec2(96.,104.))/vec2(44.,54.)),2.)*.95);
  float l=uPow*(.34+.5*core+.62*(n-.42)+.25*(v-.5)+.26*smoothstep(95.,148.,q.y)), edge=smoothstep(.80,.93,r)*(1.-smoothstep(.95,1.02,r));
  l+=uPow*edge*.5*(.6+.6*v);
  vec3 g=mix(deep,mid,smoothstep(.0,.42,l)); g=mix(g,lit,smoothstep(.36,.86,l)); g=mix(g,hot,smoothstep(.85,1.45,l)*(.35+.65*uHot));
  g=mix(deep*.7,g,clamp(uPow*2.2,0.,1.));
  vec3 col=mix(cold*(1.05-.5*r)+.03*n,g,mist);
  float b=texture2D(uBody,vec2(q.x/192.,1.-q.y/184.)).r, soft=0.; for(int i=0;i<8;i++){ float a=float(i)*.785; soft+=texture2D(uBody,vec2((q.x+cos(a)*3.2)/192.,1.-(q.y+sin(a)*3.2)/184.)).r/8.; }
  vec3 ink=vec3(.035,.062,.055)+g*.10*smoothstep(70.,140.,q.y);
  float veil=uDark*(1.-.68*smoothstep(100.,146.,q.y)*(.75+.5*n))*mix(1.,.90+.1*n,1.)*mist; col=mix(col,ink,b*veil); col+=g*.18*(1.-b)*(1.-soft)*mist*soft*4.*uPow;
  float e=texture2D(uEyes,vec2(q.x/192.,1.-q.y/184.)).r, eh=0.; for(int i=0;i<12;i++){ float a=float(i)*.5236; eh+=texture2D(uEyes,vec2((q.x+cos(a)*2.4)/192.,1.-(q.y+sin(a)*2.4)/184.)).r/12.; }
  col=mix(col,lit,eh*.55); col=mix(col,vec3(.95,1.,.84),e);
  float gl=smoothstep(2.4,.6,abs(r-.84))*0.; float hl=smoothstep(1.,.2,abs(p.x+.70+.10*ey)/.055)*smoothstep(50.,62.,q.y)*smoothstep(112.,98.,q.y)*(.5+.5*vn(q/5.));   // blik szkła z lewej
  hl+=smoothstep(1.,.2,abs(p.x+.56+.12*ey)/.03)*smoothstep(58.,64.,q.y)*smoothstep(92.,80.,q.y)*.7; if(uEmit<.5) col+=vec3(.30,.38,.38)*hl*(uFill>0.?.75:.55);
  if(uCrack>0.){ float k=cracks(q,vec2(68.,110.),uCrack>1.5?9.:7.)-.3; if(uCrack>1.5) k=min(k,cracks(q,vec2(127.,76.),8.)+b*1.6); col=mix(col,vec3(.03,.06,.05),(1.-smoothstep(.7,1.7,k))*.75); col=mix(col,vec3(.90,1.,.80),1.-smoothstep(-.1,.7,k)); }
  gl_FragColor=vec4(clamp(col,0.,1.),1.); }` });

// --- żelazo ---
const IU = { uEmit: GU.uEmit };
const ironMat = new THREE.ShaderMaterial({ uniforms: IU, side: THREE.DoubleSide, vertexShader: 'attribute float tone; varying vec3 n; varying vec2 q; varying float t; void main(){ n=normalize(normalMatrix*normal); t=tone; q=vec2(position.x+96.,92.-position.y); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `varying vec3 n; varying vec2 q; varying float t; uniform float uEmit; ${NOISE} void main(){ if(uEmit>.5){ gl_FragColor=vec4(0.,0.,0.,1.); return; }
  vec3 m=normalize(n); if(m.z<0.) m=-m; float k=max(0.,dot(m,normalize(vec3(-.55,.66,.52))))*1.05+.18*max(0.,m.y)+(fbm(q/9.)-.45)*.2;
  vec3 a=vec3(.045,.045,.056),b=vec3(.105,.107,.132),c=vec3(.20,.20,.24),d=vec3(.43,.42,.47);                                        // cztery tony matowego żelaza
  vec3 o=mix(a,b,smoothstep(.18,.34,k)); o=mix(o,c,smoothstep(.56,.72,k)); o=mix(o,d,smoothstep(.94,1.06,k)); gl_FragColor=vec4(o*t,1.); }` });
const tone = (g, t) => { const q = g.index ? g.toNonIndexed() : g; q.setAttribute('tone', new THREE.BufferAttribute(new Float32Array(q.attributes.position.count).fill(t), 1)); q.deleteAttribute('uv'); return q; };
class Iron {
  constructor() { this.g = []; }
  add(g, m, t = 1) { const q = tone(g.clone(), t); if (m) q.applyMatrix4(m); this.g.push(q); return this; }
  box(x0, y0, x1, y1, z, d, t = 1, r = 2) { return this.add(new RoundedBoxGeometry(x1 - x0, y1 - y0, d, 3, Math.min(r, (x1 - x0) / 2.1, (y1 - y0) / 2.1)), M(P((x0 + x1) / 2, (y0 + y1) / 2, z)), t); }
  tube(pts, r, z = 0, t = 1, closed = false) { return this.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(([x, y, k = 0]) => P(x, y, z + k)), closed, 'catmullrom', 0.35), 90, r, 16, closed), null, t); }
  ball(x, y, z, r, t = 1) { return this.add(new THREE.SphereGeometry(r, 24, 16), M(P(x, y, z)), t); }
  turn(cx, pts, z = 0, t = 1) { return this.add(new THREE.LatheGeometry(pts.map(([y, r]) => new THREE.Vector2(r, H / 2 - y)), 56), M(new THREE.Vector3(cx - W / 2, 0, z)), t); } // [y, promień] z góry na dół
  mesh() { return new THREE.Mesh(mergeGeometries(this.g), ironMat); }
}
const arch = (hw, top, bot, C) => { const s = new C(), y = H / 2 - SP; s.moveTo(-hw, H / 2 - bot); s.lineTo(-hw, y); s.absellipse(0, y, hw, SP - top, Math.PI, 0, true); s.lineTo(hw, H / 2 - bot); s.closePath(); return s; };
const band = (a, b, d, bev = 2) => { const s = arch(a[0], a[1], a[2], THREE.Shape); s.holes.push(arch(b[0], b[1], b[2], THREE.Path)); return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: bev, bevelThickness: bev, bevelSegments: 4, curveSegments: 48 }); };
/** obręcz opasująca kapsułę: lekko wygięta w dół, z zamkiem */
function hoop(I, y, h, lock = 0, t = 1) { const n = 24, o = HW + 12, g = new THREE.BoxGeometry(o * 2, h, 7, n, 1, 1), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const u = p.getX(i) / o; p.setY(i, p.getY(i) - 4.5 * (1 - u * u)); p.setZ(i, p.getZ(i) + 9 * (1 - u * u)); } g.computeVertexNormals(); I.add(g, M(P(CX, y, 27)), t);
  for (const s of [-1, 1]) { I.box(CX + s * o - 6, y - h / 2 - 3, CX + s * o + 6, y + h / 2 + 3, 30, 12, t); I.ball(CX + s * o, y, 37, 3, 1.5); } if (lock) { I.box(CX + lock - 8, y - 5, CX + lock + 8, y + 15, 44, 8, 1.25); I.ball(CX + lock, y + 4, 49, 3, 0.35); } }
function chain(I, pts, size, z) { const c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => P(x, y, z)), false, 'catmullrom', 0.5), n = Math.round(c.getLength() / (size * 1.5));
  for (let i = 0; i <= n; i++) { const p = c.getPointAt(i / n), t = c.getTangentAt(i / n), g = new THREE.TorusGeometry(size * 0.72, size * 0.25, 10, 24); g.scale(0.72, 1.25, 1); if (i % 2) g.rotateY(1.15);
    I.add(g, new THREE.Matrix4().compose(p, new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), t), new THREE.Vector3(1, 1, 1)), i % 2 ? 1.15 : 1.5); } }

function vessel() {
  const I = new Iron();
  // cokół: dwa stopnie i łapy
  I.box(34, 172, 158, 183, 0, 60, 0.95, 3); I.box(44, 160, 148, 173, 4, 54, 1.05, 3); I.box(26, 177, 52, 184, 10, 50, 0.9, 2); I.box(140, 177, 166, 184, 10, 50, 0.9, 2);
  I.turn(CX, [[146, 0], [146, 50], [151, 54], [158, 54], [162, 47], [162, 0]], -24, 1.0);                     // misa pod szkłem
  for (const x of [58, 96, 134]) I.ball(x, 155, 29, 3.3, 1.5);
  // rama szkła: gruby łuk z jaśniejszym rantem
  I.add(band([HW + 11, TOP - 12, BOT + 3], [HW, TOP, BOT], 16, 2.5), new THREE.Matrix4().makeTranslation(0, 0, 4), 1);
  I.add(band([HW + 3.5, TOP - 3.5, BOT + 1], [HW - 0.5, TOP + 0.5, BOT - 1], 5, 1.5), new THREE.Matrix4().makeTranslation(0, 0, 20), 1.35);
  for (const a of [0.62, 1.1, Math.PI - 1.1, Math.PI - 0.62]) I.ball(CX + Math.cos(a) * (HW + 7.5), SP - Math.sin(a) * (SP - TOP + 7.5), 24, 2.7, 1.5);
  // głowica z kołnierzem i zaworem
  I.turn(CX, [[14, 0], [14, 15], [17, 17], [20, 17], [22, 13], [24, 20], [29, 24], [29, 0]], 0, 1.05);
  I.turn(CX, [[3, 0], [3, 6], [5, 8], [14, 8], [14, 0]], 0, 1.1); 
  // gruba rura: z głowicy w lewo i w dół do cokołu; kołnierze
  I.tube([[84, 9], [60, 8], [38, 13], [27, 28], [25, 60], [25, 110], [27, 148], [36, 164]], 6.2, -6, 1);
  for (const [y, h] of [[52, 8], [104, 8], [146, 9]]) I.turn(25.5, [[y, 0], [y, 9.5], [y + h, 9.5], [y + h, 0]], -6, 1.25);
  // cienka rurka i manometr z prawej
  I.tube([[104, 9], [132, 7], [154, 15], [163, 34], [164, 66]], 3.6, -8, 0.95); I.tube([[164, 90], [165, 130], [160, 160], [150, 168]], 3.6, -8, 0.95);
  const g = new THREE.CylinderGeometry(13, 13, 9, 40); g.rotateX(Math.PI / 2); I.add(g, M(P(164, 78, 4)), 1.15); const h = new THREE.TorusGeometry(11.5, 2, 12, 40); I.add(h, M(P(164, 78, 10)), 1.5);
  I.turn(164.5, [[112, 0], [112, 7], [120, 7], [120, 0]], -8, 1.25);
  return I;
}
const base = vessel().mesh();
const dial = new THREE.Mesh(new THREE.CircleGeometry(9.5, 40), new THREE.ShaderMaterial({ uniforms: { ...GU, uNeedle: { value: 0 } }, vertexShader: VS, fragmentShader: `varying vec2 q; uniform float uNeedle,uPow,uEmit; void main(){ vec2 d=q-vec2(164.,78.); float a=uNeedle; vec2 n=vec2(sin(a),-cos(a)); float t=clamp(dot(d,n),-2.,7.); float k=1.-smoothstep(1.,1.8,length(d-n*t));
  vec3 c=mix(vec3(.07,.10,.10),vec3(.33,.70,.36),min(1.,uPow*.75)); c=mix(c,vec3(.03,.04,.04),k*step(.01,uPow)); if(uPow<.01) c=mix(c,vec3(.3,.3,.34),k); gl_FragColor=vec4(c*(uEmit>.5?.6:1.),1.); }` }));
dial.position.copy(P(164, 78, 9));
const glass = new THREE.Mesh(new THREE.ShapeGeometry(arch(HW + 2, TOP - 2, BOT + 2, THREE.Shape), 60), glassMat); glass.position.z = -2;
// dodatki stopni: [obręcze i łańcuchy]
const extra = [null, null, null, null].map((_, k) => { const I = new Iron();
  if (k === 0) { hoop(I, 134, 7); return I.mesh(); }
  if (k === 1) { hoop(I, 134, 7); hoop(I, 146, 7, 0, 1.1); I.ball(CX, 155, 40, 0.1); return I.mesh(); }
  if (k === 2) { hoop(I, 134, 9, 0); chain(I, [[38, 112], [60, 124], [96, 131], [132, 124], [154, 112]], 6, 52); return I.mesh(); }
  hoop(I, 137, 9, 0); chain(I, [[38, 150], [70, 139], [104, 124], [136, 106], [155, 92]], 6.4, 54); chain(I, [[38, 104], [66, 122], [98, 138], [128, 148], [154, 154]], 6.4, 60); I.box(84, 124, 106, 145, 70, 10, 1.45, 3); I.tube([[88, 125], [88, 116], [95, 111], [102, 116], [102, 125]], 2.6, 70, 1.5); I.ball(95, 133, 76, 3, 0.25); return I.mesh(); });
// dłoń przebijająca szkło (stopień 3): nad ramą
const outMat = new THREE.ShaderMaterial({ uniforms: { uT: { value: null }, uEmit: GU.uEmit, uPow: GU.uPow }, vertexShader: VS, transparent: true, depthTest: false, fragmentShader: `varying vec2 q; uniform sampler2D uT; uniform float uEmit; float s(vec2 o){ return texture2D(uT,vec2((q.x+o.x)/192.,1.-(q.y+o.y)/184.)).r; } void main(){ float b=s(vec2(0.)), d=0.; for(int i=0;i<12;i++){ float a=float(i)*.5236; d=max(d,s(vec2(cos(a),sin(a))*1.9)); } float rim=b*(1.-s(vec2(1.1,.7)))*.55;
  vec3 c=mix(vec3(.03,.05,.045),vec3(.42,.86,.40),clamp(rim,0.,1.)*.9); c=mix(vec3(.55,.95,.48),c,b); gl_FragColor=vec4(uEmit>.5?vec3(0.):c,max(b,d*.8)); }` });
const outPlane = new THREE.Mesh(new THREE.PlaneGeometry(W, H), outMat); outPlane.position.z = 90; outPlane.renderOrder = 10;
// iskry i odpryski (stopnie 2–3)
const spark = new THREE.Group(); const sm = new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: 'void main(){ gl_FragColor=vec4(.80,1.,.62,1.); }' });

const scene = new THREE.Scene(); scene.add(base, dial, glass, ...extra, outPlane, spark);
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400); cam.position.z = 200;
const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setSize(W * S, H * S); r.setClearColor(0, 0);

const READY = [
  { pow: 0.80, hot: 0.05, needle: -0.2, crack: 0, d: { x: 95, y: 84, s: 15, rage: 0.1, eye: 1 }, hands: [] },
  { pow: 0.98, hot: 0.35, needle: 0.7, crack: 0, d: { x: 86, y: 85, s: 18.5, rage: 0.42, eye: 1, tilt: 0.1 }, hands: [[124, 77, 12.5, 0.2]] },
  { pow: 1.16, hot: 0.7, needle: 1.4, crack: 1, d: { x: 94, y: 88, s: 21.5, rage: 0.8, eye: 1, tilt: 0.05 }, hands: [[128, 72, 13, 0.2], [62, 76, 12, -0.25]] },
  { pow: 1.34, hot: 1, needle: 2.1, crack: 2, d: { x: 90, y: 86, s: 25, rage: 1, eye: 1, tilt: -0.07 }, hands: [[146, 62, 19, 0.3, 1], [59, 116, 13, -0.4]] },
];
export function shot(row, f) {
  const t = (f / FRAMES) * TAU, lv = row - 1 - BREW, brew = row > 0 && lv < 0, k = brew ? row / BREW : 0;
  let q;
  if (row === 0) q = { pow: 0, hot: 0, needle: -2.1, crack: 0, fill: 0, dark: 0, d: { x: 94, y: 100, s: 1, rage: 0, eye: 0 } };
  else if (brew) q = { pow: 0.30 + 0.28 * k, hot: 0, needle: -2 + 1.5 * k, crack: 0, fill: 0.12 + 0.78 * k, dark: 0.35 + 0.45 * k, d: { x: 94, y: 152 - 58 * k, s: 7 + 6.5 * k, rage: 0, eye: k > 0.95 ? 0.45 : 0 } };
  else q = { fill: 1, dark: 1, ...READY[lv] };
  const a = 1 + Math.max(0, lv) * 0.45, d = { ...q.d, x: q.d.x + Math.sin(t) * 0.7 * a, y: q.d.y + Math.cos(t) * 0.8 * a, tilt: (q.d.tilt || 0) + Math.sin(t + 0.8) * 0.02 * a };
  d.hands = (q.hands || []).map(([x, y, rr, rot, o], i) => [x + Math.sin(t + i * 2) * 0.5 * a, y + Math.cos(t * 1 + i) * 0.5 * a, rr, rot + Math.sin(t + i) * 0.03, o]);
  const [tb, te, to] = demon(d); GU.uBody.value = tb; GU.uEyes.value = te; outMat.uniforms.uT.value = to; outPlane.visible = lv === 3;
  GU.uFill.value = q.fill; GU.uPow.value = q.pow * (1 + 0.03 * Math.sin(t)); GU.uHot.value = q.hot; GU.uDark.value = q.dark; GU.uPh.value = t; GU.uCrack.value = q.crack; dial.material.uniforms.uNeedle.value = q.needle + (lv > 1 ? Math.sin(t * 2) * 0.12 : 0);
  extra.forEach((m, i) => (m.visible = i === Math.max(0, lv))); spark.clear();
  for (let i = 0; i < [0, 0, 7, 14][Math.max(0, lv)]; i++) { const u = (i * 0.381 + f / FRAMES) % 1, an = i * 2.4, ox = lv === 3 && i % 2 ? 140 : 124, oy = lv === 3 && i % 2 ? 62 : 66, x = ox + Math.cos(an) * (6 + 26 * u) + 4 * u, y = oy - 20 * u + Math.sin(an) * 15 * u + 14 * u * u; const m = new THREE.Mesh(new THREE.CircleGeometry((1.7 - 1.3 * u) * (i % 3 ? 1 : 1.35), 12), sm); m.position.copy(P(x, y, 95)); m.renderOrder = 12; spark.add(m); }
  const res = {}; for (const e of [0, 1]) { GU.uEmit.value = e; r.render(scene, cam); res[e ? 'emit' : 'raw'] = r.domElement.toDataURL('image/png'); }
  [tb, te, to].forEach((x) => x.dispose()); return res;
}
