// Wiązka światła i rozbłysk trafienia. Wynik = sama jasność (kanał R, pierwiastek z HDR/4); barwę nadaje pack.py.
import * as THREE from 'three';

const FRAMES = 6, TAU = Math.PI * 2;
const VERT = 'varying vec2 u; void main(){ u = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }';
const LIB = `
varying vec2 u; uniform float t;
float h(vec3 p){ return fract(sin(dot(p, vec3(127.1,311.7,74.7)))*43758.5453); }
// szum 3D; x (oś wiązki) powtarza się co q komórek
float n(vec3 p, float q){ vec3 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); float a=mod(i.x,q), b=mod(i.x+1.,q);
  vec4 l=vec4(h(vec3(a,i.yz)),h(vec3(b,i.yz)),h(vec3(a,i.y+1.,i.z)),h(vec3(b,i.y+1.,i.z)));
  vec4 r=vec4(h(vec3(a,i.y,i.z+1.)),h(vec3(b,i.y,i.z+1.)),h(vec3(a,i.yz+1.)),h(vec3(b,i.yz+1.)));
  vec4 m=mix(l,r,f.z); return mix(mix(m.x,m.y,f.x),mix(m.z,m.w,f.x),f.y); }`;

// Marsz promienia przez walec światła: rdzeń, trzy skręcone promienie z soczewek, mgła świetlna.
// Przesunięcie każdego szumu w pętli = pełny jego okres, więc taśma jest ciągła w x i w czasie.
const BEAM = LIB + `
void main(){ float x=u.x, y=(u.y-.5)*2.; float s=0.;
  for(int k=0;k<40;k++){ float z=(float(k)+.5)/20.-1.; float r=length(vec2(y,z));
    float a=n(vec3(x*12.-t*4., y*2.6+9., z*2.6), 4.);
    float b=n(vec3(x*30.-t*10., y*7.+3., z*5.), 10.);
    float core=.115+.05*(a-.5)+.03*sin(${TAU}*(2.*x-t));
    s+=smoothstep(core+.05,core-.05,r)*.5;
    for(int j=0;j<3;j++){ float f=${TAU}*(x*(j==2?1.:2.)-t*(j==1?2.:1.)+float(j)/3.);
      vec2 c=vec2(cos(f),sin(f))*(.36+.07*float(j)); vec2 d=vec2(y,z)-c;
      s+=exp(-dot(d,d)/.0042)*.42*(.55+.45*c.y/.4)*smoothstep(.2,.65,b+.25*a); }
    s+=exp(-r*r/.05)*.05*(.5+a); s+=exp(-r*r/(.10+.22*a))*.016*(.35+1.3*b);
  }
  gl_FragColor=vec4(sqrt(clamp(s*smoothstep(1.,.8,abs(y))/4.,0.,1.)),0.,0.,1.); }`;

const HIT = LIB + `
void main(){ vec2 p=(u-.5)*2.; float r=length(p), a=atan(p.y,p.x)/${TAU}+.5; float s=0.;
  float w=n(vec3(a*14., r*2.-0., 3.+sin(${TAU}*t)), 14.), v=n(vec3(a*22., 7.+cos(${TAU}*t), sin(${TAU}*t)), 22.);
  float beat=.5+.5*cos(${TAU}*t);
  s+=smoothstep(.19+.05*beat+.10*(w-.5),.09,r)*3.6;
  s+=exp(-r*r/.07)*(.9+.4*beat);
  s+=exp(-r*r/.24)*.42*smoothstep(.25,.8,v);
  for(int k=0;k<2;k++){ float e=fract(t+float(k)*.5); float R=.24+.62*e;   // rozchodzące się pierścienie
    s+=exp(-pow((r-R)/.035,2.))*.75*(1.-e)*smoothstep(.35,.6,v+.15*(1.-e)); }
  gl_FragColor=vec4(sqrt(clamp(s*smoothstep(1.,.82,r)/4.,0.,1.)),0.,0.,1.); }`;

