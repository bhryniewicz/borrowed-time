// `three` dla starych scen pułapek: wszystko prawdziwe poza rendererem, który tylko oddaje scenę i kamerę (patrz scena.mjs).
import * as T from 'three';
export * from 'three';
const nic = () => new Proxy(function () {}, { get: (t, k) => (k === Symbol.toPrimitive ? () => 0 : nic()), set: () => true, apply: () => nic() });
export class WebGLRenderer {
  constructor() { this.shadowMap = {}; this.domElement = { style: {}, toDataURL: () => ',' }; return new Proxy(this, { get: (t, k) => (k in t ? t[k] : () => nic()), set: (t, k, v) => ((t[k] = v), true) }); }
  render(s, c) { if (globalThis.__pomin > 0) { globalThis.__pomin--; return; } if (!globalThis.__zlap) { globalThis.__zlap = [s, c]; throw new Error('scena złapana'); } }
}
export const REVISION = T.REVISION;
