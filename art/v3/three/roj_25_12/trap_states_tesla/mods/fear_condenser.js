const LIST = () => items.slice();
if (STATE === 'damaged') {
  move(W(2, 24, 35, 82), [13, 81, 0], [0, 0, .19]);                       // prawy kryształ wisi krzywo
  hide(W(25, 38, 60, 72, (c, m) => m.userData.m === M.copper));          // zerwany przewód
  wire([[42, 54, 8], [38.5, 60, 11], [35.5, 58, 13], [35, 48, 14]], 1.05, M.copper);
  wire([[17, 79, 7], [22, 79, 10], [24, 75, 11], [24, 70, 11]], 1.05, M.copper);
  move(W(38, 50, 40, 56), [44, 40, 8], [0, 0, -.24], [0, .6, 0]);
  hide(W(46, 50, 66, 78));                                               // łańcuch urwany
  move(W(-60, -36, 60, 95), [-35, 91, 0], [0, 0, .15]);
  for (const [x, y, z, s] of [[20, 24.5, 12, 4], [31, 14.6, 17, 3.4], [49, 8, 20, 3]]) shard(x > 25 ? M.stone : M.crystal, [x, y, z], s);
}
if (STATE === 'broken') {
  const beam = W(-20, 20, 83.5, 97), cap = W(-24, -2, 73, 86), cr = W(2, 24, 35, 82);
  hide(W(-22, -1, 40, 65, (c, m) => m.userData.m === M.crystal || m.userData.m === M.copper));
  move(beam, [23, 90, 0], [0, 0, .3]);
  drop(cap, [-29, 26, 15], [.2, 0, 1.25]);
  move(cr, [13, 75, 0], [0, 0, -.72], [4.5, -21, 5]);                    // kryształ oparty o prawy słup
  move(W(20, 38, 97, 114), [35, 97, 0], [0, 0, -.42], [0, -.5, 0]);
  drop(W(-38, -20, 97, 114), [-8, 14, 23], [.1, 0, 1.45]);               // głowica słupa na stopniu
  hide(W(25, 38, 60, 72, (c, m) => m.userData.m === M.copper)); hide(W(-38, -25, 60, 72, (c, m) => m.userData.m === M.copper));
  wire([[-42, 54, 8], [-37, 57, 12], [-36, 46, 15], [-34, 36, 16], [-35, 27, 17]], 1.05, M.copper);
  drop(W(40, 48, 45, 56), [36, 24, 14], [.3, 0, -1.2]);
  const rings = W(40, 48, 36, 46, (c, m) => m.userData.m === M.copper);
  rings.forEach((o, i) => drop([o], [[46, 9.4, 21], [27, 9.4, 21.5], [50, 16.4, 13]][i % 3], [[.5, 0, .2], [.3, 0, -.25], [0, 0, .9]][i % 3]));
  hide(W(43, 45, 34, 36, (c, m) => m.userData.m === M.dark)); put(new X.CylinderGeometry(2.6, 3.2, 12, 7), M.dark, [44, 31, 8]);
  move(W(-49, -39, 22, 56), [-44, 23, 8], [0, 0, .16]);
  move(W(-60, -36, 60, 95), [-35, 91, 0], [0, 0, .5]);
  hide(W(46, 50, 66, 86, (c, m) => m.userData.m === M.chain));
  const s = [[-18, 25, 8, 7], [-11, 25, 13, 6], [-3, 25.5, 9, 5], [4, 25, 14, 6], [15, 25, 13, 5], [-17, 9, 21, 5], [16, 9, 21, 5], [-49, 9, 21, 4.5], [6, 4.8, 27, 4]];
  s.forEach(([x, y, z, k]) => shard(M.crystal, [x, y, z], k));
  for (const [x, y, z, k] of [[-36, 9, 21, 5], [37, 9, 22, 4], [-27, 8.5, 22.5, 3]]) shard(M.stone, [x, y, z], k);
}
