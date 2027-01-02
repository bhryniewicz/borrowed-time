// Mały druk UNDEVIL INC. z sejfu: te same arkusze, które gracz wybiera po jackpocie (J-1…J-3; układ jak choice_sheet_*):
// czerwony nagłówek z numerem, ciemne zdjęcie, rubryki, pole pieczątki; z tyłu czysty papier ze znakiem. Równe brzegi.
import * as THREE from 'three';
import * as K from '/kit.js';
export const SW = 0.56, SH = 0.78, VARIANTS = 3;
const T = 0.010, CW = 448, CH = 624, CELLS = VARIANTS + 1, RED = '#8e2c2c', INK = '#1e1a22', BONE = '#e6d8ce';
const glyph = [
  (x) => { x.moveTo(0, -78); x.lineTo(70, 2); x.lineTo(30, 2); x.lineTo(30, 74); x.lineTo(-30, 74); x.lineTo(-30, 2); x.lineTo(-70, 2); },  // ulepszenie
  (x) => { x.moveTo(0, -82); x.lineTo(44, -24); x.lineTo(30, 72); x.lineTo(-30, 72); x.lineTo(-44, -24); },  // kryształ
  (x) => { x.moveTo(-52, 74); x.lineTo(-52, -18); x.arc(0, -18, 52, Math.PI, 0); x.lineTo(52, 74); },  // drzwi
];
const art = K.canvas(CW * CELLS, CH, (x) => {
  for (let c = 0; c < CELLS; c++) {
    x.save(); x.translate(c * CW, 0); x.beginPath(); x.rect(0, 0, CW, CH); x.clip();
    x.fillStyle = BONE; x.fillRect(0, 0, CW, CH); x.fillStyle = '#d6c6bb'; x.beginPath(); x.moveTo(CW, 190); x.quadraticCurveTo(CW - 90, 380, CW - 40, CH); x.lineTo(CW, CH); x.fill();
    if (c < VARIANTS) {
      x.fillStyle = RED; x.fillRect(22, 26, CW - 44, 78); x.fillRect(22, 112, CW - 44, 5);
      x.fillStyle = '#f6ece4'; x.font = '46px Elite'; x.textBaseline = 'middle'; x.textAlign = 'left'; x.fillText('UNDEVIL INC.', 32, 68, 282); x.textAlign = 'right'; x.fillText(`J-${c + 1}`, CW - 32, 68, 82);
      x.fillStyle = INK; x.fillRect(40, 138, CW - 80, 224); x.save(); x.translate(CW / 2, 252); x.fillStyle = '#b9a59c'; x.beginPath(); glyph[c](x); x.fill(); x.restore();
      x.fillStyle = INK; x.fillRect(40, 388, 250, 20); x.fillStyle = '#6e5c5c'; x.fillRect(40, 424, 330, 9); x.fillRect(40, 446, 290, 9);
      x.strokeStyle = RED; x.lineWidth = 6; x.setLineDash([26, 14]); x.strokeRect(94, 484, CW - 188, 108); x.setLineDash([]);
    } else {
      x.translate(CW, CH); x.rotate(Math.PI);  // arkusz przewraca się przez górę – wtedy znak stoi prosto
      x.strokeStyle = '#b89a92'; x.lineWidth = 7; x.strokeRect(34, 34, CW - 68, CH - 68);
      x.strokeStyle = RED; x.lineWidth = 12; x.beginPath(); x.arc(CW / 2, CH / 2, 92, 0, 7); x.stroke(); x.fillStyle = RED; x.font = '120px Stencil'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('U', CW / 2, CH / 2 + 8);
    }
    x.restore();
  }
});
const map = K.texture(art, true);
export const PRINT = K.P ? K.flatMat('#ffffff', map, { ...K.P, tone: { ...K.P.tone, brush: 0.08 } }) : new THREE.MeshStandardMaterial({ map, roughness: 0.9 });
/** Wygięty arkusz wariantu `v`; `grow` – o ile większy z każdej strony (obrys). */
export function sheetGeo(v, grow = 0) {
  const g = new THREE.BoxGeometry(SW + 2 * grow, SH + 2 * grow, T + 2 * grow, 8, 10, 1), p = g.attributes.position, n = g.attributes.normal, u = g.attributes.uv;
  for (let i = 0; i < p.count; i++) {
    const face = n.getZ(i), cell = face > 0.5 ? v : VARIANTS;
    if (Math.abs(face) > 0.5) u.setXY(i, (cell + 0.004 + 0.992 * u.getX(i)) / CELLS, u.getY(i)); else u.setXY(i, (VARIANTS + 0.03) / CELLS, 0.5);
    const a = p.getX(i) / SW, b = p.getY(i) / SH;
    p.setZ(i, p.getZ(i) + [0.16, -0.13, 0.20][v] * (a * 0.8 + b * 0.6) ** 2 - 0.06 * b * b * (v - 1));  // zgięcie po skosie, każdy wariant inne
  }
  g.computeVertexNormals(); return g;
}
