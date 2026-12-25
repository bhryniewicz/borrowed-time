// Kompresor Mgły: 1 jednostka = 1 piksel sprite'a (kratka 120×120). Dwa przebiegi: część+głębokość, światła.
import * as THREE from 'three';

const N = 120, S = 8, TILT = 0.25;
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const parts = [null];                                      // numer części -> materiał (pack.py)

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.setSize(N * S, N * S, false);
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 400);
  const mid = V(60, 53, 0);
  cam.position.copy(mid).add(V(0, Math.sin(TILT) * 200, Math.cos(TILT) * 200));
  cam.lookAt(mid);

  function build(turn) {                                   // turn = obrót wentylatora (rad)
    parts.length = 1;
    const sc = new THREE.Scene();
    const add = (geo, mat, x = 0, y = 0, z = 0, o = {}) => {
      parts.push(mat);
      const m = new THREE.Mesh(geo, null);
      m.position.set(x, y, z);
      m.userData = { id: parts.length - 1, side: o.side ?? THREE.FrontSide };
      m.castShadow = o.cast ?? true; m.receiveShadow = true;
      (o.to || sc).add(m);
      return m;
    };
    const box = (w, h, d, mat, x, y, z, o) => add(new THREE.BoxGeometry(w, h, d), mat, x, y + h / 2, z, o);
    const cyl = (r0, r1, h, mat, x, y, z, o) => add(new THREE.CylinderGeometry(r1, r0, h, 48), mat, x, y + h / 2, z, o);
    const tube = (pts, r, mat, bend = 5) => {
      const path = new THREE.CurvePath();
      let a = pts[0];
      for (let i = 1; i < pts.length; i++) {
        const b = pts[i], c = pts[i + 1];
        if (!c) { path.add(new THREE.LineCurve3(a, b)); break; }
        const p = b.clone().add(a.clone().sub(b).setLength(bend)), q = b.clone().add(c.clone().sub(b).setLength(bend));
        path.add(new THREE.LineCurve3(a, p)); path.add(new THREE.QuadraticBezierCurve3(p, b, q)); a = q;
      }
      return add(new THREE.TubeGeometry(path, 140, r, 20), mat);
    };

    // --- podest: kamienna płyta, żelazna rama, pokład
    { let x = 13; for (const w of [19, 24, 16, 26, 19]) { box(w - 0.7, 5, 46 + (w % 3) * 0.8, 'stone', x + w / 2, 0, 2); x += w; } }
    { let x = 17; for (const w of [26, 19, 28, 23]) { box(w - 0.7, 4, 40, 'stone', x + w / 2, 5, 2); x += w; } }
    box(88, 14, 26, 'void', 65, 9, -2);
    for (const x of [21, 41, 75, 90, 111]) box(5, 15, 6, 'iron', x, 9, 16);
    box(100, 4, 42, 'plate', 65, 23, 0);
    for (let x = 21; x < 114; x += 7.5) add(new THREE.SphereGeometry(0.95, 10, 8), 'rivet', x, 25, 21);
    // palenisko pod kotłem
    box(26, 15, 6, 'iron', 58, 9, 17);
    box(16, 9, 1, 'ember', 58, 11.5, 20.2);
    for (const x of [53, 58, 63]) box(1.6, 9, 1.4, 'iron', x, 11.5, 21.4);

    // --- kocioł
    const prof = [[0, 27], [17, 27], [22, 30], [25.4, 37], [26.4, 45], [25.4, 53], [21.6, 61], [15.5, 67], [9, 70]].map((p) => new THREE.Vector2(...p));
    add(new THREE.LatheGeometry(new THREE.SplineCurve(prof).getPoints(60).map((p) => new THREE.Vector2(Math.max(0, p.x), p.y)), 64), 'boiler', 58);
    for (const [y, r, h] of [[29.5, 23.6, 2.6], [54, 26, 3]]) {
      cyl(r, r, h, 'plate', 58, y, 0);
      for (let a = -80; a <= 80; a += 16) {
        const t = a * Math.PI / 180;
        add(new THREE.SphereGeometry(0.95, 10, 8), 'rivet', 58 + Math.sin(t) * r, y + h / 2, Math.cos(t) * r);
      }
    }
    cyl(13, 12, 3, 'plate', 58, 68, 0);
    cyl(8, 8, 9, 'iron', 58, 71, 0);
    cyl(10.5, 10.5, 3, 'brass', 58, 78, 0);
    // --- gruba rura do kolby
    tube([V(58, 80), V(58, 94), V(100, 94), V(100, 80)], 5, 'pipe', 9);
    for (const x of [72, 88]) { const f = cyl(6.6, 6.6, 3, 'plate', x, 92.5, 0); f.rotation.z = Math.PI / 2; }
    // zwieńczenie
    cyl(5.6, 5.6, 3, 'plate', 100, 98, 0); cyl(3.2, 3.2, 5, 'iron', 100, 101, 0);
    cyl(4.6, 4.6, 2, 'brass', 100, 105, 0); cyl(2.4, 0.4, 6, 'iron', 100, 107, 0);

    // --- kolba
    cyl(13, 13, 4, 'plate', 100, 27, 2); cyl(11.5, 11.5, 3, 'brass', 100, 31, 2);
    cyl(9.5, 9.5, 41, 'glass', 100, 34, 2, { cast: false });
    cyl(11.5, 11.5, 3, 'brass', 100, 74, 2); cyl(13, 12, 4, 'plate', 100, 77, 2); cyl(8, 6.5, 4, 'iron', 100, 81, 1);
    for (const a of [-1, 1]) cyl(1.5, 1.5, 46, 'iron', 100 + a * 11.4, 31, 4);
    cyl(10.4, 10.4, 1.8, 'iron', 100, 53, 2);
    // rurka zwrotna z prawej
    tube([V(110, 66, -2), V(115, 66, -2), V(115, 14, -2), V(108, 14, -2)], 1.9, 'pipe', 4);
    cyl(3, 3, 2.4, 'brass', 115, 44, -2);

    // --- manometr na brzuchu
    const g = new THREE.Group(); g.position.set(58, 44.5, 26.5); g.rotation.x = -0.12; sc.add(g);
    const face = (geo, mat, z) => { const m = add(geo, mat, 0, 0, z, { to: g }); m.rotation.x = Math.PI / 2; return m; };
    face(new THREE.CylinderGeometry(9.6, 9.6, 4, 48), 'brass', 0);
    face(new THREE.CylinderGeometry(7.2, 7.2, 1, 48), 'dial', 2);
    // --- lej ssący
    const d = V(-0.9, 0.3, 0.36).normalize(), mouth = V(20, 78, 14);
    const h = new THREE.Group(); h.position.copy(mouth); h.quaternion.setFromUnitVectors(V(0, 1, 0), d); sc.add(h);
    const horn = [[5, -38], [5.4, -27], [7.4, -20], [11, -11], [15, -3], [17, 0]].map((p) => new THREE.Vector2(...p));
    const hp = new THREE.SplineCurve(horn).getPoints(40);
    add(new THREE.LatheGeometry(hp, 56), 'funnel', 0, 0, 0, { to: h, cast: false });
    add(new THREE.LatheGeometry(hp.map((p) => new THREE.Vector2(p.x - 0.7, p.y)), 56), 'throat', 0, 0, 0, { to: h, side: THREE.BackSide, cast: false });
    const rim = add(new THREE.TorusGeometry(16.7, 1.35, 14, 64), 'rim', 0, 0, 0, { to: h }); rim.rotation.x = Math.PI / 2;
    const fan = new THREE.Group(); fan.position.y = -3.4; fan.rotation.y = turn; h.add(fan);
    for (let i = 0; i < 6; i++) {
      const sh = new THREE.Shape(); sh.moveTo(1.5, -1.4); sh.lineTo(11, -3.6); sh.quadraticCurveTo(13, 0.5, 11.4, 3.2); sh.lineTo(1.5, 1.4);
      const p = new THREE.Group(); p.rotation.y = i * Math.PI / 3; fan.add(p);
      const b = add(new THREE.ExtrudeGeometry(sh, { depth: 0.7, bevelEnabled: false }), 'blade', 0, 0, 0, { to: p });
      b.rotation.x = -Math.PI / 2 + 0.55;
    }
    add(new THREE.SphereGeometry(3.4, 24, 16), 'brass', 0, 0.8, 0, { to: fan });
    for (const y of [-12, -24]) add(new THREE.CylinderGeometry(y < -15 ? 7.6 : 11.4, y < -15 ? 7.4 : 10.6, 2.2, 40), 'brass', 0, y, 0, { to: h });
    // słup pod lejem
    cyl(3, 3, 44, 'iron', 29, 27, 4); cyl(5, 5, 3, 'plate', 29, 27, 4); cyl(4.4, 4.4, 2.6, 'plate', 29, 46, 4);

    // --- proporzec na rurze
    const f = new THREE.Shape(); [[-5, 0], [5, 0], [5, -20], [2.4, -17.5], [0, -24], [-2.4, -18.5], [-5, -21.5]].forEach((p, i) => (i ? f.lineTo(...p) : f.moveTo(...p)));
    box(13, 1.6, 1.6, 'iron', 80, 88, 7);
    add(new THREE.ExtrudeGeometry(f, { depth: 0.5, bevelEnabled: false }), 'banner', 80, 88, 7);
    return sc;
  }

  const idMat = (id, side) => new THREE.ShaderMaterial({ side, uniforms: { id: { value: id / 255 } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-140.)/120.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });

  return {
    render(i, turn, banner = true) {                         // i: 0 światło spoczynku, 1 pracy
      const sc = build(turn), out = {};
      const flag = []; sc.traverse((m) => { if (m.isMesh && parts[m.userData.id] === 'banner') flag.push(m); });
      const shot = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      gl.shadowMap.enabled = false;
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id, m.userData.side); });
      if (!banner) flag.forEach((m) => { m.visible = false; });
      shot('id');
      flag.forEach((m) => { m.visible = true; });
      // R = światło główne, G = blask kolby, B = blask paleniska
      gl.shadowMap.enabled = true;
      const key = new THREE.DirectionalLight(new THREE.Color(1, 0, 0), 2.7);
      key.position.set(-10, 170, 120); key.target.position.set(62, 45, 0); sc.add(key, key.target);
      key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.002; key.shadow.normalBias = 0.6;
      Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 });
      sc.add(new THREE.HemisphereLight(new THREE.Color(0.7, 0, 0), new THREE.Color(0.1, 0, 0), 1));
      const pt = (c, x, y, z, p) => { const l = new THREE.PointLight(c, p, 0, 1.6); l.position.set(x, y, z); sc.add(l); };
      pt(new THREE.Color(0, 1, 0), 92, i ? 56 : 44, 22, i ? 700 : 380);
      if (i) pt(new THREE.Color(0, 1, 0), 10, 84, 34, 480);
      pt(new THREE.Color(1, 0, 0), 30, 112, 50, 900);          // doświetlenie leja
      pt(new THREE.Color(0, 0, 1), 58, 16, 32, i ? 420 : 220);
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff, side: m.userData.side }); });
      if (!banner) flag.forEach((m) => { m.material.colorWrite = false; m.material.depthWrite = false; });   // cień zostaje
      shot('lit');
      return out;
    },
    data: () => ({ parts }),
  };
}
