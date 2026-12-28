// Boss 3 – widmo z zegarem w piersi. Podmalowka: ilustracja autora (matte.py) na jednej wypuklej siatce, gietej kosc
// po kosci (jedna siatka = zadnych zakladek miedzy czesciami), do tego wahadlo, wskazowki i zebatki jako bryly.
// Uklad: px wycinka z matte.py, y w dol; stopy w FEET. Kadr VIEW px * K = klatka (paint.py zmniejsza 2x).
import * as THREE from 'three';

export const STATES = { idle: 12, walk: 16, attack: 10, hit: 4, die: 12 };
const TAU = Math.PI * 2,
  RAD = Math.PI / 180;
const FEET = [870, 1215],
  VIEW = [2048, 1376],
  UP = 1280, // px nad stopami
  K = 0.625;
const CLOCK = [912, 490],
  PIVOT = [912, 635],
  TEX = [1590, 1290];
const sm = (a, b, x) => {
  const t = Math.min(1, Math.max(0, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};
const rot = (p, c, deg, w = 1) => {
  const a = deg * RAD * w,
    x = p[0] - c[0],
    y = p[1] - c[1];
  return [c[0] + x * Math.cos(a) - y * Math.sin(a), c[1] + x * Math.sin(a) + y * Math.cos(a)];
};

// ---------- wagi kosci ----------
function weights(x, y) {
  const lb = y < 950 ? 640 : 640 - (y - 950) * 0.9;
  const rb = y < 760 ? 1125 : 1118 + Math.max(0, y - 900) * 0.62;
  const armL = 1 - sm(lb - 130, lb + 70, x);
  const armR = sm(rb - 45, rb + 75, x);
  return {
    head: sm(330, 235, y) * sm(700, 800, x) * (1 - sm(960, 1040, x)),
    armL,
    foreL: (1 - sm(255, 365, x)) * (1 - sm(845, 905, y)),
    clawL: (1 - sm(90, 250, x)) * (1 - sm(845, 905, y)) * sm(690, 830, y),
    armR,
    foreR: sm(1275, 1365, x) * (1 - sm(1000, 1040, y)),
    clawR: sm(1385, 1500, x) * sm(820, 960, y) * (1 - sm(1000, 1040, y)),
    ragL: armL * sm(780, 1080, y),
    ragR: armR * sm(860, 1090, y),
    hem: (1 - armL) * (1 - armR) * sm(820, 1230, y),
  };
}

// ---------- pozy ----------
const BASE = {
  dx: 0, bob: 0, lean: 0, head: 0, armL: 0, foreL: 0, clawL: 0, armR: 0, foreR: 0, clawR: 0, yaw: 0,
  wave: 10, ph: 0, drift: 0, pend: 0, hand: 0, glow: 0.35, gear: 0, spread: 1, fall: 0, sink: 0, wide: 0, gone: 0,
};
// klucze: [klatka, wartosci]; miedzy nimi gladko
function keys(list, f) {
  let i = 0;
  while (i < list.length - 2 && f >= list[i + 1][0]) i++;
  const [fa, a] = list[i],
    [fb, b] = list[i + 1];
  const t = sm(0, 1, (f - fa) / (fb - fa)),
    o = {};
  for (const k of new Set([...Object.keys(a), ...Object.keys(b)]))
    o[k] = (a[k] ?? BASE[k]) * (1 - t) + (b[k] ?? BASE[k]) * t;
  return o;
}
const POSE = {
  idle(f, n) {
    const p = f / n,
      s = Math.sin(TAU * p);
    return {
      bob: -7 * (0.5 - 0.5 * Math.cos(TAU * p)), lean: 0.8 * s, head: 1.6 * Math.sin(TAU * p - 0.7), yaw: 3 * s,
      armL: 2.4 * Math.sin(TAU * p - 0.5), foreL: 4 * Math.sin(TAU * p - 1.1), clawL: 9 * Math.sin(TAU * p - 1.8),
      armR: -2.4 * Math.sin(TAU * p - 0.8), foreR: -4 * Math.sin(TAU * p - 1.4), clawR: -9 * Math.sin(TAU * p - 2),
      wave: 11, ph: p, pend: 9 * s, hand: s > 0 ? 6 : 0, glow: 0.35 + 0.2 * Math.abs(s) ** 4, gear: p,
    };
  },
  // Marsz: wahadlo wybija krok. Przy kazdym wychyleniu (2 na petle) cielsko opada i zostaje pociagniete w przod.
  walk(f, n) {
    const p = f / n,
      s = Math.sin(TAU * p),
      drop = Math.abs(s) ** 1.7;
    return {
      dx: 16 * Math.sin(2 * TAU * p - 1.1), bob: -34 * (1 - drop), lean: 5.5 + 2.6 * Math.sin(2 * TAU * p - 0.6),
      head: 3 + 4 * Math.sin(2 * TAU * p - 1.6), yaw: 15 * Math.sin(TAU * p - 0.25),
      armL: 4 + 12 * Math.sin(TAU * p - 0.5), foreL: 11 * Math.sin(TAU * p - 1.2), clawL: 20 * Math.sin(TAU * p - 1.9),
      armR: -5 + 12 * Math.sin(TAU * p - 0.5), foreR: 10 * Math.sin(TAU * p - 1.3), clawR: 18 * Math.sin(TAU * p - 2),
      wave: 21, ph: p, drift: -34 + 13 * Math.sin(2 * TAU * p + 0.6), pend: 15 * s,
      hand: s > 0 ? 10 : 0, glow: 0.3 + 0.55 * Math.abs(s) ** 6, gear: p,
    };
  },
  attack(f, n) {
    const o = keys(
      [
        [0, { glow: 0.4 }],
        [3, { dx: -46, bob: -26, lean: -8, head: -9, armR: -62, foreR: -34, clawR: -22, armL: 2, foreL: -4,
          yaw: -16, pend: 19, glow: 0.8, drift: 24, hand: -50 }],
        [4, { dx: -52, bob: -32, lean: -9, head: -11, armR: -74, foreR: -40, clawR: -26, armL: 3, foreL: -6,
          yaw: -18, pend: 21, glow: 1.05, drift: 26, hand: -60 }],
        [5, { dx: 74, bob: 14, lean: 13, head: 10, armR: -18, foreR: -4, clawR: 10, armL: 13, foreL: 14, yaw: 20,
          pend: -22, glow: 1.2, drift: -64, hand: 30 }],
        [6, { dx: 84, bob: 18, lean: 15, head: 13, armR: -6, foreR: 10, clawR: 30, armL: 17, foreL: 20, yaw: 22,
          pend: -18, glow: 0.8, drift: -48, hand: 24 }],
        [10, { glow: 0.4 }],
      ],
      f,
    );
    return { ...o, wave: 16, ph: f / n, gear: f / n };
  },
  hit(f, n) {
    const o = keys(
      [
        [0, { dx: -46, lean: -9, head: -15, armL: -14, armR: 13, foreL: -18, foreR: 18, clawL: -26, clawR: 24, yaw: -12,
          pend: 19, glow: 1, spread: 1.13, hand: 70, drift: 34 }],
        [1, { dx: -58, lean: -11, head: -18, armL: -18, armR: 17, foreL: -24, foreR: 24, clawL: -30, clawR: 28, yaw: -14,
          pend: 15, glow: 0.75, spread: 1.18, hand: 110, drift: 44 }],
        [4, { glow: 0.35 }],
      ],
      f,
    );
    return { ...o, wave: 18, ph: f / n, gear: 0 };
  },
  die(f, n) {
    const o = keys(
      [
        [0, { dx: -24, lean: -8, head: -14, armL: -16, armR: 16, foreL: -20, foreR: 20, pend: 18, glow: 1.1, hand: 60,
          spread: 1.1 }],
        [2, { dx: -20, bob: -30, lean: -5, head: -20, armL: 24, armR: -34, foreL: 10, foreR: -24, clawL: 26, clawR: -26,
          pend: 4, glow: 1.35, hand: -200, spread: 1.2 }],
        [5, { dx: 20, lean: 7, head: 26, armL: -30, armR: 30, foreL: -24, foreR: 26, sink: 0.34, wide: 0.08, pend: -4,
          glow: 0.7, hand: -230, spread: 1.1, fall: 0.6, gone: 0.26 }],
        [7, { dx: 24, lean: 8, head: 34, armL: -38, armR: 38, foreL: -20, foreR: 22, sink: 0.55, wide: 0.16, glow: 0.4,
          hand: -230, fall: 1, gone: 0.48 }],
        [12, { dx: 24, lean: 8, head: 34, armL: -40, armR: 40, foreL: -20, foreR: 22, sink: 0.66, wide: 0.24, glow: 0,
          hand: -230, fall: 1, gone: 1.0 }],
      ],
      f,
    );
    return { ...o, wave: 12, ph: f / n, gear: (f / n) * 0.6 };
  },
};

let P = { ...BASE };
function bend(x, y, z = 0) {
  const w = weights(x, y),
    t = TAU * P.ph;
  let p = [x, y];
  p = rot(p, [110, 730], P.clawL, w.clawL);
  p = rot(p, [325, 655], P.foreL, w.foreL);
  p = rot(p, [1450, 850], P.clawR, w.clawR);
  p = rot(p, [1310, 830], P.foreR, w.foreR);
  p[0] += (P.wave * Math.sin(t - y / 75 + x / 190) + P.drift * 0.8) * (w.ragL + w.ragR);
  p[1] += P.wave * 0.35 * Math.sin(t - x / 90) * (w.ragL + w.ragR);
  p = rot(p, [625, 480], P.armL, w.armL);
  p = rot(p, [1085, 660], P.armR, w.armR);
  p = rot(p, [890, 345], P.head, w.head);
  p[0] += (P.wave * 1.1 * Math.sin(t - y / 85 + x / 120) + P.drift) * w.hem;
  p[1] += P.wave * 0.45 * Math.sin(t + x / 70) * w.hem;
  // zwrot tulowia: wypuklosc przesuwa sie nad tlem
  p[0] += (z * 105 - 40) * Math.sin(P.yaw * RAD) * (1 - w.hem);
  p = rot(p, [870, 1180], P.lean, 1);
  // zapadanie: kaptur i barki spadaja w fald plaszcza
  const h = FEET[1] - p[1];
  if (h > 0) p[1] = FEET[1] - h * (1 - P.sink * (0.55 + 0.45 * sm(0, 500, h)));
  p[0] = 870 + (p[0] - 870) * (1 + P.wide);
  return [p[0] + P.dx * (1 - 0.45 * w.hem), p[1] + P.bob * (1 - 0.8 * w.hem)];
}
const at = (x, y) => {
  const p = bend(x, y, 0.9);
  return [p[0], -p[1]];
};

// ---------- scena ----------
const W = Math.round(VIEW[0] * K),
  H = Math.round(VIEW[1] * K);
const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
renderer.setSize(W, H);
renderer.outputColorSpace = THREE.LinearSRGBColorSpace; // tekstury ida 1:1
renderer.setClearColor(0, 0);
renderer.sortObjects = true;
const cam = new THREE.OrthographicCamera(
  FEET[0] - VIEW[0] / 2, FEET[0] + VIEW[0] / 2, -(FEET[1] - UP), -(FEET[1] - UP + VIEW[1]), -1000, 1000,
);
const scene = new THREE.Scene();
const NOISE = `
float h2(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float s=0.,a=.5;for(int i=0;i<4;i++){s+=a*n2(p);p=p*2.03+7.1;a*=.5;}return s;}`;
const load = (n) =>
  new THREE.TextureLoader().loadAsync(`/tex/${n}.png`).then((t) => {
    t.colorSpace = THREE.NoColorSpace;
    t.generateMipmaps = true;
    t.anisotropy = 8;
    return t;
  });
const [texBody, texPend, texRelief] = await Promise.all(['body', 'pend', 'relief'].map(load));
const reliefAt = await (async () => {
  const c = document.createElement('canvas');
  [c.width, c.height] = TEX;
  const g = c.getContext('2d', { willReadFrequently: true });
  g.drawImage(texRelief.image, 0, 0);
  const d = g.getImageData(0, 0, ...TEX).data;
  return (x, y) => d[(Math.min(TEX[1] - 1, y | 0) * TEX[0] + Math.min(TEX[0] - 1, x | 0)) * 4] / 255;
})();
const U = { glow: { value: 0 }, gone: { value: 0 } };
const paint = (tex, body) =>
  new THREE.ShaderMaterial({
    transparent: true, depthTest: false, depthWrite: false, side: THREE.DoubleSide,
    uniforms: { map: { value: tex }, ...U },
    vertexShader: `attribute vec2 src; varying vec2 vUv, vP;
      void main(){vUv=uv;vP=src;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
    fragmentShader: `uniform sampler2D map;uniform float glow,gone;varying vec2 vUv,vP;${NOISE}
      void main(){vec4 t=texture2D(map,vUv);vec3 c=t.rgb;float b=fbm(vP/46.);
       vec2 a=(vP-vec2(912.,490.))/vec2(230.,210.),d=(vP-vec2(908.,850.))/vec2(210.,250.);
       float k=exp(-dot(a,a)*1.6)+.55*exp(-dot(d,d)*1.5);
       c+=c*vec3(.42,.62,.85)*k*glow*(.75+.7*b)*${body ? '1.' : '.55'};
       // rozpad: dziury od gory, z niebieskim zarem na brzegu
       float g=b*.75+.25*vP.y/1290.-gone*1.12+.14;float keep=gone>0.?smoothstep(-.05,.1,g):1.;
       if(gone>0.)c+=vec3(.25,.5,1.)*(1.-smoothstep(.0,.13,g))*.9;
       c=mix(vec3(dot(c,vec3(.3,.45,.25))),c,.8);gl_FragColor=vec4(min(c*vec3(1.08,1.04,.98),vec3(1.)),t.a*keep);}`,
  });
const NX = 132, NY = 108;
const geo = new THREE.PlaneGeometry(1, 1, NX, NY);
const src = new Float32Array((NX + 1) * (NY + 1) * 2);
const rel = new Float32Array((NX + 1) * (NY + 1));
for (let j = 0, i = 0; j <= NY; j++)
  for (let k = 0; k <= NX; k++, i++) {
    src[i * 2] = (k / NX) * TEX[0];
    src[i * 2 + 1] = (j / NY) * TEX[1];
    rel[i] = reliefAt(src[i * 2], src[i * 2 + 1]);
  }
geo.setAttribute('src', new THREE.BufferAttribute(src, 2));
const body = new THREE.Mesh(geo, paint(texBody, true));
body.frustumCulled = false;
body.renderOrder = 10;
scene.add(body);

// wahadlo: wycinek z ilustracji na osi pod tarcza
const pgeo = new THREE.PlaneGeometry(220, 380, 1, 1);
{
  const c = [904, 795],
    q = pgeo.attributes.position,
    s = new Float32Array(8);
  for (let i = 0; i < 4; i++) {
    const x = c[0] + q.getX(i),
      y = c[1] - q.getY(i);
    pgeo.attributes.uv.setXY(i, x / TEX[0], 1 - y / TEX[1]);
    s.set([x, y], i * 2);
    q.setXY(i, x - PIVOT[0], -(y - PIVOT[1]));
  }
  pgeo.setAttribute('src', new THREE.BufferAttribute(s, 2));
}
const pend = new THREE.Mesh(pgeo, paint(texPend, false));
pend.renderOrder = 12;
scene.add(pend);

// poswiaty i wskazowki
const glowMat = (rgb, pow, hole = 0) =>
  new THREE.ShaderMaterial({
    transparent: true, depthTest: false, depthWrite: false,
    uniforms: { a: { value: 1 } },
    vertexShader: 'varying vec2 v;void main(){v=uv*2.-1.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `uniform float a;varying vec2 v;void main(){float r=length(v);float k=pow(max(0.,1.-r),${pow.toFixed(2)});
      ${hole ? `k=exp(-pow((r-${hole.toFixed(2)})/.07,2.));` : ''}gl_FragColor=vec4(${rgb},k*a);}`,
  });
const disc = (r, m, o) => {
  const d = new THREE.Mesh(new THREE.PlaneGeometry(r * 2, r * 2), m);
  d.renderOrder = o;
  scene.add(d);
  return d;
};
const bobRing = disc(118, glowMat('.56,.70,.96', 2, 0.78), 13);
const back = disc(170, glowMat('.42,.55,.88', 1.6), 11);
const hub = disc(95, glowMat('.52,.68,.96', 2.2), 14);
function hand(len, w) {
  const s = new THREE.Shape();
  s.moveTo(-w, -18);
  s.lineTo(-w * 0.8, len * 0.62);
  s.lineTo(-w * 2.6, len * 0.72);
  s.lineTo(0, len);
  s.lineTo(w * 2.6, len * 0.72);
  s.lineTo(w * 0.8, len * 0.62);
  s.lineTo(w, -18);
  const m = new THREE.Mesh(
    new THREE.ShapeGeometry(s),
    new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(0.66, 0.82, 1), transparent: true, depthTest: false }),
  );
  m.renderOrder = 15;
  scene.add(m);
  return m;
}
const hands = [hand(112, 5), hand(118, 5), hand(104, 6)];
const HAND_A = [2, -118, 80]; // jak na ilustracji: 12, 4 i 9

// zebatki i polamane obrecze wokol postaci
function arcShape(R, teeth, a0, a1, thick) {
  const pos = [],
    v = (r, a) => [r * Math.cos(a), r * Math.sin(a), 0];
  const quad = (r0, r1, a, r2, r3, b) => pos.push(...v(r0, a), ...v(r1, a), ...v(r3, b), ...v(r0, a), ...v(r3, b), ...v(r2, b));
  const d = TAU / teeth,
    n = Math.round((a1 - a0) / d) * 4;
  // zwezajacy sie, ulamany koniec
  const inn = (u) => R - R * thick * Math.sin(Math.PI * (0.06 + 0.9 * u)) ** 0.6;
  for (let i = 0; i < n; i++) {
    const a = a0 + (i * d) / 4,
      b = a + d / 4 + 0.001;
    quad(inn(i / n), R, a, inn((i + 1) / n), R, b);
    if (i % 4 === 1 && i > 4 && i < n - 6 && i % 28 !== 13) quad(R - 1, R * 1.055, a, R - 1, R * 1.05, a + d * 0.45);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  return g;
}
function gearShape(R, teeth, thick = 0.3, spokes = 4) {
  const s = new THREE.Shape(),
    d = TAU / teeth;
  const v = (r, a) => [r * Math.cos(a), r * Math.sin(a)];
  s.moveTo(...v(R, 0));
  for (let i = 0; i < teeth; i++) {
    const a = i * d;
    s.lineTo(...v(R, a + d * 0.42));
    s.lineTo(...v(R * 1.17, a + d * 0.5));
    s.lineTo(...v(R * 1.17, a + d * 0.86));
    s.lineTo(...v(R, a + d * 0.95));
  }
  const ri = R * (1 - thick);
  {
    for (let i = 0; i < spokes; i++) {
      const h = new THREE.Path(),
        a = (i / spokes) * TAU + 0.16,
        b = ((i + 1) / spokes) * TAU - 0.16;
      h.moveTo(...v(ri * 0.36, a + 0.2));
      h.absarc(0, 0, ri, a, b, false);
      h.absarc(0, 0, ri * 0.36, b - 0.2, a + 0.2, true);
      s.holes.push(h);
    }
  }
  return new THREE.ShapeGeometry(s, 20);
}
const gearMat = (seed, a) =>
  new THREE.ShaderMaterial({
    transparent: true, depthTest: false, side: THREE.DoubleSide,
    uniforms: { ...U, ang: { value: 0 }, a: { value: a } },
    vertexShader: `varying vec2 v,w;uniform float ang;void main(){v=position.xy;float c=cos(ang),s=sin(ang);
      w=vec2(c*v.x-s*v.y,s*v.x+c*v.y);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
    fragmentShader: `varying vec2 v,w;uniform float a,gone,glow;${NOISE}void main(){float b=fbm(v/17.+${seed.toFixed(1)});
      float up=smoothstep(-.6,.9,normalize(w+.001).y);
      vec3 c=mix(vec3(.13,.125,.25),vec3(.34,.35,.58),clamp(b*1.1-.18+up*.34,0.,1.));
      c+=vec3(.16,.26,.5)*up*smoothstep(.42,.75,b)*(.6+.5*glow);
      float g=b-gone*1.1+.12;gl_FragColor=vec4(c,a*(gone>0.?smoothstep(-.03,.05,g):1.)*(.8+.4*b));}`,
  });
const GEARS = [
  // x, y, R, zeby, kierunek, od, do, krycie, wzgledem ktorej kosci lekko plynie
  [412, 250, 66, 12, 1], [560, 318, 27, 12, -1], [1160, 440, 36, 12, 1], [1212, 578, 50, 12, -1],
  [1392, 372, 52, 12, 1], [640, 860, 42, 12, -1], [1225, 905, 30, 12, 1], [286, 398, 24, 12, -1],
  [868, 322, 258, 44, 0, 2.2, 3.7, 0.95], [868, 322, 246, 44, 0, -0.75, 0.85, 0.95], [868, 322, 262, 60, 0, 1.15, 2.5, 0.75],
  [1262, 420, 176, 36, 0, -1.35, 1.2, 0.7],
].map(([x, y, R, teeth, dir, a0, a1, al], i) => {
  const m = new THREE.Mesh(
    dir ? gearShape(R, teeth) : arcShape(R, teeth, a0, a1, i === 10 ? 0.05 : 0.22),
    gearMat(i * 3.7, al ?? 0.95),
  );
  m.renderOrder = i % 3;
  scene.add(m);
  return { m, x, y, R, dir, i };
});

function shot(state, f) {
  P = { ...BASE, ...POSE[state](f, STATES[state]) };
  U.glow.value = P.glow;
  U.gone.value = P.gone;
  const q = geo.attributes.position;
  for (let i = 0; i < rel.length; i++) {
    const p = bend(src[i * 2], src[i * 2 + 1], rel[i]);
    q.setXYZ(i, p[0], -p[1], 0);
  }
  q.needsUpdate = true;
  const c = at(...CLOCK),
    piv = at(...PIVOT),
    vis = 1 - sm(0.25, 0.6, P.gone),
    tilt = -P.lean * RAD,
    sy = 1 - 0.8 * P.sink;
  pend.position.set(piv[0], piv[1], 0);
  pend.rotation.z = tilt + P.pend * RAD;
  pend.scale.y = sy;
  const bl = 215 * sy,
    bp = [piv[0] + Math.sin(tilt + P.pend * RAD) * bl, piv[1] - Math.cos(tilt + P.pend * RAD) * bl];
  bobRing.position.set(...bp, 0);
  bobRing.scale.y = sy;
  bobRing.material.uniforms.a.value = Math.min(0.95, 0.4 + 0.4 * P.glow) * vis;
  back.position.set(bp[0] * 0.5 + piv[0] * 0.5, bp[1] - 10, 0);
  back.scale.y = sy;
  back.material.uniforms.a.value = Math.min(0.8, 0.16 + 0.28 * P.glow) * vis;
  hub.position.set(...c, 0);
  hub.material.uniforms.a.value = Math.min(1, 0.25 + 0.4 * P.glow) * vis;
  hands.forEach((h, i) => {
    h.position.set(...c, 0);
    h.rotation.z = HAND_A[i] * RAD + tilt - P.hand * RAD * [1, 0.35, 0.12][i];
    h.scale.y = sy;
    h.material.opacity = vis;
  });
  const t = TAU * P.ph;
  for (const g of GEARS) {
    const lag = bend(870, 520),
      rx = 870 + (g.x - 870) * P.spread + (lag[0] - 870) * (g.dir ? 0.45 : 0.75) + 6 * Math.sin(t + g.i);
    let y = 480 + (g.y - 480) * P.spread + P.bob * 0.6 + 8 * Math.cos(t + g.i * 1.7);
    const floor = FEET[1] - (g.dir ? g.R : g.R * 0.3) - 6 * (g.i % 3),
      fall = Math.min(1, Math.max(0, P.fall * 1.5 - (g.i % 4) * 0.14)) ** 2;
    y += (floor - y) * fall;
    g.m.position.set(rx, -y, 0);
    const a = g.dir ? g.dir * P.gear * TAU * 0.25 + fall * 1.4 * g.dir : 0.07 * Math.sin(t + g.i) + tilt * 0.6 - fall * 0.5;
    g.m.rotation.z = a;
    g.m.material.uniforms.ang.value = a;
  }
  renderer.render(scene, cam);
  return renderer.domElement.toDataURL('image/png');
}
window.api = { STATES, shot };
