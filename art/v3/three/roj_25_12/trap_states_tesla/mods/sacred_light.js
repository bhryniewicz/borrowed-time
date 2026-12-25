const LIST = () => { const l = []; scene.traverse((o) => { if (o.isMesh) l.push(o); }); return l; };
const cable = () => W(8, 22, 43, 53, (c, m) => m.geometry.type === 'TubeGeometry' && c.x > 12);
const petals = [[49, 8], [34, 14], [64, 16], [31, 50], [45, 64], [72, 54]].map(([a, b]) => P(a, b, 4.5, (w, m) => m.parent.parent && m.parent.parent.parent === head));
console.log('listki', petals.map((p) => p.length).join());
if (STATE === 'damaged') {
  hide(cable());
  drop(petals[2], [41, 3, 14], [-1.0, 0, .7]);
  move(petals[0], cen(petals[0][0]).add(V3([0, -5, 0])).toArray(), [0, 0, -.55]);
  move([head], [CX - 2, 70, 0], [.12, 0, -.32], [1, 0, 0]);               // głowica opada
  wire([[RX, 42, RZ], [RX - 3, 48, 10], [RX - 7, 47, 12], [RX - 9, 39, 14]], 1.1, M.copper);
  move(W(CX - 31, CX - 17, 26, 36, (c) => c.z > 14), [CX - 24, 27, 17], [0, 0, .4]);
  move(W(-60, -47, 28, 54), [PX, 53, PZ], [0, 0, .16]);
  move(W(CX - 1, CX + 1, 32, 39, (c, m) => m.geometry.type === 'TorusGeometry'), [CX, 35, 0], [0, 0, .13]);
}
if (STATE === 'broken') {
  hide(cable());
  const spots = [[-31, 11.5, 24], [44, 2.5, 18], null, [49, 2.5, 4], [-14, 16, 26], null], rots = [[-.9, 0, .6], [-1, 0, -.9], 0, [-1, 0, 2], [-.7, 0, 1.5], 0];
  petals.forEach((p, i) => { if (spots[i]) drop(p, spots[i], rots[i]); });
  move(W(CX - 4, CX + 4, 43, 66, (c, m) => m.parent === scene), [CX, 43, 0], [0, 0, .33], [-1, -1, 0]);
  move([head], [CX - 2, 74.6, 2], [.35, 0, -.78], [16, -43, 22]);          // głowica leży na cokole
  hide(W(RX - 1, RX + 1, 22, 28, (c, m) => m.geometry.type === 'CylinderGeometry' && Math.abs(c.x - RX) < .1));
  drop(W(RX - 3, RX + 3, 31, 45), [46, 5.5, 24], [.25, 0, -1.5]);
  const co = W(CX - 1, CX + 1, 28, 39, (c, m) => m.geometry.type === 'TorusGeometry');
  co.forEach((o, i) => move([o], cen(o).toArray(), [0, 0, [.2, -.25, .3, -.15][i % 4]], [[-1.5, 1, -2, 2][i % 4], -1, 0]));
  hide(W(PX - 1, PX + 1, 31, 33)); hide(W(PX - 1, PX + 1, 56, 60));
  put(new X.CylinderGeometry(1.6, 1.6, 26, 12), M.iron, [PX, 20, PZ]); spike(M.iron, [PX + .3, 34.5, PZ], 1.7, 5, -.2);
  drop(W(-60, -47, 28, 54), [-43, 15, 26], [-.25, 0, .55]);
  move(W(CX - 31, CX - 17, 26, 36, (c) => c.z > 14), [CX - 24, 25, 17], [0, 0, 1.15], [-1, -3, 1]);
  for (const [x, y, z, s] of [[RX, 21, RZ + 3, 5], [RX + 7, 11, 27, 4.5], [38, 2.5, 22, 5], [52, 2, 14, 4], [32, 10, 20, 4], [-34, 10, 30, 3.5]]) shard(M.lens, [x, y, z], s);
  for (const [x, y, z, s] of [[-48, 2, 20, 5], [36, 2, 30, 5]]) shard(M.stone, [x, y, z], s);
}
