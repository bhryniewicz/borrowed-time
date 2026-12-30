// Szklany zbiornik z Ektoplazmą (walec promień 0,585, y −0,66…0,60) – shadery z ../../demon_capsule/scene.js; w cieczy pływa duszek (tekstura).
// DROPS – krople i korona: układ zbiornika na obrazie (org: x, y, skala, obrót).
import { THREE, NOISE, P } from '/kit_ecto_czas/kit.js';
import * as MT from '/kit_ecto_czas/matte.js';
import * as FLUID from '/matte_fluid.js';
import { canvas as ghost } from '/big_souls/ghost.js';
// --- ciecz ---
const LOW = -0.66, TOP = 0.60, RL = 0.585;
const demonTex = new THREE.CanvasTexture(ghost); demonTex.colorSpace = THREE.SRGBColorSpace; demonTex.anisotropy = 8;
export const U = { t: { value: 0 }, level: { value: 0 }, slosh: { value: 0 }, wave: { value: new THREE.Vector2() }, dip: { value: 0 }, foam: { value: 0 }, churn: { value: 0 }, glow: { value: 0 }, flash: { value: 0 },
  demon: { value: demonTex }, hasDemon: { value: 0 }, dpos: { value: new THREE.Vector4() }, dscale: { value: new THREE.Vector2(1, 1) }, bub: { value: Array.from({ length: 44 }, () => new THREE.Vector4()) } };
const SURF = `uniform float t, level, slosh, dip; uniform vec2 wave;
float surf(vec2 q){ float r = length(q), k = 15.; float front = smoothstep(wave.y * 3.4 + .06, wave.y * 3.4 - .10, r);
  return level + slosh * q.x + wave.x * front * cos(r * k - wave.y * 34.) * (1. - .45 * r / .585) - dip * exp(-r * r * 26.) + .004 * sin(q.x * 17. + t * 6.) * cos(q.y * 13. - t * 5.); }`;
