// Głowa w kapturze z przodu (łuk nad bębnami) – siatki z powierzchni parametrycznych, 1 jednostka = 1 px panelu,
// (0,0) = środek dawnej czaszki (260,121). Kadr 200×160 px panelu (W, H) renderowany ×SS, potem pack.py zmniejsza do ×2.
// Warstwy: hood_base (tkanina w zimnym świetle), hood_mask (sylwetka), hood_void (otwór: pustka z podszewką),
// hood_inner (światło z pustki na podszewce i rąbku), hood_edge (kontra zza pleców). Lampki: lamp_off (wspólna), lamp_<white|red|green>_on.
import * as THREE from 'three';

const W = 200, H = 160, SS = 8, CY = 1;  // środek kadru: panel (260,120)
export const LAYERS = ['hood_base', 'hood_mask', 'hood_void', 'hood_inner', 'hood_edge',
  'lamp_off', 'lamp_white_on', 'lamp_red_on', 'lamp_green_on'];
const { sin, cos, PI, abs, pow, exp, max, min, sqrt } = Math;
const mix = (a, b, t) => a + (b - a) * t;
const clamp = (x, a = 0, b = 1) => min(b, max(a, x));
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const bump = (x, c, w) => exp(-((x - c) * (x - c)) / (w * w));
// gładki szum 2D
const hash = (x, y) => { const s = sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };
const noise = (x, y) => {
  const i = Math.floor(x), j = Math.floor(y), u = smooth(0, 1, x - i), v = smooth(0, 1, y - j);
  return mix(mix(hash(i, j), hash(i + 1, j), u), mix(hash(i, j + 1), hash(i + 1, j + 1), u), v) * 2 - 1;
};

// --- kształt ---
// f = kąt od czubka (−π…π, prawo dodatnie); oba łuki są gotyckie – ostre u góry, bez okrągłego „kołnierza”
function arch(f, w, top, bot, sharp, chin) {
  const a = abs(f), sg = f < 0 ? -1 : 1, h = PI / 2;
  if (a <= h) return [sg * w * pow(sin(a), 0.92), top * (1 - pow(a / h, sharp))];
  const q = (a - h) / h;
  return [sg * w * pow(max(0, cos(q * h)), chin), -bot * pow(q, 1.25)];
}
function rim(f) {
  const [x, y] = arch(f, 30, 37, 50, 1.36, 0.72);
  return [x + 0.7 * sin(y * 0.13 + 1), y - 3];
}
function outer(f) {
  const [x, y] = arch(f, 50, 61, 66, 1.28, 0.42);
  return [x + 1.1 * noise(y * 0.09, f < 0 ? 2 : 11) - 2.2 * smooth(30, 60, y), y - 2];
}
const ridge = (x, p) => pow(1 - abs(sin(x)), p);  // ostra zagniatka, szeroki grzbiet między nimi
function shell(f, v) {
  const [rx, ry] = rim(f), [ox, oy] = outer(f);
  const k = pow(sin(v * PI / 2), 0.95);
  const x = mix(rx, ox, k), y = mix(ry, oy, k);
  let z = 36 * pow(max(0, 1 - pow(v, 2.0)), 0.62) - 8;
  z -= 6 * exp(-v * 22);  // rąbek zawija się do środka
  z += 1.5 * bump(v, 0.07, 0.045);
  // fałdy biegną od czubka w dół: kąt widzenia z czubka
  const psi = Math.atan2(x, 70 - y), w = smooth(0.06, 0.4, v) * (1.25 - v) * smooth(58, 25, y);
  const wob = 0.5 * noise(y * 0.045 + 3, x > 0 ? 4 : 8);
  z -= 7.5 * w * ridge(psi * 7.5 + wob * 1.6 + (x > 0 ? 0.5 : 0.1), 3);
  z -= 3.2 * w * ridge(psi * 15 + wob * 3 + 1.1, 4);
  // poprzeczne ugięcia przy policzkach i załamanie pod czubkiem
  z -= 3.0 * smooth(0.2, 0.7, v) * ridge(y * 0.085 + abs(x) * 0.05 + (x > 0 ? 0.6 : 1.7) + wob, 5) * smooth(40, 10, y);
  z += (1.0 * noise(x * 0.09, y * 0.07 + 5) + 0.35 * noise(x * 0.25, y * 0.2)) * smooth(0, 0.3, v);
  return [x, y, z];
}
function lining(f, v) {
  const [rx, ry] = rim(f);
  const k = 1.015 - 0.66 * pow(v, 1.4);
  const d = 1.4 * sin(f * 8 + 2 * v + noise(f * 2, 3)) * v * (1 - v);
  return [rx * k, ry * k + 2 * v, 20 - 60 * v + d];
}
// kołnierz płaszcza: górna krawędź zwisa łukiem pod brodą, fałdy powtarzają ten łuk i opadają na barki
function mantle(s, t) {
  const as = abs(s), sg = s < 0 ? -1 : 1;
  const wd = mix(45, 100, pow(t, 0.55));
  const x = s * wd + 1.5 * noise(t * 4, sg * 3);
  const top = -39 + 20 * pow(as, 1.7) + 1.5 * s;
  const bottom = -100 + 2 * as;
  const y = mix(top, bottom, t) - 9 * sin(t * PI) * pow(as, 3) + 0.8 * noise(s * 3 + 2, t * 2);
  let z = 38 * pow(max(0, 1 - pow(as, 2.6)), 0.55) * (1 - 0.1 * t) - 4 + 12 * t;
  z -= 9 * exp(-t * 34);  // zawinięta krawędź kołnierza
  const cw = 1 - 0.45 * pow(as, 2);
  const swag = t * 10 + 1.5 * noise(s * 1.5 + 5, t * 3) + 1.6 * s - 1.3 * as * as;
  z -= 7.5 * cw * smooth(0.02, 0.12, t) * ridge(swag, 2.6);
  z -= 4.0 * smooth(0.3, 0.85, as) * smooth(0.05, 0.3, t) * ridge(s * 9 - sg * t * 3.4 + 1.1 * noise(t * 3, s * 2), 3);
  z += 0.7 * noise(s * 8, t * 7) + 0.3 * noise(s * 22, t * 18);
  return [x, y, z];
}
function surface(fn, nu, nv, u0, u1) {
  const p = [], ix = [];
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) p.push(...fn(mix(u0, u1, i / nu), j / nv));
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
    const a = j * (nu + 1) + i, b = a + 1, c = a + nu + 1, d = c + 1;
    ix.push(a, b, c, b, d, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3));
  g.setIndex(ix); g.computeVertexNormals();
  return g;
}

