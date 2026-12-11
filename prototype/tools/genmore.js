// Level 4–9 – deterministische Kartenentwürfe
const W=61,H=41,NX=12,NY=8,OX=2,OY=2,P=5;
function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
const nodeX=i=>OX+P*i,nodeY=j=>OY+P*j;
function grid(ch){return [...Array(H)].map((_,y)=>[...Array(W)].map((_,x)=>(x===0||y===0||x===W-1||y===H-1)?'#':ch));}
function carver(g){return (x0,y0,x1,y1,ch='.')=>{for(let y=Math.min(y0,y1);y<=Math.max(y0,y1);y++)for(let x=Math.min(x0,x1);x<=Math.max(x0,x1);x++)if(x>0&&y>0&&x<W-1&&y<H-1)g[y][x]=ch;};}
function maze(seed,start,loops){
  const R=rng(seed),g=grid('#'),carve=carver(g);
  const seen=new Set([start.join(',')]),edges=[],st=[start];
  while(st.length){const [i,j]=st[st.length-1];const nb=[[1,0],[-1,0],[0,1],[0,-1]].map(([a,b])=>[i+a,j+b]).filter(([a,b])=>a>=0&&b>=0&&a<NX&&b<NY&&!seen.has(a+','+b));
    if(!nb.length){st.pop();continue;}const n=nb[Math.floor(R()*nb.length)];seen.add(n.join(','));edges.push([[i,j],n]);st.push(n);}
  for(let k=0;k<loops;k++){const i=Math.floor(R()*(NX-1)),j=Math.floor(R()*(NY-1));edges.push([[i,j],R()<.5?[i+1,j]:[i,j+1]]);}
  for(let i=0;i<NX;i++)for(let j=0;j<NY;j++)carve(nodeX(i),nodeY(j),nodeX(i)+2,nodeY(j)+2);
  for(const [[i,j],[a,b]] of edges)carve(nodeX(Math.min(i,a)),nodeY(Math.min(j,b)),nodeX(Math.max(i,a))+2,nodeY(Math.max(j,b))+2);
  return {g,carve};
}
const out={};
// L4 Zentrum: Basis in der Mitte, Gänge in alle Richtungen, vier Ecken
{ const {g,carve}=maze(61,[6,4],10); carve(26,17,34,23); out.L4={g,base:[30,20],note:'Zentrum'}; }
// L5 Spirale: Basis in der Mitte, Gang 3 breit, Wand 2 dick
{ const g=grid('#'),carve=carver(g);
  let x=30,y=20,len=4,dir=0;const D=[[1,0],[0,1],[-1,0],[0,-1]];const path=[[x,y]];
  outer: for(let k=0;k<40;k++){for(let rep=0;rep<2;rep++){const [dx,dy]=D[dir];
      const nx=x+dx*len,ny=y+dy*len;if(nx<3||ny<3||nx>57||ny>37){ // bis zum Rand verlängern und Schluss
        const ex=Math.max(3,Math.min(57,nx)),ey=Math.max(3,Math.min(37,ny));carve(Math.min(x,ex)-1,Math.min(y,ey)-1,Math.max(x,ex)+1,Math.max(y,ey)+1);x=ex;y=ey;path.push([x,y]);break outer;}
      carve(Math.min(x,nx)-1,Math.min(y,ny)-1,Math.max(x,nx)+1,Math.max(y,ny)+1);x=nx;y=ny;path.push([x,y]);dir=(dir+1)%4;}
    len+=5;}
  out.L5={g,base:[30,20],end:[x,y],note:'Spirale'}; }
// L6 Minenfeld: offene Fläche, versetzte Gefahrenzonen
{ const g=grid('.');const danger=[];
  for(let row=0;row<5;row++){const y=7+row*7;const off=(row%2)?4:0;for(let x=8+off;x<=54;x+=8)danger.push([x,y]);}
  out.L6={g,base:[3,38],danger,note:'Minenfeld'}; }
// L7 Kammern: vier Räume, verbunden durch Engpässe (1 Feld breit)
{ const g=grid('.'),carve=carver(g);
  for(const x0 of [15,30,45]){carve(x0,1,x0+1,39,'#');}
  g[33][15]='.';g[33][16]='.'; g[7][30]='.';g[7][31]='.'; g[33][45]='.';g[33][46]='.';
  // ein paar Inseln in den Räumen
  carve(6,12,9,16,'#');carve(20,22,25,26,'#');carve(35,10,40,13,'#');carve(36,26,39,30,'#');carve(50,18,54,22,'#');
  out.L7={g,base:[5,35],necks:[[15,33],[16,33],[30,7],[31,7],[45,33],[46,33]],note:'Kammern'}; }
// L8 Zwei Quellen: Labyrinth, Basis unten mittig
{ const {g,carve}=maze(83,[6,7],8); carve(28,36,32,39); out.L8={g,base:[30,38],note:'Zwei Quellen'}; }
// L9 Ernte: keine Innenwände, Totenschädel aus Wänden in der Mitte, Basis in der Ecke
{ const g=grid('.');
  const skull=[
"ooooo#############ooooo",
"ooo###...........###ooo",
"oo##...............##oo",
"o##.................##o",
"o#...................#o",
"##...................##",
"#.....................#",
"#..#####.......#####..#",
"#..#####.......#####..#",
"#..#####...#...#####..#",
"##..###...###...###..##",
"o#.......#####.......#o",
"o##.................##o",
"oo##...............##oo",
"ooo#.#.#.#.#.#.#.#.#ooo",
"ooo#.#.#.#.#.#.#.#.#ooo"];
  const X0=19,Y0=12;skull.forEach((r,dy)=>[...r].forEach((ch,dx)=>{if(ch==='#')g[Y0+dy][X0+dx]='#';}));
  out.L9={g,base:[2,38],skull:[X0,Y0],note:'Ernte'}; }
for(const k in out){out[k].map=out[k].g.map(r=>r.join(''));delete out[k].g;}
require('fs').writeFileSync('levels_more_raw.json',JSON.stringify(out));
for(const k of ['L5','L7','L9']){console.log(k);console.log(out[k].map.join('\n'));}
console.log('L5 Ende',out.L5.end);