const wallMat = new THREE.ShaderMaterial({ uniforms: U, transparent: true, vertexShader: 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: P ? MT.wall(P, NOISE, SURF) : `${NOISE}${SURF}
  uniform float foam, churn, glow, flash, hasDemon; uniform sampler2D demon; uniform vec4 dpos; uniform vec2 dscale; uniform vec4 bub[44]; varying vec3 p;
  vec4 dem(vec2 q){ vec2 v = q - dpos.xy; float c = cos(-dpos.z), s = sin(-dpos.z); v = mat2(c, s, -s, c) * v / dscale; vec2 uv = vec2(v.x / 1.6 + .5, (v.y + 1.05) / 2.); if (uv.x < 0. || uv.x > 1. || uv.y < 0. || uv.y > 1.) return vec4(0.); return texture2D(demon, uv); }
  void main(){
    float L = surf(p.xz); if (p.y > L || p.z < 0.) discard;
    float nx = p.x / .585, depth = sqrt(max(0., 1. - nx * nx)), up = clamp((p.y + .66) / 1.26, 0., 1.);
    vec2 q = vec2(p.x * (.80 + .30 * nx * nx), p.y);                                   // soczewka walca
    vec2 w = vec2(fbm(q * 3. + vec2(0., -t * .55)), fbm(q * 3. + vec2(7., t * .45))) - .5;
    float near = exp(-max(0., L - p.y) * 5.);
    q += w * (.018 + .085 * churn) + vec2(.012 * near * sin(p.y * 42. - t * 11.), 0.) * (churn + .15);
    float sw = fbm(q * vec2(2.6, 3.8) + w * (1.6 + 2.2 * churn) + vec2(t * .13, -t * .22));
    vec3 deep = vec3(.005, .017, .008), mid = vec3(.019, .066, .024), lite = vec3(.100, .255, .088);
    float body = depth * (.36 + .52 * up) + (sw - .5) * (.75 + .5 * churn);
    vec3 c = mix(deep, mid, smoothstep(.05, .62, body)); c = mix(c, lite, smoothstep(.52, 1.12, body) * .85);
    float ca = 1. - abs(2. * fbm(q * vec2(5., 3.2) + w * 3. + vec2(-t * .3, t * .35)) - 1.); // siatka światła pod taflą
    c += lite * pow(ca, 9.) * (.55 * smoothstep(.15, 1., up) + 1.1 * glow) * depth;
    vec2 ctr = p.xy - vec2(0., -.05);
    float core = exp(-dot(ctr * vec2(1.5, 1.05), ctr * vec2(1.5, 1.05)) * 3.2);
    c += vec3(.150, .520, .150) * glow * (.24 + 1.15 * core) * (.55 + .9 * sw) * (.35 + .65 * depth) + vec3(.52, .90, .46) * flash * (.20 + .95 * core);
    float back = 0.;
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w < .5) { float r = bub[i].z * 1.15, d = length(q - bub[i].xy) / r; if (d < 1.2) { back += (smoothstep(.55, .95, d) * smoothstep(1.12, .97, d) * .6 + smoothstep(.45, 0., length((q - bub[i].xy) / r - vec2(-.35, .38)))); } }
    c += vec3(.24, .46, .22) * back * .6;
    if (hasDemon > .5) {
      vec4 d = dem(q); vec3 dc = d.rgb * d.rgb * 2.6 + vec3(.02, .05, .02);
      float ed = dem(q + vec2(.02, .0)).a + dem(q - vec2(.02, .0)).a + dem(q + vec2(0., .025)).a + dem(q - vec2(0., .025)).a;
      c *= 1. - .62 * smoothstep(0., 3., ed) * (1. - d.a);                                 // cień wokół sylwetki
      dc += vec3(.04, .15, .04) * glow * (1. - smoothstep(2.2, 4., ed)) * 2.;               // zielona krawędź pod światło
      float haze = .035 + .10 * smoothstep(.45, .85, sw) + .16 * foam;
      c = mix(c, mix(dc, c + mid * .4, haze), d.a);
    }
    float fm = fbm(q * vec2(11., 8.) + vec2(0., -t * 2.) + w * 3.), plume = exp(-pow(abs(q.x - dpos.x) * 2.3, 2.)) * smoothstep(-.75, .35, p.y + .45 * foam);
    c = mix(c, vec3(.30, .55, .27), smoothstep(.62 - .42 * foam * plume, .95 - .3 * foam * plume, fm) * foam * .85);
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w > .5) {
      vec2 v = (q - bub[i].xy) / bub[i].z; float d = length(v); if (d > 1.25) continue;
      float in1 = smoothstep(1.05, .95, d);
      c = mix(c, c * .62 + vec3(.03, .10, .05), in1 * smoothstep(.2, .9, d) * .8);
      c += vec3(.55, .85, .48) * (smoothstep(.68, .92, d) * smoothstep(1.06, .95, d)) * (.45 + .55 * clamp(v.y * .5 - v.x * .5 + .4, 0., 1.)) * .55;
      c += vec3(.95, 1., .95) * smoothstep(.34, .10, length(v - vec2(-.36, .40)));
    }
    float men = smoothstep(.030, .0, L - p.y); c += vec3(.28, .50, .24) * men * .75; c *= 1. - .45 * smoothstep(.02, .05, L - p.y) * smoothstep(.13, .05, L - p.y);
    c *= mix(.16, 1., smoothstep(.0, .55, depth));                                         // ciemne boki walca
    c += vec3(.11, .29, .11) * smoothstep(.86, .93, abs(nx)) * smoothstep(.985, .94, abs(nx)) * (.55 + 1.2 * glow);  // załamany skraj
    c *= mix(.42, 1., smoothstep(-.66, -.46, p.y)) * mix(1., .55, smoothstep(.44, .58, p.y));
    gl_FragColor = vec4(c, 1.);
  }` });