const gl = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
gl.shadowMap.enabled = true; gl.shadowMap.type = THREE.PCFShadowMap;
gl.toneMapping = THREE.NoToneMapping;

function weave() {  // delikatny splot tkaniny w mapie wypukłości
  const c = document.createElement('canvas'); c.width = c.height = 128;
  const g = c.getContext('2d'), d = g.createImageData(128, 128);
  for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) {
    const v = 120 + 40 * sin(x * PI / 2) * sin(y * PI / 2) + 60 * hash(x, y);
    d.data.set([v, v, v, 255], (y * 128 + x) * 4);
  }
  g.putImageData(d, 0, 0);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}

function hoodScene(kind) {
  const sc = new THREE.Scene();
  const base = kind === 'hood_base', inner = kind === 'hood_inner', edge = kind === 'hood_edge';
  const flat = kind === 'hood_mask' || kind === 'hood_void';
  const cloth = (c, void_ = false) => flat ? new THREE.MeshBasicMaterial({ color: kind === 'hood_mask' || void_ ? 0xffffff : 0, side: 2 })
    : new THREE.MeshPhysicalMaterial({ color: base ? c : 0xb0b0b0, roughness: 0.92, metalness: 0, side: THREE.DoubleSide,
      sheen: base ? 0.55 : 0, sheenRoughness: 0.6, sheenColor: new THREE.Color(0x565570) });
  const add = (g, m) => { const o = new THREE.Mesh(g, m); o.castShadow = o.receiveShadow = true; sc.add(o); return o; };
  add(surface(shell, 420, 120, -PI, PI), cloth(0x2c2b36));
  add(surface(lining, 260, 60, -PI, PI), cloth(0x040305, kind === 'hood_void'));
  const mn = add(surface(mantle, 420, 200, -1, 1), cloth(0x26252f)); mn.position.z = 2;
  // pustka: dysk w głębi otworu
  const face = new THREE.Mesh(new THREE.CircleGeometry(60, 48), new THREE.MeshBasicMaterial({
    color: kind === 'hood_void' || kind === 'hood_mask' ? 0xffffff : 0x000000 }));
  face.scale.set(0.56, 0.72, 1); face.position.set(0, -6, -30); sc.add(face);
  const dir = (c, i, x, y, z, sh = true) => {
    const l = new THREE.DirectionalLight(c, i); l.position.set(x, y, z); l.castShadow = sh;
    const s = l.shadow.camera; s.left = s.bottom = -110; s.right = s.top = 110; s.near = 1; s.far = 500;
    l.shadow.mapSize.set(2048, 2048); l.shadow.bias = -0.0006; l.shadow.normalBias = 0.6; l.shadow.radius = 5; sc.add(l);
  };
  if (base) {
    dir(0xc3c4e0, 4.6, -150, 150, 60);
    dir(0x8f90b4, 1.2, 150, 90, 20);
    dir(0xb8b9d8, 2.2, -150, 60, -70, false);
    dir(0xa6a7c8, 1.6, 150, 80, -80, false);
    sc.add(new THREE.AmbientLight(0x9a9ab8, 0.42));
  } else if (inner) {  // źródło w pustce: oświetla podszewkę, rąbek i fałdy tuż przy otworze
    for (const [x, y, z, i] of [[0, 2, -6, 2600], [0, -12, 6, 900]]) {
      const l = new THREE.PointLight(0xffffff, i, 0, 1.9); l.position.set(x, y, z); sc.add(l);
    }
    const l = new THREE.PointLight(0xffffff, 1700, 0, 1.75); l.position.set(0, -6, 58); sc.add(l);  // wylewa się na przód
  } else if (edge) {
    dir(0xffffff, 4.2, -90, 40, -62, false); dir(0xffffff, 4.2, 90, 40, -62, false); dir(0xffffff, 3.2, 0, 120, -70, false);
  }
  return sc;
}

