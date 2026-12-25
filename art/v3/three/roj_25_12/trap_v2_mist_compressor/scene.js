// Kompresor Mgły v2 (pod 120 px): 1 jednostka = 1 piksel sprite'a (kratka 120×120). Dwa przebiegi: część+głębokość, światła.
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

  function build(turn, lift) {                             // obrót wentylatora (stopnie), skok zaworu (px)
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

    // --- podest: trzy duże płyty, skrzynia z paleniskiem i tabliczką rodziny
    { let x = 17; for (const w of [32, 34, 30]) { box(w - 0.8, 7, 46, 'stone', x + w / 2, 0, 0); x += w; } }
    box(86, 15, 36, 'iron', 65, 7, 0);
    box(92, 4, 42, 'plate', 65, 22, 0);
    for (const x of [35, 95]) { box(18, 12, 3, 'plate', x, 8.5, 19); box(13, 8, 1, 'ember', x, 10.5, 21); box(2, 8, 1.2, 'iron', x, 10.5, 22); }
    box(31, 16, 2, 'brass', 65, 6.5, 21); box(27, 12, 1, 'sign', 65, 8.5, 22.4);

    // --- kocioł: jedna gruba obręcz, bez nitów
    const prof = [[0, 26], [15, 26], [20.5, 29], [23.6, 36], [24, 43], [22.4, 51], [18, 58.5], [12, 63], [8, 65]].map((p) => new THREE.Vector2(...p));
    add(new THREE.LatheGeometry(new THREE.SplineCurve(prof).getPoints(60).map((p) => new THREE.Vector2(Math.max(0, p.x), p.y)), 64), 'boiler', 61);
    cyl(22, 22, 4, 'plate', 61, 26, 0);
    cyl(9, 9, 4, 'iron', 61, 63, 0); cyl(10.5, 10.5, 4, 'brass', 61, 66, 0);
    // --- gruba rura do kolby
    tube([V(61, 68), V(61, 82), V(98, 82), V(98, 70)], 5.6, 'pipe', 10);

    // --- kolba: szeroka, bez prętów i rurek
    cyl(14, 14, 5, 'brass', 98, 26, 2);
    cyl(11.8, 11.8, 33, 'glass', 98, 31, 2, { cast: false });
    cyl(14, 13, 5, 'brass', 98, 64, 2); cyl(11, 7, 4, 'plate', 98, 69, 1);
    // czerwony zawór bezpieczeństwa na szczycie – podskakuje przy uderzeniu
    cyl(4, 4, 9, 'iron', 98, 84, 0);
    cyl(9, 9, 4, 'enamel', 98, 88 + lift, 0); cyl(6.5, 4, 3, 'enamel', 98, 92 + lift, 0);

    // --- duży manometr na brzuchu
    const g = new THREE.Group(); g.position.set(64, 40, 25); g.rotation.x = -0.15; sc.add(g);
    const face = (geo, mat, z) => { const m = add(geo, mat, 0, 0, z, { to: g }); m.rotation.x = Math.PI / 2; return m; };
    face(new THREE.CylinderGeometry(11.6, 11.6, 4, 48), 'brass', 0);
    face(new THREE.CylinderGeometry(9.4, 9.4, 1, 48), 'dial', 2);
    // --- lej ssący, bardziej ku widzowi: wentylator czyta się jako koło
    const d = V(-0.56, 0.2, 0.8).normalize(), mouth = V(31, 66, 23);
    const h = new THREE.Group(); h.position.copy(mouth); h.quaternion.setFromUnitVectors(V(0, 1, 0), d); sc.add(h);
    const horn = [[6, -30], [6.4, -22], [9, -15], [13, -8], [16, -2], [17, 0]].map((p) => new THREE.Vector2(...p));
    const hp = new THREE.SplineCurve(horn).getPoints(40);
    add(new THREE.LatheGeometry(hp, 56), 'funnel', 0, 0, 0, { to: h, cast: false });
    add(new THREE.LatheGeometry(hp.map((p) => new THREE.Vector2(p.x - 0.7, p.y)), 56), 'throat', 0, 0, 0, { to: h, side: THREE.BackSide, cast: false });
    const rim = add(new THREE.TorusGeometry(17, 2.1, 14, 64), 'rim', 0, 0, 0, { to: h }); rim.rotation.x = Math.PI / 2;
    const fan = new THREE.Group(); fan.position.y = -1.5; fan.rotation.y = -turn * Math.PI / 180; h.add(fan);
    for (let i = 0; i < 3; i++) {                             // trzy szerokie łopaty = podziałka 120°
      const sh = new THREE.Shape(); sh.moveTo(1.5, -2); sh.quadraticCurveTo(8, -7.5, 14, -4.5); sh.quadraticCurveTo(15.6, 1, 13, 5.5); sh.quadraticCurveTo(7, 3.5, 1.5, 2);
      const p = new THREE.Group(); p.rotation.y = i * Math.PI * 2 / 3; fan.add(p);
      const b = add(new THREE.ExtrudeGeometry(sh, { depth: 0.8, bevelEnabled: false }), 'blade', 0, 0, 0, { to: p });
      b.rotation.x = -Math.PI / 2 + 0.3;
    }
    add(new THREE.SphereGeometry(4.4, 24, 16), 'hub', 0, 1.6, 0, { to: h });
    // wspornik leja
    cyl(4, 4, 26, 'iron', 31, 26, 8); cyl(6.5, 6.5, 3, 'plate', 31, 26, 8);

    // --- proporzec na rurze
    const f = new THREE.Shape(); [[-6, 0], [6, 0], [6, -24], [0, -18.5], [-6, -24]].forEach((p, i) => (i ? f.lineTo(...p) : f.moveTo(...p)));
    box(15, 2, 2, 'brass', 79.5, 80, 8);
    add(new THREE.ExtrudeGeometry(f, { depth: 0.5, bevelEnabled: false }), 'banner', 79.5, 80, 8);
    return sc;
  }

  const idMat = (id, side) => new THREE.ShaderMaterial({ side, uniforms: { id: { value: id / 255 } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-140.)/120.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });

  return {
    render(turn, lift, banner) {
      const sc = build(turn, lift), out = {};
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
      pt(new THREE.Color(0, 1, 0), 88, 48, 24, 420);
      pt(new THREE.Color(1, 0, 0), 20, 100, 70, 1100);         // doświetlenie leja
      pt(new THREE.Color(0, 0, 1), 35, 15, 32, 260); pt(new THREE.Color(0, 0, 1), 95, 15, 32, 160);
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff, side: m.userData.side }); });
      if (!banner) flag.forEach((m) => { m.material.colorWrite = false; m.material.depthWrite = false; });   // cień zostaje
      shot('lit');
      return out;
    },
    data: () => ({ parts }),
  };
}
