// Automat w bonusie, wariant A „cewki Tesli”. 1 jednostka = 1 px panelu (519×1080), y panelu rośnie w dół -> Y() odwraca.
// Bryły: dwie cewki w miejscu iglic, elektroda w łuku, osprzęt na blokach słupów, przewody z izolatorami, wsporniki zegara.
// Przebiegi: id (materiał), lit (szare światło z lewej-góry), volt (światło samych łuków), bolt (łuki).
import * as THREE from 'three';

const W = 519, H = 1080, S = 4, Y = (y) => H - y;
export const MORPH = 14, IDLE = 8, FRONT = 4, KNOB = 8;
const CX = [84, 435], BALL = [259, 120];
const ease = (f, a, b) => { const t = Math.min(1, Math.max(0, (f - a) / (b - a))); return t * t * (3 - 2 * t); };
const back = (f, a, b) => { const t = Math.min(1, Math.max(0, (f - a) / (b - a))) - 1; return 1 + 2.3 * t * t * t + 1.3 * t * t; };

function rng(s) { return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; }

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.outputColorSpace = THREE.LinearSRGBColorSpace; gl.shadowMap.enabled = true; gl.localClippingEnabled = true;
  gl.setSize(W * S, H * S, false);
  const names = [null];
  const matId = (n) => { let i = names.indexOf(n); if (i < 0) { names.push(n); i = names.length - 1; } return i; };

  function build(p) {
    const sc = new THREE.Scene();
    let clip = null, to = sc;
    const add = (geo, mat, x = 0, y = 0, z = 0) => {
      const m = new THREE.Mesh(geo, null); m.position.set(x, y, z); m.userData = { id: matId(mat), clip };
      m.castShadow = m.receiveShadow = true; to.add(m); return m;
    };
    // profil toczony: [promień, y] od dołu
    const lathe = (pts, mat, x, y, z) => add(new THREE.LatheGeometry(pts.map(([r, h]) => new THREE.Vector2(r, h)), 48), mat, x, y, z);
    const cyl = (r, h, mat, x, y, z) => lathe([[0, 0], [r - 1, 0], [r, 1], [r, h - 1], [r - 1, h], [0, h]], mat, x, y, z);
    // izolator: klosze jeden na drugim, spadziste u góry, podcięte od dołu
    const insul = (n, step, R, r, mat, x, y, z) => {
      const q = [[0, 0]];
      for (let k = 0; k < n; k++) q.push([r, k * step], [r, k * step + step * .22], [R - 1, k * step + step * .2], [R, k * step + step * .38], [R * .8, k * step + step * .62], [r + 1, k * step + step * .86], [r, k * step + step]);
      q.push([0, n * step]); return lathe(q, mat, x, y, z);
    };
    const ball = (r, mat, x, y, z) => add(new THREE.SphereGeometry(r, 32, 24), mat, x, y, z);
    const wheel = (x, y, z, R, rot, sc1 = 1) => {
      const old = to, g = new THREE.Group(); g.position.set(x, y, z); g.rotation.z = rot; g.scale.setScalar(Math.max(.001, sc1)); old.add(g); to = g;
      add(new THREE.TorusGeometry(R, R * .2, 12, 40), 'red');
      for (let k = 0; k < 4; k++) { const a = k * Math.PI / 2; const m = add(new THREE.BoxGeometry(R, R * .3, 2.4), 'red', Math.cos(a) * R / 2, Math.sin(a) * R / 2); m.rotation.z = a; }
      ball(R * .33, 'steel', 0, 0, 2); to = old;
    };
    const box = (x0, y0, x1, y1, z, d, mat, b = 1.4) => {
      const s = new THREE.Shape(), Y0 = Y(y1), Y1 = Y(y0); s.moveTo(x0 + b, Y0 + b); s.lineTo(x1 - b, Y0 + b); s.lineTo(x1 - b, Y1 - b); s.lineTo(x0 + b, Y1 - b);
      return add(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 1 }), mat, 0, 0, z);
    };
    const pipe = (pts, r, mat, z) => {
      const c = new THREE.CurvePath();
      const v = pts.map(([x, y]) => new THREE.Vector3(x, Y(y), z));
      let a = v[0];
      for (let k = 1; k < v.length; k++) {
        if (k === v.length - 1) { c.add(new THREE.LineCurve3(a, v[k])); break; }
        const R = 13, p0 = v[k].clone().add(a.clone().sub(v[k]).setLength(R)), p1 = v[k].clone().add(v[k + 1].clone().sub(v[k]).setLength(R));
        c.add(new THREE.LineCurve3(a, p0)); c.add(new THREE.QuadraticBezierCurve3(p0, v[k], p1)); a = p1;
      }
      add(new THREE.TubeGeometry(c, 160, r, 18), mat);
    };

    // --- cewki: wyjeżdżają zza bloków słupów (przycięte na y 152) ---
    CX.forEach((x, s) => {
      const g = new THREE.Group(); g.position.y = -(1 - p.coil) * 134; sc.add(g); to = g;
      clip = Y(152);
      cyl(31, 9, 'steel', x, Y(153), 0);
      for (const d of [-22, -11, 0, 11, 22]) ball(1.8, 'steel', x + d, Y(148.5), Math.sqrt(31 * 31 - d * d) + .4);
      insul(3, 10, 28, 14, 'ceram', x, Y(144), 0);
      cyl(21, 5, 'steel', x, Y(114), 0);
      const w = [[0, 0]]; for (let k = 0; k < 10; k++) w.push([15, k * 4], [17.6, k * 4 + 1.3], [17.6, k * 4 + 2.7], [15, k * 4 + 4]); w.push([0, 40]);
      lathe(w, 'wire', x, Y(109), 0);
      cyl(20, 5, 'steel', x, Y(71), 0);
      const t = add(new THREE.TorusGeometry(26, 11, 24, 64), 'steel', x, Y(56), 0); t.rotation.x = Math.PI / 2;
      cyl(18, 7, 'steel', x, Y(52), 0);
      ball(9, 'steel', x, Y(46), 0).scale.y = .7;
      cyl(3, 14, 'steel', x, Y(42), 0); ball(5, 'steel', x, Y(27), 0);
      clip = null; to = sc;
      // osprzęt bloku słupa: opaska z nitami i czerwony zawór
      const cx = s ? 437 : 82, k = p.gear;
      if (k > .02) {
        const h = 9 * k; box(cx - 27, 174 - h, cx + 27, 174 + h, 0, 5, 'steel', 1.2);
        for (const d of [-21, 21]) ball(2.4 * k, 'steel', cx + d, Y(174), 7);
        wheel(cx, Y(174), 12, 12.5, p.turn * (s ? -1 : 1), k);
      }
    });

    // --- elektroda w łuku (przycięta gzymsem) ---
    {
      const g = new THREE.Group(); g.position.y = -(1 - p.pole) * 100; sc.add(g); to = g; clip = Y(197);
      const [x, y] = BALL;
      cyl(24, 7, 'steel', x, Y(197), -10);
      insul(3, 10, 20, 10, 'ceram', x, Y(190), -10);
      cyl(13, 5, 'steel', x, Y(160), -10); cyl(4, 22, 'steel', x, Y(156), -10);
      ball(17, 'steel', x, Y(y), -10);
      const t = add(new THREE.TorusGeometry(17.5, 2.6, 12, 48), 'steel', x, Y(y), -10); t.rotation.x = Math.PI / 2 - .12;
      clip = null; to = sc;
    }

    // --- przewody: rura po murze, izolatory, zawory, manometr ---
    [0, 1].forEach((s) => {
      const g = new THREE.Group(); g.position.x = (s ? 1 : -1) * (1 - p.pipe) * 52; sc.add(g); to = g;
      const X = (v) => (s ? W - v : v), x = X(17), z = -14;
      const flange = (y) => { cyl(9, 6, 'steel', x, Y(y + 3), z); };
      const down = (a, b) => { pipe([[x, a], [x, b]], 5, 'pipe', z); };
      pipe([[X(60), 174], [x, 174], [x, 262]], 5, 'pipe', z);
      cyl(8, 6, 'steel', X(48), Y(177), z).rotation.z = Math.PI / 2;
      flange(214); flange(260); insul(4, 11, 12.5, 6, 'ceram', x, Y(307), z); flange(310);
      const strap = (y) => { box(x - 11, y - 4, x + 11, y + 4, z + 4, 3, 'steel', 1); for (const d of [-8, 8]) ball(1.5, 'steel', x + d, Y(y), z + 9.5); };
      if (!s) {
        down(312, 1016); strap(366); flange(444);
        // manometr
        const m = add(new THREE.CylinderGeometry(15, 15, 7, 48), 'steel', x + 2, Y(480), z + 8); m.rotation.x = Math.PI / 2;
        add(new THREE.TorusGeometry(13.6, 2, 10, 48), 'steel', x + 2, Y(480), z + 12);
        const f = add(new THREE.CylinderGeometry(12, 12, 1, 40), 'dial', x + 2, Y(480), z + 12); f.rotation.x = Math.PI / 2;
        const n = add(new THREE.BoxGeometry(1.8, 11, 1), 'red', x + 2 - 3.5, Y(477), z + 13.4); n.rotation.z = .85;
        flange(516); wheel(x, Y(566), z + 14, 12, p.turn); flange(596); strap(690);
      } else {
        down(312, 330); pipe([[x, 326], [x, 346], [X(50), 346]], 5, 'pipe', z); cyl(8, 6, 'steel', X(48), Y(349), z).rotation.z = Math.PI / 2;
        pipe([[X(50), 606], [x, 606], [x, 1016]], 5, 'pipe', z); cyl(8, 6, 'steel', X(48), Y(609), z).rotation.z = Math.PI / 2; strap(690);
      }
      flange(738); insul(4, 11, 12.5, 6, 'ceram', x, Y(785), z); flange(788); strap(868);
      if (s) wheel(x, Y(920), z + 14, 12, -p.turn); else strap(940);
      flange(1012); cyl(12, 7, 'steel', x, Y(1022), z);
      to = sc;
    });

    // --- wsporniki tabliczki zegara: poziome izolatory ---
    [[114, 1], [404, -1]].forEach(([x, d]) => {
      if (p.gear < .02) return;
      const g = new THREE.Group(); g.position.set(x, Y(642), -8); g.rotation.z = -d * Math.PI / 2; g.scale.set(1, Math.max(.05, p.gear), 1); sc.add(g); to = g;
      cyl(12, 5, 'steel', 0, 0, 0); insul(3, 9, 11, 5.5, 'ceram', 0, 5, 0); cyl(8, 6, 'steel', 0, 32, 0); to = sc;
    });
    return sc;
  }

  // --- łuki ---
  function bolts(shot, k) {
    const g = new THREE.Group(), lights = [];
    const seg = (a, b, r, v) => {
      const d = b.clone().sub(a), m = new THREE.Mesh(new THREE.CapsuleGeometry(r, d.length(), 3, 8), new THREE.MeshBasicMaterial({ color: new THREE.Color(v, v, v) }));
      m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize()); g.add(m);
    };
    const arc = (A, B, R, o = {}) => {
      const { amp = .16, r = 1.15, v = 1, br = 2, sag = 0, z = 70 } = o;
      let q = [new THREE.Vector3(A[0], Y(A[1]), z), new THREE.Vector3(B[0], Y(B[1]), z)];
      const L = q[0].distanceTo(q[1]);
      for (let n = 0, a = L * amp; L / 2 ** n > 6; n++, a *= .56) {
        const w = [q[0]];
        for (let i = 1; i < q.length; i++) { const m = q[i - 1].clone().lerp(q[i], .42 + R() * .16), d = q[i].clone().sub(q[i - 1]).normalize(); m.x += -d.y * (R() - .5) * 2 * a; m.y += d.x * (R() - .5) * 2 * a + (n ? 0 : sag); w.push(m, q[i]); }
        q = w;
      }
      for (let i = 1; i < q.length; i++) seg(q[i - 1], q[i], r, v);
      for (let b = 0; b < br; b++) {
        const i = 2 + Math.floor(R() * (q.length - 4)); if (!q[i + 1]) continue;
        const d = q[i + 1].clone().sub(q[i]).normalize(), t = (R() < .5 ? -1 : 1) * (.5 + R() * .7), l = Math.min(L * (.09 + R() * .13), 48);
        const e = [q[i].x + (d.x * Math.cos(t) - d.y * Math.sin(t)) * l, Y(q[i].y + (d.x * Math.sin(t) + d.y * Math.cos(t)) * l)];
        arc([q[i].x, Y(q[i].y)], e, R, { amp: .2, r: r * .6, v: v * .62, br: 0, z });
      }
      if (L > 40) for (const t of [0, .5, 1]) lights.push([q[Math.round(t * (q.length - 1))], v]);
    };
    const R = rng(shot.length * 977 + k * 7919 + 13); for (let i = 0; i < 5; i++) R();
    const tor = (s, a) => [CX[s] + Math.cos(a) * 35, 56 - Math.sin(a) * 10];
    const hiss = (s, n, l, v) => { for (let i = 0; i < n; i++) { const u = R(), a = (u < .5 ? 0 : Math.PI) + (R() - .35) * .9 * (u < .5 ? 1 : -1), [x, y] = u > .82 ? [CX[s], 22] : tor(s, a), b = u > .82 ? Math.PI * (.2 + R() * .6) : a + (R() - .5) * .8; arc([x, y], [x + Math.cos(b) * l * (.6 + R() * .7), y - Math.sin(b) * l * (.5 + R() * .5)], R, { r: .7, v, br: l > 16 ? 1 : 0 }); } };
    if (shot === 'idle') {
      const T = [[1, .8], [.9, 1], [.55, .9], [1, .5], [.8, 1], [1, .7], [.5, 1], [.9, .6]][k];
      arc([119, 57], [BALL[0] - 15, BALL[1] - 6], R, { v: .55 + .45 * T[0], r: .7 + .5 * T[0], sag: 7 });
      arc([400, 57], [BALL[0] + 15, BALL[1] - 6], R, { v: .55 + .45 * T[1], r: .7 + .5 * T[1], sag: 7 });
      if (k % 4 === 1) arc([116, 50], [403, 50], R, { v: .85, r: .9, amp: .07, sag: -22 });
      hiss(0, 1 + k % 2, 14, .6); hiss(1, 1 + (k + 1) % 2, 14, .6);
    } else if (shot === 'morph') {
      if (k === 7) for (const x of CX) for (let i = 0; i < 2; i++) arc([x - 14 + R() * 6, 140 - i * 24], [x + 10 + R() * 8, 118 - i * 24], R, { r: .7, v: .7, br: 0 });
      if (k === 8) { hiss(0, 4, 18, .8); hiss(1, 4, 18, .8); for (const x of CX) arc([x + 16, 132], [x + 18, 66], R, { r: .7, v: .8, br: 1 }); }
      if (k === 9) { hiss(0, 5, 30, 1); hiss(1, 5, 30, 1); arc([119, 58], [200, 78], R, { r: .9, br: 2 }); arc([400, 58], [320, 80], R, { r: .9, br: 2 }); }
      if (k === 10) { arc([116, 51], [403, 51], R, { r: 2.2, amp: .08, br: 7, sag: -16 }); arc([119, 58], [244, 114], R, { r: 1.5, br: 3 }); arc([400, 58], [274, 114], R, { r: 1.5, br: 3 }); hiss(0, 4, 26, 1); hiss(1, 4, 26, 1); }
      if (k === 11) { arc([119, 58], [244, 114], R, { r: 1.7, br: 3, sag: 8 }); arc([400, 58], [274, 114], R, { r: 1.7, br: 3, sag: 8 }); hiss(0, 3, 20, .8); hiss(1, 3, 20, .8); arc([17, 262], [22, 306], R, { r: .7, v: .8, br: 0 }); arc([502, 262], [497, 306], R, { r: .7, v: .8, br: 0 }); }
      if (k === 12) { arc([119, 58], [244, 114], R, { r: .9, v: .8, br: 1 }); arc([400, 58], [274, 114], R, { r: .9, v: .8, br: 1 }); arc([22, 738], [14, 784], R, { r: .7, v: .8, br: 0 }); arc([497, 738], [505, 784], R, { r: .7, v: .8, br: 0 }); }
    } else if (shot === 'front') {
      arc([-6, 540], [525, 540], R, { r: 1.7, amp: .045, br: 9 }); arc([-6, 540], [525, 540], R, { r: .9, v: .75, amp: .07, br: 5 });
    } else if (shot === 'knob') {
      for (let i = 0; i < 4; i++) { const a = R() * 6.28, b = a + (R() < .5 ? -1 : 1) * (.7 + R() * .6), r1 = 21, r2 = 24 + R() * 10; arc([259 + Math.cos(a) * r1, 540 + Math.sin(a) * r1], [259 + Math.cos(b) * r2, 540 + Math.sin(b) * r2], R, { r: .7, v: .6 + R() * .4, br: i % 2, amp: .22 }); }
    }
    return { g, lights };
  }

  const params = (shot, f) => shot === 'morph'
    ? { coil: back(f, 2.4, 7.6), pole: back(f, 3.6, 8), pipe: back(f, 1, 5.6), gear: ease(f, 4.4, 7.2), turn: (1 - ease(f, 5, 11)) * -3.6 }
    : { coil: 1, pole: 1, pipe: 1, gear: 1, turn: 0 };
  const shots = ['frame_0'];
  for (let k = 0; k < IDLE; k++) shots.push(`idle_${k}`);
  for (let k = 0; k < MORPH; k++) shots.push(`morph_${k}`);
  for (let k = 0; k < FRONT; k++) shots.push(`front_${k}`);
  for (let k = 0; k < KNOB; k++) shots.push(`knob_${k}`);

  return {
    shots: () => shots, data: () => names,
    render(n) {
      const [shot, fs] = n.split('_'), k = +fs, out = {}, take = (q, sc) => { gl.render(sc, cam); out[q] = canvas.toDataURL(); };
      const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600); cam.position.set(W / 2, H / 2, 300);
      const b = bolts(shot, k), bs = new THREE.Scene(); bs.add(b.g); take('bolt', bs);
      if (shot === 'front' || shot === 'knob') return out;
      const sc = build(params(shot, k)), lit = [];
      const planes = (m) => (m.userData.clip === null ? [] : [new THREE.Plane(new THREE.Vector3(0, 1, 0), -m.userData.clip)]);
      const paint = (f) => sc.traverse((m) => { if (m.isMesh) { m.material = f(m); m.material.clippingPlanes = planes(m); m.material.clipShadows = true; m.material.side = THREE.DoubleSide; } });
      paint((m) => new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.id * 20 / 255, 0, 1) })); take('id', sc);
      paint(() => new THREE.MeshPhongMaterial({ color: 0xffffff, specular: 0x555555, shininess: 26 }));
      if (b.lights.length) {
        for (const [q, v] of b.lights) { const l = new THREE.PointLight(0xffffff, 1.9 * v, 170, .5); l.position.copy(q); l.position.z = 60; sc.add(l); lit.push(l); }
        take('volt', sc); lit.forEach((l) => sc.remove(l));
      }
      const key = new THREE.DirectionalLight(0xffffff, 2.1); key.position.set(W / 2 - 520, H / 2 + 660, 900); key.target.position.set(W / 2, H / 2, 0);
      key.castShadow = true; key.shadow.mapSize.set(4096, 4096); key.shadow.bias = -.002; key.shadow.normalBias = .6;
      Object.assign(key.shadow.camera, { left: -620, right: 620, top: 620, bottom: -620, near: 1, far: 2600 });
      sc.add(key, key.target, new THREE.HemisphereLight(0xbbbbbb, 0x202020, .9)); take('lit', sc);
      return out;
    },
  };
}
