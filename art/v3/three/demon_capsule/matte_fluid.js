// Matowe odpowiedniki shaderów kapsuły (presety mat_b*): ta sama mechanika ruchu i te same uniformy co w scene.js,
// ale płaskie tony, mało szczegółu, jeden pas światła na szkle. Każda funkcja zwraca cały fragment shader.
import { toneGLSL, vec, f } from '/mat_presets.js';
const smooth = (P, N) => N.replace('i < 5', `i < ${P.detail.noise}`).replace('return s; }', `return s * ${f(0.96875 / (1 - 0.5 ** P.detail.noise))}; }`);  // mniej oktaw = większe, spokojniejsze plamy, ta sama średnia

export const wall = (P, N, SURF) => `${smooth(P, N)}${SURF}${toneGLSL(P)}
  uniform float foam, churn, glow, flash, hasDemon; uniform sampler2D demon; uniform vec4 dpos; uniform vec2 dscale; uniform vec4 bub[44]; varying vec3 p;
  vec4 dem(vec2 q){ vec2 v = q - dpos.xy; float c = cos(-dpos.z), s = sin(-dpos.z); v = mat2(c, s, -s, c) * v / dscale; vec2 uv = vec2(v.x / 1.6 + .5, (v.y + 1.05) / 2.); if (uv.x < 0. || uv.x > 1. || uv.y < 0. || uv.y > 1.) return vec4(0.); return texture2D(demon, uv); }
  void main(){
    float L = surf(p.xz); if (p.y > L || p.z < 0.) discard;
    float nx = p.x / .585, depth = sqrt(max(0., 1. - nx * nx)), up = clamp((p.y + .66) / 1.26, 0., 1.), sw1 = ${f(P.detail.swirl)};
    vec2 q = vec2(p.x * (.80 + .30 * nx * nx), p.y);
    vec2 w = vec2(fbm(q * 2.2 + vec2(0., -t * .5)), fbm(q * 2.2 + vec2(7., t * .4))) - .5;
    q += w * (.012 + .060 * churn);
    float sw = fbm(q * vec2(1.9, 2.6) + w * (1.2 + 1.6 * churn) + vec2(t * .12, -t * .20));
    vec2 ctr = p.xy - vec2(0., -.05); float core = exp(-dot(ctr * vec2(1.5, 1.05), ctr * vec2(1.5, 1.05)) * 2.4);
    float v = .16 + depth * (.18 + .26 * up) + (sw - .45) * (.55 + .5 * churn) * sw1 + glow * (.14 + .40 * core) * (.5 + .5 * depth) + flash * (.10 + .30 * core);
    v -= .16 * smoothstep(-.44, -.62, p.y) + .14 * smoothstep(.46, .58, p.y);
    vec3 c = fluid(clamp(v, 0., 1.));
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w < .5) { float d = length(q - bub[i].xy) / bub[i].z; c = mix(c, fluid(.62), smoothstep(1.1, .95, d) * .45); }
    float fm = fbm(q * vec2(7., 5.) + vec2(0., -t * 1.6) + w * 2.), plume = exp(-pow(abs(q.x - dpos.x) * 2.3, 2.)) * smoothstep(-.75, .35, p.y + .45 * foam);
    if (hasDemon > .5) {
      vec4 d = dem(q);
      float ed = dem(q + vec2(.03, .0)).a + dem(q - vec2(.03, .0)).a + dem(q + vec2(0., .035)).a + dem(q - vec2(0., .035)).a;
      c *= 1. - .30 * smoothstep(0., 3., ed) * (1. - d.a);
      c = mix(c, mix(d.rgb, c, .05 + .16 * foam), d.a);
      for (int s = -1; s <= 1; s += 2) { vec2 e = q - dpos.xy - vec2(float(s) * .077, -.012) * dscale; c += vec3(.95, .42, .10) * .09 * exp(-dot(e, e) * 260.); }
    }
    c = mix(c, FOAM * .72, smoothstep(.66 - .40 * foam * plume, .78 - .36 * foam * plume, fm) * foam * .62);
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w > .5) {
      float d = length((q - bub[i].xy) / bub[i].z); if (d > 1.25) continue;
      c = mix(c, FOAM * .55, smoothstep(.62, .78, d) * smoothstep(1.10, .96, d) * .75); }
    c = mix(c, FOAM * .62, smoothstep(.028, .018, L - p.y)); c *= 1. - .30 * smoothstep(.02, .035, L - p.y) * smoothstep(.10, .05, L - p.y);
    c *= mix(.22, 1., smoothstep(.0, .50, depth));
    gl_FragColor = vec4(c, 1.); }`;

