// Zwój-druk (z banner_scroll). Jednostka = 2 px grafiki, środek płótna = (0,0). Dwa pionowe, TELESKOPOWE wałki
// z rolkami papieru; arkusz druku wkleja pack.py (papier UNDEVIL INC.).
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 6, TILT = 10 * Math.PI / 180;
const MATS = ['sheet', 'roll', 'brass', 'iron', 'wax', 'wax_in', 'ribbon', 'brass_d'];
const L = (a, b, t) => a + (b - a) * t;
const re = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
re.outputColorSpace = T.LinearSRGBColorSpace; re.setClearColor(0, 0);

function build(f) {
  const sc = new T.Scene(), g = new T.Group(), ms = []; sc.add(g); g.rotation.x = TILT;
  let part = 0;
  const add = (geo, mat, x, y, z, r) => {
    const m = new T.Mesh(geo); m.position.set(x, y, z); if (r) m.rotation.set(...r);
    m.userData = { mat: MATS.indexOf(mat) + 1, part: ++part }; g.add(m); ms.push(m); return m;
  };
  const cyl = (r, h, mat, x, y, z = 0, rot = 0, top) => add(new T.CylinderGeometry(top ?? r, r, h, 40), mat, x, y, z, [0, rot, 0]);
  const gear = (R, n, h, mat, x, y, rot) => {
    const s = new T.Shape();
    for (let i = 0; i < n; i++) for (const [q, r] of [[-.9, .84], [-.5, 1], [.5, 1], [.9, .84]]) {
      const a = (i + q / 2) / n * 2 * Math.PI, p = [Math.cos(a) * R * r, Math.sin(a) * R * r];
      i || q > -.9 ? s.lineTo(...p) : s.moveTo(...p);
    }
    const ge = new T.ExtrudeGeometry(s, { depth: h, bevelEnabled: false }); ge.translate(0, 0, -h / 2); ge.rotateX(Math.PI / 2);
    return add(ge, mat, x, y, 0, [0, rot, 0]);
  };
  const { X, s, frac, rot } = f, hp = L(66, 18.5, s);          // połowa wysokości papieru
  const cap = L(25, 15, s), r0 = L(13, 9, s), r1 = L(21, 14, s), R = Math.sqrt(r0 * r0 + (r1 * r1 - r0 * r0) * frac);
  for (const d of [-1, 1]) {
    const x = d * X, a = rot + (d > 0 ? .3 : 0);
    cyl(R, 2 * hp, 'roll', x, 0, 0, a);
    for (const v of [1, -1]) {                                // góra i dół
      cyl(R + L(1.6, 1, s), L(5, 3, s), 'brass', x, v * hp * L(.62, .58, s));                 // obejma na rolce
      for (const e of [-.55, .35]) add(new T.SphereGeometry(L(1.5, .8, s), 10, 8), 'iron', x + Math.sin(e) * (R + 2), v * hp * L(.62, .58, s), Math.cos(e) * (R + 2));
      cyl(cap, L(3.5, 1.6, s), 'iron', x, v * (hp + L(2, 1, s)));
      gear(cap - L(1, 0, s), L(16, 12, s) | 0, L(4.5, 2.6, s), 'brass', x, v * (hp + L(6, 3, s)), a);
      cyl(L(13, 7, s), L(5, 1.2, s), 'brass_d', x, v * (hp + L(10.5, 4.8, s)));
      if (s < .9) {
        cyl(L(9, 6, s), L(4, 1, s), 'iron', x, v * (hp + L(14.5, 5, s)));
        if (v > 0) for (const e of [-1, 1]) {                  // rogi na szczycie
          const c = new T.CatmullRomCurve3([[3, 0], [11, 1], [15, 5], [14, 10]].map((p) => new T.Vector3(e * p[0], p[1], 0))), k = 1 - s;
          for (let i = 0; i <= 26; i++) { const p = c.getPoint(i / 26); add(new T.SphereGeometry((3.1 - i * .1) * k + .2, 10, 8), 'brass', x + p.x * k, hp + L(14, 5, s) + p.y * k, 4); part--; }
          part++;
        } else cyl(5 * (1 - s) + 1, 4 * (1 - s), 'brass', x, v * (hp + L(17.5, 6, s)));
      }
    }
  }
  const wax = f.wax;
  if (wax) {
    const wob = (r, h, a0, a1) => {
      const sh = new T.Shape(), n = 40;
      for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n, q = r * (1 + .07 * Math.sin(a * 5 + 1) + .05 * Math.sin(a * 3)); sh[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
      return new T.ExtrudeGeometry(sh, { depth: h, bevelEnabled: true, bevelSize: 1, bevelThickness: 1, bevelSegments: 2 });
    };
    const rib = (x, r) => { const q = new T.Shape(); [[-3.5, 0], [3.5, 0], [3.5, -22], [0, -18.5], [-3.5, -22]].forEach((p, i) => q[i ? 'lineTo' : 'moveTo'](...p)); add(new T.ShapeGeometry(q), 'ribbon', x, -65, 21, [0, 0, r]); };
    if (wax === 1) { rib(-4, -.22); rib(4, .22); add(wob(14, 2, 0, 2 * Math.PI), 'wax', 0, -65, 22); add(wob(9.5, 1, 0, 2 * Math.PI), 'wax_in', 0, -65, 25); }
    else for (const d of [-1, 1]) {                            // lak pęka i odpada: br 0→1
      const b = f.br, m = add(wob(13.5, 2, d < 0 ? 1.7 : -1.4, d < 0 ? 4.7 : 1.5), 'wax', d * (2 + b * 16), -65 + b * 6 - b * b * 26, 24, [0, 0, -d * (.1 + b * .9)]);
      m.scale.setScalar(1 - b * .35);
    }
  }
  const k = new T.DirectionalLight(0xffffff, 2.1); k.position.set(-.75, .8, 1); sc.add(k, new T.AmbientLight(0xffffff, .5));
  return { sc, ms };
}
window.api = {
  render(f) {
    const { sc, ms } = build(f), [w, h] = f.size, cam = new T.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 600); cam.position.z = 300;
    re.setSize(w * S, h * S, false); const out = {};
    for (const p of ['id', 'lit']) {
      for (const m of ms) m.material = p === 'id' ? new T.MeshBasicMaterial({ color: new T.Color(m.userData.mat / 255, m.userData.part / 255, 0), side: 2 })
        : new T.MeshLambertMaterial({ color: 0xffffff, side: 2, flatShading: MATS[m.userData.mat - 1] === 'brass' && m.geometry.type === 'ExtrudeGeometry' });
      re.render(sc, cam); out[p] = re.domElement.toDataURL();
    }
    return out;
  },
};
window.ready = true;
