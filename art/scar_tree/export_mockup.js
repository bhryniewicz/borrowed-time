// Eksport grafik M3 z makiet systemu designu (D56: system = źródło prawdy o wyglądzie).
// Czyta kod rysujący z docs/grafika/makiety_html/ScreenScarTree.html i ScreenLifeSummary.html
// (kopia 1:1 widoków systemu, sprawdzone diffem 02.11.2026), wykonuje go bez przeglądarki
// i wypisuje JSON: siatki ikon 26×26 (24×24 + obrys), tło świata drzewa 720×700, kształty węzłów
// × stany, tło podsumowania 640×360 i klepsydry „deszczu”. Kolory jako nazwy tokenów.
// Uruchamia art/scar_tree/gen_scar_tree.py – nie wołaj ręcznie.
'use strict';
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');

function scriptOf(file) {
  const html = fs.readFileSync(path.join(ROOT, 'docs/grafika/makiety_html', file), 'utf8');
  const a = html.indexOf('(function(){');
  return html.slice(a + '(function(){'.length);
}
const STUB = 'var React={createElement:function(){return null}},window={BorrowedTime:{}},' +
  'document={documentElement:{}},getComputedStyle=function(){return {getPropertyValue:function(){return ""}}},' +
  'performance={now:function(){return 0}};\n';

// ---------------------------------------------------------------- Drzewo Blizn
let st = scriptOf('ScreenScarTree.html');
st = st.slice(0, st.indexOf('/* ---------- interfejs'));
// dodatkowa ikona (nie ma jej w makiecie): Deeper Pockets – D18 (zastępuje Loaded Help)
const EXTRA = `
ICON24.dp=function(G){
 G.rect(4,3,6,11,'e');G.rect(9,1,6,12,'w');G.rect(14,3,6,11,'r');
 G.poly([[2,11],[22,11],[20,23],[4,23]],'d');
 G.shade();
 G.rect(16,5,2,2,'s');G.rect(11,3,2,1,'f');G.rect(11,5,2,1,'f');G.rect(6,5,2,1,'f');
 G.line(4,13,20,13,'s');for(var i=5;i<20;i+=3)G.set(i,15,'s');
 G.rect(11,17,2,3,'w');G.rect(10,18,4,1,'w');};
// Q-063 (D17b): ikony zamienników wolnych węzłów
ICON24.co=function(G){/* Chalk Outline: obrys Maszyny kredą na kaflu posadzki + kreda */
 G.poly([[1,15],[12,9],[23,15],[12,21]],'p');G.line(15,7,21,1,'w',3);
 G.shade();
 G.line(5,15,12,11.5,'w');G.line(12,11.5,19,15,'w');G.line(19,15,12,18.5,'w');G.line(12,18.5,5,15,'w');
 G.set(12,13,'e');G.set(11,15,'e');G.set(13,15,'e');G.set(12,17,'e');G.set(14,9,'e');G.set(12,8,'e');G.set(16,10,'e');};
ICON24.rs=function(G){/* Ripe Sinners: nabrzmiały worek zszyty strupem, kropla krwi */
 G.ell(11,15,9,8,'d');G.poly([[9,2],[13,2],[13,7],[9,7]],'d');
 G.shade();
 G.rect(8,6,6,2,'s');G.line(11,9,11,21,'s');for(var i=10;i<21;i+=3)G.line(10,i,12,i,'s');
 G.set(7,11,'f');G.set(6,12,'f');G.poly([[20,15],[22,19],[21,21],[19,21],[18,19]],'r');G.set(20,18,'R');};
ICON24.pb=function(G){/* Prayer Bones: skrzyżowane kości i różaniec łaski */
 G.line(5,19,19,5,'w',2.5);G.line(5,5,19,19,'w',2.5);
 [[4,4],[20,4],[4,20],[20,20]].forEach(function(p){G.disc(p[0],p[1],2.6,'w');});
 G.shade();
 for(var i=0;i<10;i++){var a=i*Math.PI/5+0.3;G.set(12+Math.cos(a)*7,12+Math.sin(a)*7,'g');}
 G.rect(11,20,2,4,'G');G.rect(10,21,4,1,'G');};
ICON24.tg=function(G){/* Turned Glass: odwrócona klepsydra (piasek u góry), kropla krwi w szyjce, strzałka obrotu */
 hourglass(G,2,1,1.2);
 G.shade();
 var X=function(v){return 2+v*1.2;},Y=function(v){return 1+v*1.2;};
 G.poly([[X(1.4),Y(2)],[X(6),Y(7.6)],[X(10.6),Y(2)]],'f');G.line(X(2),Y(2.4),X(4.6),Y(5.5),'e');
 G.set(X(6)-0.5,Y(9),'r');G.set(X(6)-0.5,Y(10),'r');G.poly([[X(5),Y(15.4)],[X(7),Y(15.4)],[X(6),Y(13.8)]],'r');
 G.arc(12,12,11.5,1.5,-70,40,'e');G.poly([[19,17],[23,16],[22,20]],'e');};
`;
const LETTOK = {k:'void',w:'bone',e:'bone-shade',f:'flesh',d:'flesh-dark',r:'blood',R:'alarm',s:'scab',g:'grace',G:'grace-dark',a:'ash-light',p:'panel',v:'void-2'};
const out = {};
const fn = new Function(STUB + st + EXTRA + `
 var names=Object.keys(ICON24),icons={};names.forEach(function(n){icons[n]=buildIcon24(n);});
 makeBg();
 function bufTok(b){var rev={};Object.keys(C).forEach(function(k){rev[C[k].join(',')]=k;});
  var rows=[];for(var y=0;y<b.h;y++){var r=[];for(var x=0;x<b.w;x++){var i=(y*b.w+x)*4;r.push(b.d[i+3]?rev[b.d[i]+','+b.d[i+1]+','+b.d[i+2]]:null);}rows.push(r);}return rows;}
 var bg=new Buf(W,H,BG);
 var CELL=56,states=['owned','open','poor','locked','flash'],nodes={};
 ORDER.forEach(function(id){var n=N[id],row=[];states.forEach(function(s){var b=new Buf(CELL,CELL),m=Object.assign({},n,{x:27,y:27});
   if(s==='flash')drawNode(b,m,'owned',true);else drawNode(b,m,s,false);row.push(bufTok(b));});
  nodes[id]={kind:n.kind,shape:n.shape,r:n.r,x:n.x,y:n.y,icon:n.icon,name:n.name,frames:row};});
 return {icons:icons,bg:bufTok(bg),nodes:nodes,cell:CELL,states:states,
  branches:BR.map(function(b){return {id:b.id,name:b.name,a:b.a,col:b.col,tint:b.tint,emb:b.emb};})};`);