export const disc = (P, N) => `${smooth(P, N)}${toneGLSL(P)} uniform float side, glow, flash, foam, t; varying vec3 p, n; void main(){ if (p.z * side < 0.) discard; vec3 N = normalize(n);
    float v = clamp(.42 + 1.1 * dot(N, vec3(-.6, .1, .5)), 0., .85) + .15 * glow + .4 * flash - .45 * smoothstep(.46, .585, length(p.xz));
    vec3 c = mix(fluid(clamp(v, 0., 1.)), FOAM * .72, foam * smoothstep(.52, .62, fbm(p.xz * 9. + t)) * .8); gl_FragColor = vec4(c, .97); }`;

export const back = (P) => `${toneGLSL(P)} uniform float glow, flash, t; varying vec3 p; void main(){ float nx = p.x / .61; gl_FragColor = vec4(fluid(0.) * mix(.30, .85, smoothstep(1., .55, abs(nx))) + fluid(.5) * .25 * (glow + flash), .84); }`;

// jeden pas światła z lewej i ciemniejszy skraj szkła
export const front = (P) => `uniform float glow, flash, sweep, t; varying vec3 p; void main(){ float nx = p.x / .61, y = p.y, a = asin(clamp(nx, -1., 1.));
    float band = smoothstep(-.96, -.90, a) * smoothstep(-.62, -.68, a) * smoothstep(-.52, -.44, y) * smoothstep(.50, .42, y), edge = smoothstep(.90, .97, abs(nx)), sw = y + a * .55 - sweep;
    vec3 c = vec3(.80, .92, .80) * (band * ${f(P.glass.band)} + exp(-sw * sw * 60.) * ${f(P.glass.sweep * 0.35)}); gl_FragColor = vec4(c, edge * .50); }`;

export const drop = (P, N, SEG) => `${smooth(P, N)}${toneGLSL(P)} uniform vec4 cr; uniform int n; uniform vec4 a[${SEG}]; uniform vec2 r[${SEG}]; uniform float glow; varying vec2 p; float rad;
  float field(vec2 q){ float d = 0., w = 0.; for (int i = 0; i < ${SEG}; i++) { if (i >= n) break; vec2 A = a[i].xy, B = a[i].zw - A, v = q - A; float h = clamp(dot(v, B) / (dot(B, B) + 1e-6), 0., 1.), R = mix(r[i].x, r[i].y, h), e = length(v - B * h) - R, k = exp(-e * 90.); d += k; w += k * R; } rad = w / (d + 1e-9); return -log(d + 1e-9) / 90.; }
  vec4 sheet(float s){
    float y = p.y - cr.z, k = 1. + 1.7 * cr.y * clamp(y, 0., 1.), x = p.x / k / .555; if (abs(x) > .999 || cr.x <= 0.) return vec4(0.);
    float an = asin(x) * s + s * 1.7, yb = y + s * .092 * sqrt(1. - x * x); if (yb < 0.) return vec4(0.);
    float sp = pow(vn(vec2(an * 3.4 + 9., 1.)), 1.4) * .75 + pow(vn(vec2(an * 5.2 + 3., 4.)), 3.) * .75, H = cr.x * (.34 + .95 * sp) * (1. - .55 * cr.y * vn(vec2(an * 4., 7.)));
    float u = yb / H, w = fwidth(yb) * 1.2; if (u > 1.05) return vec4(0.);
    float st = vn(vec2(an * 5. + yb, yb * 2. - cr.w * 4.)), hole = smoothstep(.40, .50, st + (1. - u) * .9 - cr.y * .55), side = .5 + .5 * x * -s, m = smoothstep(H + w, H - w, yb) * hole * smoothstep(1., .72, cr.y);
    vec3 c = mix(fluid(clamp((s > 0. ? .22 : .05) + .45 * side + .25 * st + .10 * u, 0., .9)), FOAM * .7, smoothstep(.86, .92, u) * .7);
    return vec4(c * m, m * .95); }
  void main(){ vec4 k0 = sheet(-1.), k1 = sheet(1.), cw = vec4(k0.rgb * (1. - k1.a) + k1.rgb, k0.a + k1.a - k0.a * k1.a);
    float d = n > 0 ? field(p) : 1., rr = rad; if (d > .02) { gl_FragColor = cw; return; } float e = .004; vec2 gr = vec2(field(p + vec2(e, 0.)) - d, field(p + vec2(0., e)) - d) / e;
    float in1 = clamp(-d / max(rr, .006), 0., 1.), z = sqrt(1. - (1. - in1) * (1. - in1)); vec3 N = normalize(vec3(gr * (1. - in1), z + .02));
    vec3 c = fluid(clamp(.22 + .72 * dot(N, normalize(vec3(-.55, .65, .5))), 0., 1.)) + FOAM * smoothstep(.93, .985, dot(N, normalize(vec3(-.42, .55, .72)))) * ${f(P.fluid.spec)};
    float m = smoothstep(.003, -.003, d); c *= smoothstep(-.002, -.010, d) * .82 + .18; gl_FragColor = vec4(c * m + cw.rgb * (1. - m), m + cw.a * (1. - m)); }`;

