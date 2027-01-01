// y – wysokość nad posadzką [j.], obrot [rad]. Lot ma stałą pozę (ruch daje krok `fly`), odbicie: docisk, chwila bezruchu, oderwanie.
export const REST = ['spada', 0];
const wstaje = [[0, 0], [0, 0], [-.05, 0], [-.05, 0], [0, 0], [.14, -.05], [.42, -.12], [.80, -.18], [1.10, -.2]].map(([y, obrot]) => ({ y, obrot }));
export const POZY = { spada: [{ y: 0, obrot: 0 }], odbity: wstaje, urzad: [{ y: 0, obrot: 0 }], urzad_odbity: wstaje.slice(1, 8).map((p) => ({ y: p.y * .9, obrot: -p.obrot })) };
