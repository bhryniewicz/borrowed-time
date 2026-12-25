const LIST = () => parts.slice();
const mt = (m) => mats[m.userData.id], R = (x0, x1, y0, y1, f) => W(x0 - 60, x1 - 60, y0, y1, f);
const spire = () => R(30, 35, 75, 101), top = () => R(10, 13, 32.5, 41);
if (STATE === 'damaged') {
  move([horn], [PX - 60, PY - 6, PZ], [.1, 0, -.36], [1, -1, 0]);
  move(spire(), [LX - 60 + 6, 65, LZ], [0, 0, .2], [0, .5, 0]);
  move(top(), [-52, 31, 9], [0, 0, -.35], [1, 1, 0]);
  move(R(83, 115, 15, 62, (c, m) => c.x > 23 && (mt(m) === 'cloth' || mt(m) === 'emblem' || c.y > 54)), [35, 58, 4], [0, 0, -.17]);
  hide(R(84, 95, 43, 54, (c, m) => mt(m) === 'iron' && c.z > 4.5));
  move(R(70, 83, 37.6, 48), [16.5, 38, 10], [0, 0, -.35]);
  for (const [x, y, z, s] of [[82, 6, 13, 4], [22, 1.5, 34, 4]]) shard('stone', [x - 60, y, z], s);
}
if (STATE === 'broken') {
  hide(R(84, 95, 43, 54, (c, m) => mt(m) === 'iron' && c.z > 4.5));
  const wh = R(50, 70, 5, 20, (c, m) => c.z > 29.8 && mt(m) === 'brass');
  move(R(83, 115, 15, 62, (c, m) => c.x > 23 && (mt(m) === 'cloth' || mt(m) === 'emblem' || c.y > 54)), [35, 59, 4], [0, 0, -.62]);
  move([horn], [PX - 60, PY, PZ], [.12, .1, -.12], [24, -55, 33]);       // tuba spadła przed cokół
  move(R(44, 74, 60, 80, (c, m) => m.parent !== horn), [-1, 60, 3], [0, 0, .22], [-1, -1, 0]);
  drop(spire(), [-34, 9, 44], [.15, 0, 1.36]);
  hide(R(30, 35, 55, 58, (c, m) => mt(m) === 'glass'));
  R(22, 43, 55, 58, (c, m) => mt(m) === 'iron').forEach((o, i) => { if (i % 3 === 0) hide([o]); else move([o], [cen(o).x, 47, cen(o).z], [0, 0, [.3, -.22, .1, -.4][i % 4]]); });
  for (const [x, h, a] of [[28.5, 9, .1], [32, 5, -.1], [36, 11, -.12]]) spike('lens2', [x - 60, 48 + h / 2, 9], 2.6, h, a);
  drop(top(), [-52, 7, 26], [.3, 0, .8]);
  const co = R(9, 14, 14, 30, (c, m) => mt(m) === 'copper');
  co.forEach((o, i) => { if (i === 3) drop([o], [-42, 6, 22], [.4, 0, .5]); else move([o], cen(o).toArray(), [0, 0, [0, .22, -.3][i]], [[0, -1, 1.5][i], 0, 0]); });
  move(wh, [0, 12.5, 30], [-.35, 0, .5], [-11, -5, 9]);
  move(R(70, 83, 37.6, 48), [16.5, 38, 10], [0, 0, -1.1], [0, -1, 0]);
  for (const [x, y, z, s] of [[39, 1.5, 44, 4.5], [24, 1.5, 40, 5], [44, 30, 22, 4], [35, 30, 18, 3.5]]) shard('lens2', [x - 60, y, z], s);
  for (const [x, y, z, s] of [[113, 5, 14, 5], [52, 1.5, 47, 4]]) shard('stone', [x - 60, y, z], s);
}