const rng = (s) => () => ((s = Math.imul(s ^ (s >>> 15), 2246822519) + 0x9e3779b9 | 0) >>> 0) / 2 ** 32;
const glow = (v) => new THREE.Color(Math.sqrt(v / 4), 0, 0);
const add = (v) => new THREE.MeshBasicMaterial({ color: glow(v), blending: THREE.AdditiveBlending, depthTest: false, transparent: true });

export function make() {
  THREE.ColorManagement.enabled = false;
  const gl = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  const quad = (w, h, frag) => {
    const m = new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: frag, uniforms: { t: { value: 0 } }, depthTest: false });
    return new THREE.Mesh(new THREE.PlaneGeometry(w, h), m);
  };
  const cam = (w, h) => { const c = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, -500, 500); return c; };

  // wiązka: 256×48 jednostek (= px gry); pyłki to ośmiościany dryfujące z prądem, gasną i rodzą się w pętli
  const beam = new THREE.Scene(), bq = quad(256, 48, BEAM); beam.add(bq);
  const r1 = rng(41), motes = [];
  for (let i = 0; i < 16; i++) {
    const m = new THREE.Mesh(new THREE.OctahedronGeometry(1), add(1.6));
    const a = r1() * TAU, d = 9 + r1() * 9;
    m.userData = { x: (i + r1()) * 16, y: Math.cos(a) * d * (r1() < .5 ? -1 : 1), z: Math.sin(a) * d, p: r1(), s: 1.5 + r1() * 1.4, v: 26 + r1() * 26 };
    motes.push(m); beam.add(m);
    const g = m.clone(); g.userData = { ...m.userData, wrap: true }; motes.push(g); beam.add(g);
  }
  // trafienie: 64×64; kolce światła (stożki w 3D) i odłamki lecące na boki
  const hit = new THREE.Scene(), hq = quad(64, 64, HIT); hit.add(hq);
  const r2 = rng(7), spikes = [], shards = [];
  for (let i = 0; i < 9; i++) {
    const g = new THREE.ConeGeometry(1, 1, 6); g.translate(0, .5, 0);
    const m = new THREE.Mesh(g, add(2.4));
    m.userData = { a: (i + r2() * .6) / 9 * TAU, tilt: r2() * .6, p: r2(), l: 24 + r2() * 9, w: 2 + r2() * 1.2 };
    spikes.push(m); hit.add(m);
  }
  for (let i = 0; i < 14; i++) {
    const m = new THREE.Mesh(new THREE.OctahedronGeometry(1), add(2));
    m.userData = { a: r2() * TAU, p: i / 14, s: 1.7 + r2() * 1.2 }; shards.push(m); hit.add(m);
  }

  const shot = (sc, w, h) => { const S = 6 / 2; gl.setSize(w * S, h * S, false); gl.render(sc, cam(w, h)); return gl.domElement.toDataURL('image/png'); };
  return { frames: FRAMES, render(f) {
    const t = f / FRAMES;
    bq.material.uniforms.t.value = hq.material.uniforms.t.value = t;
    for (const m of motes) {
      const o = m.userData, e = (t + o.p) % 1;
      let x = o.x + o.v * e; x = ((x % 256) + 256) % 256; if (o.wrap) x += x < 128 ? 256 : -256;
      m.position.set(x - 128, o.y * (1 + .15 * e), o.z); m.scale.setScalar(Math.max(.01, o.s * Math.sin(Math.PI * e)));
      m.rotation.set(e * 3, e * 2, 0);
    }
    for (const m of spikes) {
      const o = m.userData, k = .55 + .45 * Math.cos(TAU * (t + o.p));
      m.rotation.set(o.tilt, 0, o.a, 'ZXY'); m.scale.set(o.w, o.l * k, o.w);
    }
    for (const m of shards) {
      const o = m.userData, e = (t + o.p) % 1, d = 9 + 21 * Math.sqrt(e);
      m.position.set(Math.cos(o.a) * d, Math.sin(o.a) * d + 3 * e * e, 0); m.scale.setScalar(Math.max(.01, o.s * (1 - e * e)));
    }
    return { beam: shot(beam, 256, 48), hit: shot(hit, 64, 64) };
  } };
}
