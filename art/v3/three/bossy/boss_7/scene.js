// Boss 7 – podmalówka three.js: ilustracja autora rzutowana na relief 3D (ciało, kapelusz, ręka z dźwignią), prawdziwe
// bębny automatu, żetony i buty z brył. Zwraca klatkę PNG (kolor + sylwetka); malowanie robi paint.py.
import * as T from 'three';
import { pose } from '/poses.js';
T.ColorManagement.enabled = false;
const Q = new URLSearchParams(location.search), W = 1480, H = 960, CX = 930, GY = 885; // kadr: środek stóp i posadzka
const gl = new T.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true }); gl.setSize(W, H); gl.outputColorSpace = T.LinearSRGBColorSpace;
gl.setClearColor(0, 0); document.body.append(gl.domElement);
const cam = new T.OrthographicCamera(-W / 2, W / 2, GY + 5, GY + 5 - H, -2000, 2000), sc = new T.Scene();
const geo = await (await fetch('/raw/geo.json')).json(), IW = geo.w, IH = geo.h;
const tex = async (n) => { const t = await new T.TextureLoader().loadAsync(`/raw/${n}.png`); t.flipY = false; t.wrapT = T.RepeatWrapping; t.premultiplyAlpha = false; return t; };
const f32 = async (n) => new Float32Array(await (await fetch(`/raw/${n}.f32`)).arrayBuffer());
const NOISE = `float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float blot(vec2 p){p+=6.*vec2(vn(p*.05),vn(p*.05+9.));return .55*vn(p/19.)+.3*vn(p/9.)+.15*vn(p/4.);}`;
const VS = `varying vec2 u; varying vec3 n; varying vec3 w; void main(){u=uv; n=normalMatrix*normal; w=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`;
// światło jak na ilustracji: chłodny zgaszony fiolet z góry-lewej, czerwień od bębnów i z prawej, zieleń od oczu i dołu z lewej; wszystko w plamach
const LIT = `uniform float glow,eyes,dis,dark; uniform vec3 chest,face; varying vec2 u; varying vec3 n; varying vec3 w;
vec3 lit(vec3 c, vec2 p){ p.y*=mix(1.,.38,smoothstep(480.,640.,p.y)); vec3 N=normalize(n); float b=blot(p)-.5; N=normalize(N+vec3(b*.32,(blot(p+77.)-.5)*.32,0.));
 float k=dot(N,normalize(vec3(-.45,.75,.5))); k=k*.5+.5; k=mix(k+b*.12,floor(k*5.+b*1.2+.5)/5.,.45);
 float r=max(dot(N,normalize(vec3(.95,-.05,.2))),0.); r=floor(r*4.+b*1.5+.5)/4.;
 float g=max(dot(N,normalize(vec3(-.9,-.3,.1))),0.); g=floor(g*4.+b*1.5+.5)/4.;
 vec3 d=chest-w; float cr=exp(-dot(d.xy,d.xy)/36000.)*glow; vec3 e=face-w; float fg=exp(-dot(e.xy,e.xy)/9000.)*eyes;
 vec3 o=pow(c,vec3(.9))*(.26+.88*k);
 o+=vec3(.27,.19,.36)*max(k-.6,0.)*.30+vec3(.60,.06,.12)*r*r*r*.20+vec3(.20,.40,.26)*g*g*.20;
 o+=vec3(.75,.07,.12)*cr*.10*(.4+k)+vec3(.16,.5,.27)*fg*.05; float L=dot(o,vec3(.3,.5,.2)); o*=mix(.62,1.12,smoothstep(.07,.24,L)); return o*(1.-dark); }
vec3 burn(vec3 c, vec2 p){ if(dis<=0.) return c; float q=.62*vn(p/46.)+.38*vn(p/15.); q=q*.75+.25*clamp((w.y)/220.,0.,1.); q=1.-q; float edge=dis*1.02-q*.95+.0; if(edge>.06) discard; return edge>.03?vec3(.42,.09,.10):c*(1.-dis*.4); }`;
const mats = [], uni = () => ({ map: { value: null }, glow: { value: 1 }, eyes: { value: 1 }, dis: { value: 0 }, dark: { value: 0 }, chest: { value: new T.Vector3() }, face: { value: new T.Vector3() } });
const mat = (fs, o = {}) => { const m = new T.ShaderMaterial({ vertexShader: VS, fragmentShader: 'uniform sampler2D map;\n' + NOISE + LIT + fs, uniforms: { ...uni(), ...o }, side: T.DoubleSide }); mats.push(m); return m; };
const SKIN = `void main(){ vec4 t=texture2D(map,u); if(t.a<.5) discard; vec2 p=u*vec2(${IW}.,${IH}.); vec3 c=t.rgb; if(p.x>1100.&&p.y<264.) c*=vec3(1.5,.55,.6); float gr=max(c.g-max(c.r,c.b)*1.02,0.);
 vec3 o=lit(c,p); o=mix(o,pow(c,vec3(.75))*(.75+.7*eyes),clamp(gr*5.,0.,1.)*min(eyes+.15,1.)); float rd=clamp((c.r-max(c.g,c.b)*1.75-.12)*3.,0.,1.); o=mix(o,pow(c,vec3(.8))*(.45+.8*glow),rd*.6); gl_FragColor=vec4(burn(o,p),1.); }`;