Object.assign(out, {scar_tree: fn(), letters: LETTOK});

// ---------------------------------------------------------------- Koniec życia
let ls = scriptOf('ScreenLifeSummary.html');
ls = ls.slice(0, ls.indexOf('/* ---------- cząstki'));
const fn2 = new Function(STUB + ls + `
 makeBg();var rev={};Object.keys(C).forEach(function(k){rev[C[k].join(',')]=k;});
 var rows=[];for(var y=0;y<H;y++){var r=[];for(var x=0;x<W;x++){var i=(y*W+x)*4;r.push(rev[BG[i]+','+BG[i+1]+','+BG[i+2]]);}rows.push(r);}
 // klepsydry deszczu: klatka 0 (obrót 0°) w trzech warstwach; stamp() z makiety w skali 1
 function st1(g,mode){var hh=g.length,ww=g[0].length,o=[];
  function at(x,y){return x>=0&&y>=0&&x<ww&&y<hh&&g[y][x]!=='.';}
  for(var y=-1;y<=hh;y++){var r=[];for(var x=-1;x<=ww;x++){var c=null;
   if(at(x,y)){c=mode==='far'?'scab':mode==='mid'?(g[y][x]==='f'?'scab':'ink'):MAP[g[y][x]];}
   else if(mode!=='far'&&(at(x+1,y)||at(x-1,y)||at(x,y+1)||at(x,y-1)))c=mode==='mid'?'scab':'void';
   r.push(c);}o.push(r);}return o;}
 var rain={};[['big',BIG],['small',SMALL]].forEach(function(p){['far','mid','near'].forEach(function(m){rain[p[0]+'_'+m]=st1(p[1],m);});});
 return {bg:rows,rain:rain};`);
out.life_summary = fn2();

process.stdout.write(JSON.stringify(out));
