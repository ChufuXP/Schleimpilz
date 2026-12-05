// Erzeugt Level 2 (große Freifläche) und Level 3 (Engpass) – deterministisch
const W=61,H=41,NX=12,NY=8,OX=2,OY=2,P=5;
function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
const nodeX=i=>OX+P*i,nodeY=j=>OY+P*j;
function maze(seed,startNode,loops){
  const R=rng(seed);const g=[...Array(H)].map(()=>Array(W).fill('#'));
  const carve=(x0,y0,x1,y1)=>{for(let y=Math.min(y0,y1);y<=Math.max(y0,y1);y++)for(let x=Math.min(x0,x1);x<=Math.max(x0,x1);x++)if(x>0&&y>0&&x<W-1&&y<H-1)g[y][x]='.';};
  const seen=new Set([startNode.join(',')]),edges=[],st=[startNode];
  while(st.length){const [i,j]=st[st.length-1];const nb=[[1,0],[-1,0],[0,1],[0,-1]].map(([a,b])=>[i+a,j+b]).filter(([a,b])=>a>=0&&b>=0&&a<NX&&b<NY&&!seen.has(a+','+b));
    if(!nb.length){st.pop();continue;}const n=nb[Math.floor(R()*nb.length)];seen.add(n.join(','));edges.push([[i,j],n]);st.push(n);}
  for(let k=0;k<loops;k++){const i=Math.floor(R()*(NX-1)),j=Math.floor(R()*(NY-1));edges.push([[i,j],R()<.5?[i+1,j]:[i,j+1]]);}
  for(let i=0;i<NX;i++)for(let j=0;j<NY;j++)carve(nodeX(i),nodeY(j),nodeX(i)+2,nodeY(j)+2);
  for(const [[i,j],[a,b]] of edges)carve(nodeX(Math.min(i,a)),nodeY(Math.min(j,b)),nodeX(Math.max(i,a))+2,nodeY(Math.max(j,b))+2);
  return {g,carve,R};
}
const out={};
// ---------- Level 2: große Freifläche in der Mitte ----------
{
  const {g,carve}=maze(31,[5,7],8);
  // Freifläche ca. 30x20
  carve(16,11,45,30);
  // Basis unten mittig
  carve(28,36,32,39); g[38][30]='S';
  out.L2={g,base:[30,38]};
}
// ---------- Level 3: Engpass (1 Feld breit) als Abkürzung ----------
{
  const {g,carve}=maze(47,[5,7],4);
  // Zielraum oben rechts abschotten: x 44..59, y 1..16
  for(let y=1;y<=16;y++)for(let x=44;x<=59;x++)g[y][x]='#';
  carve(47,2,58,13);                      // Zielraum (12x12)
  carve(38,2,46,4);                       // breiter Eingang links oben (Umweg über die obere Reihe)
  g[14][52]='.'; g[15][52]='.'; g[16][52]='.';   // Engpass: 1 Feld breit, 3 Felder lang
  carve(43,17,56,19);                     // Vorplatz unter dem Engpass, an den Gang angeschlossen
  carve(28,36,32,39); g[38][30]='S';
  out.L3={g,base:[30,38],neck:[[52,14],[52,15],[52,16]]};
}
for(const k in out)out[k].map=out[k].g.map(r=>r.join(''));
require('fs').writeFileSync('levels_raw.json',JSON.stringify({L2:{map:out.L2.map,base:out.L2.base},L3:{map:out.L3.map,base:out.L3.base,neck:out.L3.neck}}));
for(const k in out){console.log(k);console.log(out[k].map.join('\n'));}
