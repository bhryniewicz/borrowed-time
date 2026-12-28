// Znaki umiejętności bossa 1 (boiler_warden): latarnia z ilustracji (zapalona i zgaszona) i koło zaworu od frontu.
// Render i farba: ../kit/. Rysunek leży wysoko (y ok. 20), żeby farba nie dodała mgły spod szaty.
export const VIEW = { px: 90, pitch: .10, reach: [2.4, 2.0], body: [-2.4, 17, 2.4, 23] };
const box = [-2.4, 17.0, 2.4, 23.0], sq = [-2.6, 17.4, 2.6, 22.6];
export const TAPES = [
  { name: 'lantern', frames: 1, fps: 1, loop: false, view: box }, { name: 'lantern_out', frames: 1, fps: 1, loop: false, view: box },
  { name: 'valve', frames: 1, fps: 1, loop: false, view: sq } ];
export const GLSL = `
uniform float uKind,uGlow;
vec2 lamp(vec3 p){
 float d=torZ(p-vec3(0,2.25,0),.46,.12);
 d=min(d,cyl(p-vec3(0,1.62,0),.26,.18)); d=min(d,cone(p*vec3(1,-1,1)-vec3(0,-1.52,0),.42,1.12,.66)); d=min(d,cyl(p-vec3(0,.80,0),1.28,.11)); d=min(d,cyl(p-vec3(0,1.28,0),.74,.06));
 float a=atan(p.z,p.x)+.2,s=6.28318/6.; a=mod(a+s*.5,s)-s*.5; float r=length(p.xz); vec3 q=vec3(r*cos(a),p.y,r*sin(a));
 float bow=1.12+.10*cos((p.y+.25)*1.4); d=min(d,max(length(q.xz-vec2(bow,0.))-.095,abs(p.y+.25)-1.0));
 d=min(d,torY(p-vec3(0,.42,0),1.17,.08)); d=min(d,torY(p+vec3(0,.98,0),1.19,.09));
 d=min(d,cyl(p+vec3(0,1.34,0),1.27,.12)); d=min(d,cone(p*vec3(1,-1,1)-vec3(0,1.44,0),1.12,.46,.60)); d=min(d,length(p+vec3(0,2.2,0))-.27);
 return U(vec2(d,4.),vec2(cyl(p+vec3(0,.27,0),.90,.95),uGlow>.5?5.:2.));
}
vec2 wheel(vec3 p){
 float d=torZ(p,1.92,.30); float a=atan(p.y,p.x),k=mod(a+.31416,.62832)-.31416; float r=length(p.xy); d=smin(d,length(vec3(r*cos(k)-2.14,r*sin(k),p.z))-.24,.16);
 vec3 q=p; for(int i=0;i<3;i++){d=smin(d,max(length(q.yz)-mix(.24,.15,clamp(abs(q.x)/1.8,0.,1.)),abs(q.x)-1.85),.12); q.xy*=rot(1.0472);}
 float hub=min(cyl(p.xzy,.62,.30),length(p-vec3(0,0,.30))-.36); return U(vec2(d,3.),vec2(hub,4.));
}
vec2 map(vec3 p){p.y-=20.; vec2 r=uKind<.5?lamp(p):wheel(p); r.x*=.9; return r;}
vec2 emit(vec3 p,float m){p.y-=20.; if(m>4.5&&m<5.5){float s=p.x-.24*sin(p.y*4.0+.8),y=p.y+.3; return vec2(.30+1.05*exp(-s*s*14.)*smoothstep(.95,.2,abs(y))+.35*exp(-p.x*p.x*2.4),0.);} return vec2(0.);}`;
export const uniforms = () => ({ uKind: { value: 0 }, uGlow: { value: 0 } });
export function pose(U, name, u, i) {
  const lit = name === 'lantern'; U.uKind.value = name === 'valve' ? 1 : 0; U.uGlow.value = lit ? 1 : 0; U.uLightA.value.set(0, 19.7, lit ? .4 : -60); U.uLightB.value.set(0, 60, 0);
  TAPES.find((t) => t.name === name).info = [{ glow: [lit ? 1.15 : 0, 0], a: [0, 19.7], b: [0, 60], ph: 0, trail: 0, fade: 0, burst: 0 }];
}
{ const s = { value: { set() {} } }; for (const t of TAPES) pose({ uKind: {}, uGlow: {}, uLightA: s, uLightB: s }, t.name, 0, 0); }