// lampka: żelazna oprawka + szklana kopułka; barwa szkła w pliku (kod nie zna kolorów)
const GLASS = { off: 0x35343f, white: 0xe4dcdc, red: 0xef1a1a, green: 0x5fb060 };
function lampScene(kind) {
  const c = kind.split('_')[1], on = c !== 'off', hot = GLASS[c], dull = GLASS.off;
  const sc = new THREE.Scene();
  const iron = new THREE.MeshStandardMaterial({ color: 0x6a6878, roughness: 0.42, metalness: 0.75 });
  const ring = new THREE.Mesh(new THREE.TorusGeometry(5.1, 1.15, 24, 64), iron); sc.add(ring);
  const cup = new THREE.Mesh(new THREE.CircleGeometry(5, 48), new THREE.MeshBasicMaterial({ color: 0x050407 })); sc.add(cup);
  const glass = new THREE.MeshPhysicalMaterial({ color: on ? hot : dull, roughness: 0.18, metalness: 0, clearcoat: 1,
    emissive: on ? hot : 0x000000, emissiveIntensity: on ? 0.42 : 0 });
  const dome = new THREE.Mesh(new THREE.SphereGeometry(4.2, 48, 32), glass); dome.scale.z = 0.62; dome.position.z = 0.3; sc.add(dome);
  const l = new THREE.DirectionalLight(0xffffff, on ? 1.4 : 2.2); l.position.set(-5, 9, 8); sc.add(l);
  const k = new THREE.PointLight(0xffffff, 60, 0, 2); k.position.set(-4, 6, 8); sc.add(k);
  sc.add(new THREE.AmbientLight(0xffffff, 0.5));
  if (on) { const p = new THREE.PointLight(hot, 45, 0, 2); p.position.set(0, 0, 6); sc.add(p); }
  return sc;
}

export function render(kind) {
  const lamp = kind.startsWith('lamp_');
  const w = lamp ? 24 : W, h = lamp ? 24 : H, k = lamp ? 24 : SS;
  gl.setPixelRatio(1); gl.setSize(w * k, h * k); gl.setClearColor(0, 0);
  const cy = lamp ? 0 : CY;
  const cam = new THREE.OrthographicCamera(-w / 2, w / 2, cy + h / 2, cy - h / 2, 1, 600); cam.position.z = 300;
  gl.render(lamp ? lampScene(kind) : hoodScene(kind), cam);
  return gl.domElement.toDataURL('image/png');
}