const wall = new THREE.Mesh(new THREE.CylinderGeometry(RL, RL, TOP - LOW, 160, 1, true), wallMat); wall.geometry.translate(0, (TOP + LOW) / 2, 0); wall.renderOrder = 5;
const discGeo = new THREE.CircleGeometry(RL, 128, 0, Math.PI * 2); discGeo.rotateX(-Math.PI / 2);
const dense = (() => { const n = 90, m = 160, pos = [], idx = []; for (let i = 0; i <= n; i++) for (let j = 0; j <= m; j++) { const r = RL * i / n, a = j / m * Math.PI * 2; pos.push(Math.cos(a) * r, 0, Math.sin(a) * r); } for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = i * (m + 1) + j; idx.push(a, a + 1, a + m + 1, a + 1, a + m + 2, a + m + 1); } const b = new THREE.BufferGeometry(); b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); return b; })();
export const discs = [-1, 1].map((side) => { const m = new THREE.Mesh(dense, new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, uniforms: { ...U, side: { value: side } },
  vertexShader: `${SURF} varying vec3 p, n; void main(){ vec2 q = position.xz; float e = .004, L = surf(q); p = vec3(q.x, L, q.y); n = normalize(vec3(surf(q - vec2(e, 0.)) - surf(q + vec2(e, 0.)), 2. * e, surf(q - vec2(0., e)) - surf(q + vec2(0., e)))); gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.); }`,
  fragmentShader: P ? FLUID.disc(P, NOISE) : `${NOISE} uniform float side, glow, flash, foam, t; varying vec3 p, n; void main(){ if (p.z * side < 0.) discard; vec3 N = normalize(n), V = normalize(vec3(0., .16, 1.));
    float f = pow(1. - clamp(abs(dot(N, V)), 0., 1.), 2.); vec3 H = normalize(V + normalize(vec3(-.5, .9, .25))); float sp = pow(clamp(dot(N, H), 0., 1.), 40.);
    vec3 c = mix(vec3(.035, .13, .045), vec3(.21, .42, .19), clamp(.5 + 1.6 * dot(N, vec3(-.6, .1, .5)), 0., 1.)) * (.55 + .5 * f) + vec3(.8, 1., .85) * sp * .8 + vec3(.24, .7, .24) * (glow * .6 + flash);
    c = mix(c, vec3(.42, .64, .36), foam * smoothstep(.45, .75, fbm(p.xz * 14. + t))); c *= mix(1., .35, smoothstep(.50, .585, length(p.xz))); gl_FragColor = vec4(c, .96); }` })); m.renderOrder = side < 0 ? 2 : 4; return m; });
// szkło: tył (ciemne wnętrze) i przód (odbicia lampy, połysk skraju, przebieg błysku)
const glassGeo = new THREE.CylinderGeometry(0.61, 0.61, 1.24, 160, 1, true); glassGeo.translate(0, -0.03, 0);
const GV = 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }';
const back = new THREE.Mesh(glassGeo, new THREE.ShaderMaterial({ uniforms: U, side: THREE.BackSide, transparent: true, depthWrite: false, vertexShader: GV,
  fragmentShader: P ? FLUID.back(P) : `${NOISE} uniform float glow, flash, t; varying vec3 p; void main(){ float nx = p.x / .61; vec3 c = mix(vec3(.006, .011, .010), vec3(.022, .048, .034), 1. - abs(nx)) + vec3(.04, .16, .04) * (glow + flash); gl_FragColor = vec4(c, .80); }` })); back.renderOrder = 1;
export const front = new THREE.Mesh(glassGeo, new THREE.ShaderMaterial({ uniforms: { ...U, sweep: { value: -2 } }, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, vertexShader: GV,
  fragmentShader: P ? FLUID.front(P) : `${NOISE} uniform float glow, flash, sweep, t; varying vec3 p; void main(){ float nx = p.x / .61, y = p.y; float a = asin(clamp(nx, -1., 1.));
    float sm = .72 + .5 * fbm(vec2(a * 5., y * 2.2) + 4.);                                       // smugi na szkle
    float win = smoothstep(-.98, -.90, a) * smoothstep(-.60, -.70, a) * smoothstep(-.50, -.38, y) * smoothstep(.50, .40, y); win *= .62 + .38 * smoothstep(-.4, .45, y);
    win *= 1. - .85 * smoothstep(.012, .004, abs(y - .19));                                       // szczeblina okna
    float thin = smoothstep(-.53, -.51, a) * smoothstep(-.455, -.475, a) * smoothstep(-.42, -.30, y) * smoothstep(.46, .36, y);
    float cool = smoothstep(.93, 1.02, a) * smoothstep(1.18, 1.08, a) * smoothstep(-.55, -.2, y) * smoothstep(.5, .2, y);
    vec3 c = vec3(1., .93, .84) * (win * .26 + thin * .12) * sm + vec3(.55, .66, .92) * cool * .20 * sm;
    float edge = smoothstep(.90, 1., abs(nx)); c += vec3(.16, .25, .20) * edge * .5 + vec3(.18, .5, .18) * edge * (glow * .5 + flash);
    float sw = y + a * .55 - sweep; c += vec3(.9, 1., .92) * (exp(-sw * sw * 130.) * .55 + exp(-pow(sw + .20, 2.) * 900.) * .35);
    gl_FragColor = vec4(c, clamp(edge * .55, 0., 1.)); }` })); front.renderOrder = 6;