export const smoke = (P, N, SMOKE) => `${smooth(P, N)}${SMOKE.slice(0, SMOKE.indexOf('vec4 smoke('))}${toneGLSL(P, false).replace('vec3 fluid', 'vec3 smk').replace('FOAM', 'SMF')}
  vec4 smoke(vec2 p, float glow){ float d = dens(p); if (d <= 0.) return vec4(0.); float l = d - dens(p + vec2(-.075, .085));
    float A = smoothstep(.03, .16, d) * .42 + smoothstep(.28, .28 + ${f(P.fluid.soft * 2.5)}, d) * .34; vec3 c = smk(clamp(.10 + .42 * d + 1.1 * l + .10 * glow, 0., .74)); return vec4(c * A, A); }`;

export const glow = (P, N, SM, gx, gy) => `${smoke(P, N, SM)}
  uniform float glow, flash, c, a, splashL; uniform vec3 ctr; uniform vec4 mo[64]; uniform int nm; varying vec2 p;
  void main(){ vec2 q = p - ctr.xy; float s = sin(-ctr.z), k = cos(ctr.z); q = mat2(k, s, -s, k) * q;
    vec2 b = abs(q + vec2(0., .12)) - vec2(.40, .62); float d = length(max(b, 0.)) + min(max(b.x, b.y), 0.) - .2, dd = max(d, 0.);
    vec3 G0 = ${vec(P.fluid.tones[1], false)}, G1 = ${vec(P.fluid.tones[3], false)}, W = ${vec(P.fluid.foam, false)};
    float r = length(q * vec2(1., .82)), th = atan(q.y, q.x), fade = smoothstep(2.25, 1.1, length(p / vec2(${f(gx)}, ${f(gy)})) * 2.25);
    vec3 L = (G0 * exp(-dd * 1.35) * 1.35 + G1 * exp(-dd * 4.2) * .55) * glow * ${f(P.glow.light)};
    float ry = 0.; for (int i = 0; i < 2; i++) { float f = float(i); vec2 u2 = vec2(cos(th + f), sin(th + f)) * (1.5 + 1.2 * f); ry += pow(.5 * vn(u2 * 2. + vec2(f * 9., t * .6)) + .5 * vn(u2 * 2.6 - vec2(t * .5, f * 5.)), 3.) * 1.6; }
    L += mix(G0, G1, .55) * ry * exp(-dd * 1.15) * smoothstep(0., .5, d + .3) * (glow * 1.15 + flash * 1.6) * ${f(P.glow.rays)};
    if (c > 0.) { vec2 v = q - vec2(0., .60); float e = length(v * vec2(1., 1.7)), rr = .62 + 2.6 * (1. - exp(-c * 3.4)), w = .05 + .32 * c;
      L += (G1 * exp(-pow((e - rr) / w, 2.)) * exp(-c * 6.5) * .9 + G1 * exp(-r * r * 1.5) * flash * .8) * ${f(P.glow.ring)}; }
    if (a > 0.) { vec2 v = q - vec2(0., .55); L += (G1 * exp(-pow((length(v) - .55 - 2.4 * a) / (.06 + .5 * a), 2.)) * exp(-a * 9.) * .8 + G1 * exp(-dot(v, v) * 2.4) * splashL * .9) * ${f(P.glow.ring)}; }
    vec4 S = smoke(p, glow + splashL); vec3 C = S.rgb; float A = S.a; C += L * (1. - A * .55) * fade;
    for (int i = 0; i < 64; i++) { if (i >= nm) break; vec2 v = p - mo[i].xy; float e = dot(v, v) / (mo[i].z * mo[i].z); if (e < 60.) C += (W * exp(-e * 1.6) + G1 * exp(-e * .16) * .15) * mo[i].w * .75; }
    C += (h21(gl_FragCoord.xy + t) - .5) * .0016 * step(.0005, max(C.r, max(C.g, C.b)));
    gl_FragColor = vec4(max(C, 0.), A); }`;