const FLAT = `uniform vec3 tint; void main(){ vec2 p=u*vec2(260.,120.); gl_FragColor=vec4(burn(lit(tint*(.75+.5*blot(p*1.3)),p),w.xy+300.),1.); }`;
const REEL = `uniform float off,blur; void main(){ float a=(u.y-.5)*2.; float y=asin(clamp(a,-1.,1.))/3.14159*1.05+.5; vec3 c=vec3(0.); for(int i=0;i<9;i++) c+=texture2D(map,vec2(u.x,y-off+blur*(float(i)-4.)/4.)).rgb; c/=9.; float lum=dot(c,vec3(.45,.4,.15)); c*=1.-0.*lum;
 float s=sqrt(max(1.-a*a*.8,0.)); float b=blot(u*vec2(90.,190.)+w.xy*.0)-.5; c=pow(c,vec3(.78))*(.12+1.0*glow)*(.45+.65*s+b*.25)+vec3(.22,.09,.04)*max(glow-1.2,0.)*s; c=min(c,vec3(1.,.74,.56)); gl_FragColor=vec4(burn(c*(1.-dark),u*150.+w.xy*.4),1.); }`;

async function sheet(name, x0, x1, y0, y1, st) { // siatka reliefu w układzie ilustracji
  const z = await f32(name + '_z'), nx = Math.ceil((x1 - x0) / st), ny = Math.ceil((y1 - y0) / st), g = new T.PlaneGeometry(1, 1, nx, ny), P = g.attributes.position, U = g.attributes.uv, rest = [];
  for (let i = 0; i < P.count; i++) { const x = x0 + (i % (nx + 1)) * st, y = y0 + Math.floor(i / (nx + 1)) * st, xi = Math.min(IW - 1, x | 0), yi = Math.min(IH - 1, y | 0); rest.push([x, y, z[yi * IW + xi]]); U.setXY(i, x / IW, y / IH); }
  const m = mat(SKIN); m.uniforms.map.value = await tex(name); const o = new T.Mesh(g, m); o.frustumCulled = false; sc.add(o); o.rest = rest; return o;
}
const body = await sheet('body', 300, 1300, 80, 900, 5), hat = await sheet('hat', 785, 1040, 60, 220, 5), lever = await sheet('lever', 1070, 1205, 180, 600, 5);
const zb = await f32('body_z');
const reels = []; for (let r = 0; r < 3; r++) { // szyba k: siatka na czworokącie z ilustracji, bęben kręci się w teksturze
  const q = geo.reels[r], g = new T.PlaneGeometry(1, 1, 8, 24), rest = []; for (let i = 0; i < g.attributes.position.count; i++) { const a = (i % 9) / 8, b = Math.floor(i / 9) / 24, L = (p, s, t) => p + (s - p) * t; const x = L(L(q[0][0], q[1][0], a), L(q[3][0], q[2][0], a), b), y = L(L(q[0][1], q[1][1], a), L(q[3][1], q[2][1], a), b); rest.push([x, y, zb[(y | 0) * IW + (x | 0)] + 7]); g.attributes.uv.setXY(i, a, b); }
  const m = mat(REEL, { off: { value: 0 }, blur: { value: 0 } }); m.uniforms.map.value = await tex('reel' + r); const o = new T.Mesh(g, m); o.rest = rest; o.frustumCulled = false; sc.add(o); reels.push(o);
}
const D = Math.PI / 180, cl = (x) => Math.min(1, Math.max(0, x)), S = (a, b, x) => { const t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const rot = (x, y, cx, cy, d) => { const c = Math.cos(d * D), s = Math.sin(d * D); x -= cx; y -= cy; return [cx + x * c - y * s, cy + x * s + y * c]; };
function trunk(x, y, z, p) { // wspólny ruch tułowia: skręt, przechył, przesunięcie barków, osiadanie, zwinięcie przy śmierci
  const up = 1 - S(430, 860, y), t = S(600, 890, y);
  x = CX + (x - CX) * (1 - .2 * t); y -= 22 * S(690, 890, y);
  const a = (p.yaw * (.35 + .65 * up) + p.twist * up) * D, X = x - CX; x = CX + X * Math.cos(a) + (z - 60) * Math.sin(a); z = 60 + (z - 60) * Math.cos(a) - X * Math.sin(a);
  [x, y] = rot(x, y, CX, 800, p.lean * up); x += p.shX * up; y -= p.bob * (1 - S(700, 880, y)); y = GY - (GY - y) * (1 + p.squash * up);
  if (p.sink) { const h = Math.max(0, GY - y), k = p.sink; const f = 1 - k * (.62 + .24 * S(0, 700, h)); y = GY - h * f - k * 10 * Math.sin(x * .031 + h * .01); x = CX + (x - CX) * (1 + .24 * k * (1 - S(100, 760, h))) + k * 14 * Math.sin(h * .02); }
  return [x, y, z];
}
function bodyAt(r, p) {
  let [x, y, z] = r;
  // szpon: przedramię od łokcia, dłoń od nadgarstka
  const in1 = S(690, 575, x) * S(340, 400, y) * (1 - S(715, 740, y)), wf = in1 * S(660, 560, x), wh = S(520, 425, x) * S(420, 520, y) * (1 - S(715, 740, y));
  if (wh > 0) [x, y] = rot(x, y, 480, 500, p.clawH * wh); if (wf > 0) { [x, y] = rot(x, y, 625, 410, p.clawF * wf); } y -= p.clawUp * S(720, 540, r[0]) * (1 - S(700, 760, r[1]));
  // głowa
  const hd = (1 - S(200, 262, r[1])) * S(770, 830, r[0]); x += p.headX * hd; y += p.headY * hd;
  // poły szaty idą za stopami, falowanie w dół
  const t = S(600, 885, r[1]), L = 1 - S(850, 1010, r[0]), R = 1 - L; if (r[1] > 600) {
    x += t * (.75 * (p.footA[0] * L + p.footB[0] * R)) + t * p.ripA * Math.sin(p.ripple - r[1] * .022 + r[0] * .008);
    y -= t * (.5 * (p.footA[1] * L + p.footB[1] * R)); z += 34 * S(600, 740, r[1]) * (cl(p.footA[1] / 40) * Math.exp(-(((r[0] - 850) / 70) ** 2)) + cl(p.footB[1] / 40) * Math.exp(-(((r[0] - 1010) / 70) ** 2)));
    x += p.ripA * .3 * t * Math.sin(p.ripple * 2 + r[0] * .03); }
  return trunk(x, y, z, p);
}
function put(o, f) { const P = o.geometry.attributes.position; for (let i = 0; i < P.count; i++) { const [x, y, z] = f(o.rest[i]); P.setXYZ(i, x - CX, GY - y, z); } P.needsUpdate = true; o.geometry.computeVertexNormals(); }
// żetony: krążki z rantem i nacięciami
const chipG = new T.CylinderGeometry(24, 24, 9, 20), slotG = new T.BoxGeometry(9, 9.8, 50), chips = [];
for (let i = 0; i < 18; i++) { const g = new T.Group(), red = i % 3 !== 1; const a = new T.Mesh(chipG, mat(FLAT, { tint: { value: new T.Color(...(red ? [.24, .055, .08] : [.06, .15, .10])) } })); g.add(a);
  for (let k = 0; k < 3; k++) { const s = new T.Mesh(slotG, mat(FLAT, { tint: { value: new T.Color(.17, .10, .13) } })); s.rotation.y = k * Math.PI / 3; g.add(s); } const c = new T.Mesh(new T.CylinderGeometry(15, 15, 10.6, 16), a.material); g.add(c); sc.add(g); g.scale.setScalar(.8); chips.push(g); }
// buty: ciężkie, z blachą na nosku
const boots = [0, 1].map(() => { const g = new T.Group(), dk = () => mat(FLAT, { tint: { value: new T.Color(.085, .062, .085) } }), add = (ge, m, x, y, z, sx, sy, sz) => { const o = new T.Mesh(ge, m); o.position.set(x, y, z); o.scale.set(sx, sy, sz); g.add(o); }, sp = new T.SphereGeometry(1, 20, 14);
  add(sp, dk(), 34, 23, 6, 52, 24, 30); add(sp, dk(), -8, 34, 0, 36, 40, 28); add(sp, mat(FLAT, { tint: { value: new T.Color(.105, .06, .08) } }), 64, 20, 8, 25, 19, 28); add(new T.BoxGeometry(1, 1, 1), dk(), 24, 4, 6, 118, 8, 50); sc.add(g); return g; });
const hsh = (i, k) => { const s = Math.sin(i * 91.7 + k * 47.3) * 43758.5; return s - Math.floor(s); };

window.go = (state, i) => {
  const p = pose(state, i);
  put(body, (r) => bodyAt(r, p));
  const hr = (r) => { let [x, y] = rot(r[0], r[1], 905, 165, p.hatR); x += p.headX * 1.1; y += p.headY; const b = trunk(p.sink ? 905 : x, p.sink ? 165 : y, r[2] + 110, p); if (p.sink) { b[0] += x - 905; b[1] = Math.min(b[1] + (y - 165), GY + 40) ; } b[0] += p.hatX; b[1] -= p.hatY; return b; }; put(hat, hr);
  put(lever, (r) => { const wr = 1 - S(380, 470, r[1]); let [x, y] = rot(r[0], r[1], 1140, 425, p.lever * .5 * wr); [x, y] = rot(x, y, 1112, 545, p.lever * .5); x += p.levX; y -= p.levY; if (p.sink) { const b = trunk(1132, 545, r[2] + 70, p); return [b[0] + x - 1132, Math.min(b[1] + y - 545, GY + 4), b[2]]; } return trunk(x, y, r[2] + 70, p); });
  reels.forEach((o, k) => { put(o, (r) => bodyAt(r, p)); o.material.uniforms.off.value = p.reel[k]; o.material.uniforms.blur.value = p.blur; });
  boots.forEach((g, k) => { const f = k ? p.footB : p.footA; g.position.set((k ? 62 : -88) + f[0], f[1], k ? 60 : 110); g.rotation.z = f[2] * -D; g.visible = p.sink < .5; });
  chips.forEach((g, k) => { g.visible = true;
    if (k < 8) { // krąg żetonów wokół postaci: pętla = przesunięcie o jedno miejsce co dwa (kolory się zgadzają co 3 – różnice gubi mgła)
      const a = (k / 8 + p.chips) * Math.PI * 2 , h = [420, 250, 560, 330, 200, 480, 300, 610][k]; g.position.set(Math.cos(a) * (360 + 40 * hsh(k, 1)), h + 26 * Math.sin(a * 2 + k) - (p.sink ? p.sink * h * .97 : 0), Math.sin(a) * 420); g.rotation.set(a * 2 + k, k, a + k * 2); if (p.dissolve > .2 + hsh(k, 3) * .5) g.visible = false; g.scale.setScalar(.8 + .3 * hsh(k, 2)); if (state === 'attack' || state === 'hit' || state === 'die') { const j = i * .05; g.position.y += 14 * Math.sin(j * 9 + k); g.rotation.x += j * 6; } }
    else { const b = p.burst > 0 ? p.burst + .06 : -1, on = b > 0 && b < 1 && (!p.few || k < (p.few === 1 ? 12 : 18)); g.visible = on; if (!on) return; const an = (p.few ? Math.PI * hsh(k, 4) : (-.35 + 1.15 * hsh(k, 4))), v = 300 + 330 * hsh(k, 5), yy = 330 * (1 - p.sink * .7) + Math.sin(an) * v * b * 1.3 - 520 * b * b;
      g.position.set((p.few ? 0 : 40) + Math.cos(an) * v * b * 1.15, Math.max(yy, 6), 340); g.rotation.set(yy <= 6 ? .25 : b * 9 + k, k, yy <= 6 ? 0 : b * 7); g.scale.setScalar(.8); if (p.dissolve > .4 + hsh(k, 6) * .4) g.visible = false; } });
  const c = trunk(945, 415, 120, p), f = trunk(905, 195, 90, p);
  for (const m of mats) { const u = m.uniforms; u.glow.value = p.glow; u.eyes.value = p.eyes; u.dis.value = p.dissolve; u.dark.value = p.dark; u.chest.value.set(c[0] - CX, GY - c[1], 0); u.face.value.set(f[0] - CX, GY - f[1], 0); }
  gl.render(sc, cam); const h = hr([930, 80, 0]);
  return { png: gl.domElement.toDataURL('image/png').slice(22), hat: [h[0] - CX, GY - h[1]], pose: p };
};
window.ready = true;