export const SEG = 64;
export const dropU = { n: { value: 0 }, a: { value: Array.from({ length: SEG }, () => new THREE.Vector4()) }, r: { value: Array.from({ length: SEG }, () => new THREE.Vector2()) }, glow: U.glow, org: { value: new THREE.Vector4(0, 0, 1, 0) }, cr: { value: new THREE.Vector4() } };  // cr: wysokość, postęp, podstawa, czas korony
export const DROPS = P ? MT.drop(P, NOISE, SEG) : `${NOISE} uniform vec4 cr; uniform int n; uniform vec4 a[${SEG}]; uniform vec2 r[${SEG}]; uniform float glow; uniform vec4 org; varying vec2 p; vec2 P;
  float rad;                                                                          // promień kropli w tym miejscu (średnia ważona)
  float field(vec2 q){ float d = 0., w = 0.; for (int i = 0; i < ${SEG}; i++) { if (i >= n) break; vec2 A = a[i].xy, B = a[i].zw - A, v = q - A; float h = clamp(dot(v, B) / (dot(B, B) + 1e-6), 0., 1.), R = mix(r[i].x, r[i].y, h), e = length(v - B * h) - R, k = exp(-e * 90.); d += k; w += k * R; } rad = w / (d + 1e-9); return -log(d + 1e-9) / 90.; }
  vec4 sheet(float s){                                                               // błona korony: s = 1 przód, -1 tył walca
    float y = P.y - cr.z, k = 1. + 1.7 * cr.y * clamp(y, 0., 1.), x = P.x / k / .555; if (abs(x) > .999 || cr.x <= 0.) return vec4(0.);
    float an = asin(x) * s + s * 1.7, yb = y + s * .092 * sqrt(1. - x * x); if (yb < 0.) return vec4(0.);
    float sp = pow(vn(vec2(an * 3.4 + 9., 1.)), 1.4) * .75 + pow(vn(vec2(an * 5.2 + 3., 4.)), 3.) * .75, H = cr.x * (.34 + .95 * sp) * (1. - .55 * cr.y * vn(vec2(an * 4., 7.)));
    float u = yb / H, w = fwidth(yb) * 1.2; if (u > 1.05) return vec4(0.);
    float st = fbm(vec2(an * 6.5 + yb * 1.5, yb * 3.2 - cr.w * 5.)), hole = smoothstep(.30, .55, st + (1. - u) * .9 - cr.y * .55), e = smoothstep(1., .80, u);
    float side = .5 + .5 * x * -s, m = smoothstep(H + w, H - w, yb) * hole * smoothstep(1., .72, cr.y);
    vec3 c = mix(vec3(.012, .045, .016), vec3(.085, .235, .075), st * 1.1 * side + .18 * u) + vec3(.40, .62, .32) * pow(1. - e, 1.5) * (.35 + side) + vec3(.7, .95, .6) * pow(smoothstep(.52, .78, st), 2.) * .40 * side;
    return vec4(c * m, m * (s > 0. ? .90 : .97)); }
  void main(){ vec2 o = p - org.xy; float oc = cos(-org.w), os = sin(-org.w); P = mat2(oc, os, -os, oc) * o / org.z; vec4 k0 = sheet(-1.), k1 = sheet(1.), cw = vec4(k0.rgb * (1. - k1.a) + k1.rgb, k0.a + k1.a - k0.a * k1.a);
    float d = n > 0 ? field(P) : 1., rr = rad; if (d > .02) { gl_FragColor = cw; return; } float e = .004; vec2 gr = vec2(field(P + vec2(e, 0.)) - d, field(P + vec2(0., e)) - d) / e;
    float in1 = clamp(-d / max(rr, .006), 0., 1.), z = sqrt(1. - (1. - in1) * (1. - in1)); vec3 N = normalize(vec3(gr * (1. - in1), z + .02));
    float li = clamp(dot(N, normalize(vec3(-.55, .65, .5))), 0., 1.), ex = pow(clamp(dot(N, normalize(vec3(.4, -.6, .6))), 0., 1.), 2.);
    vec3 c = mix(vec3(.008, .034, .012), vec3(.095, .240, .080), li * li) + vec3(.17, .40, .14) * ex * (.7 + glow) + vec3(.92, 1., .86) * pow(clamp(dot(N, normalize(vec3(-.42, .55, .72))), 0., 1.), 26.) * 1.3;
    float m = smoothstep(.003, -.003, d) * mix(1., .80, in1); c *= smoothstep(-.001, -.012, d) * .88 + .12; gl_FragColor = vec4(c * m + cw.rgb * (1. - m), m + cw.a * (1. - m)); }`;
export function mount(g) { g.add(back, ...discs, wall, front); }
export const redraw = () => { demonTex.needsUpdate = true; };
