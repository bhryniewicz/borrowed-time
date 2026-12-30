// Matowe presety nagród bębna (`mat_b1`, `mat_b2` z mat_presets.json) dla dowolnej sceny three.js:
//   const P = await loadPreset('mat_b2');                    // null = scena bez zmian (wersja lśniąca)
//   const STEEL = matte(THREE, P, P.metal.steel, brud);      // matowy materiał z 4 miękkimi tonami; brud – mapa albo brak
//   lights(P, key, rim, scene, THREE);                       // natężenia świateł i spokojne światło ogólne
//   fragmentShader: `${toneGLSL(P)} … vec3 c = fluid(v);`    // tony cieczy i dymu: v 0…1 → barwa liniowa
// Po renderze: mat_post.py (kontur sylwetki, wygładzenie malarskie, poświata).
export async function loadPreset(name) {
  if (!name) return null;
  const all = await (await fetch(new URL('./mat_presets.json', import.meta.url))).json();
  if (!all[name]) throw new Error(`brak presetu ${name}`);
  return { name, ...all[name] };
}
const lin = (hex) => [1, 3, 5].map((i) => { const v = parseInt(hex.slice(i, i + 2), 16) / 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; });
// postproces sceny tonuje (ACES) – barwy podajemy jak mają wyjść na ekranie, więc tu odwrotność tonowania
const inv = (y) => { const a = 2.51 - 2.43 * y, b = 0.03 - 0.59 * y, c = -0.14 * y; return (-b + Math.sqrt(b * b - 4 * a * c)) / (2 * a); };
export const f = (v) => Number(v).toFixed(5);
export const vec = (hex, aces = true) => `vec3(${lin(hex).map((v) => f(aces ? inv(Math.min(v, 0.95)) : v)).join(', ')})`;

export function matte(THREE, P, color, map = null) {
  const m = new THREE.MeshPhysicalMaterial({ color, metalness: P.metal.metalness, roughness: P.metal.rough, side: THREE.DoubleSide, envMapIntensity: P.light.env });
  if (map && P.metal.map > 0) { m.bumpMap = map; m.bumpScale = 0.6 * P.metal.map; }
  const T = P.tone, w = f(T.soft);
  m.onBeforeCompile = (s) => {
    s.vertexShader = 'varying vec3 vBr;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n vBr = position;');
    s.fragmentShader = `varying vec3 vBr;
      float brH(vec3 p){ p = fract(p * vec3(.1031, .1030, .0973) + .13); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
      float br(vec3 p){ vec3 i = floor(p), g = fract(p); g = g*g*(3.-2.*g); vec2 o = vec2(0, 1);
        return mix(mix(mix(brH(i), brH(i+o.yxx), g.x), mix(brH(i+o.xyx), brH(i+o.yyx), g.x), g.y), mix(mix(brH(i+o.xxy), brH(i+o.yxy), g.x), mix(brH(i+o.xyy), brH(i+o.yyy), g.x), g.y), g.z); }
      ` + s.fragmentShader.replace('#include <opaque_fragment>', /* glsl */`{
      const vec3 LW = vec3(.2126, .7152, .0722);
      float la = max(dot(diffuse, LW), 1e-4), l = dot(outgoingLight, LW) / la, q = ${f(T.level[0])};
      l += (br(vBr * vec3(5., 13., 5.)) * .65 + br(vBr * vec3(14., 34., 14.) + 7.) * .35 - .5) * ${f(T.brush)};   // nierówna krawędź tonów jak od pędzla
      ${T.edge.map((e, i) => `q += ${f(T.level[i + 1] - T.level[i])} * smoothstep(${f(e)} - ${w}, ${f(e)} + ${w}, l);`).join(' ')}
      vec3 hue = mix(diffuse / la, outgoingLight / max(l * la, 1e-4), ${f(T.tint)});   // część barwy światła zostaje
      vec3 flatc = hue * la * q * mix(${vec(T.shade, false)}, ${vec(T.light, false)}, smoothstep(.15, .6, q));
      ${P.metal.aces === false ? '' : 'vec3 y = clamp(flatc, 0., .92), A = 2.51 - 2.43 * y, B = .03 - .59 * y; flatc = (-B + sqrt(B * B + 4. * A * .14 * y)) / (2. * A);  // odwrotność tonowania: na ekranie dokładnie barwa z presetu'}
      outgoingLight = mix(min(outgoingLight, vec3(la * 1.6) + diffuse), flatc, ${f(T.k)}); }
      #include <opaque_fragment>`);
  };
  m.customProgramCacheKey = () => `matte_${P.name}`;
  return m;
}
export function lights(P, key, rim, scene, THREE) {
  key.intensity = P.light.key; rim.intensity = P.light.rim;
  scene.add(new THREE.HemisphereLight(0xa9a6c4, 0x2c3a34, P.light.ambient));
}
/** GLSL: `fluid(v)` – 4 tony z miękkim przejściem (progi 0.25, 0.5, 0.78), `FOAM`; aces = false dla obrazu bez tonowania. */
export function toneGLSL(P, aces = true) {
  const F = P.fluid, w = f(F.soft), c = F.tones.map((h) => vec(h, aces));
  return `const vec3 FOAM = ${vec(F.foam, aces)};
  vec3 fluid(float v){ vec3 c = mix(${c[0]}, ${c[1]}, smoothstep(.25 - ${w}, .25 + ${w}, v)); c = mix(c, ${c[2]}, smoothstep(.50 - ${w}, .50 + ${w}, v)); return mix(c, ${c[3]}, smoothstep(.78 - ${w}, .78 + ${w}, v)); }
  `;
}
