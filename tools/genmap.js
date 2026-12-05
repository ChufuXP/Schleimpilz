// Fester Kartenentwurf Level 1 (deterministisch)
const W=61,H=41;
function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
const R=rng(+process.argv[2]||7);
const g=[...Array(H)].map(()=>Array(W).fill('#'));
const NX=12,NY=8, OX=2, OY=2, P=5;
const nodeX=i=>OX+P*i, nodeY=j=>OY+P*j;
function carve(x0,y0,x1,y1){for(let y=Math.min(y0,y1);y<=Math.max(y0,y1);y++)for(let x=Math.min(x0,x1);x<=Math.max(x0,x1);x++)if(x>0&&y>0&&x<W-1&&y<H-1)g[y][x]='.';}
// Labyrinth per DFS
const seen=new Set(),edges=[];
const stack=[[0,4]];seen.add("0,4");
while(stack.length){const [i,j]=stack[stack.length-1];
  const nb=[[1,0],[-1,0],[0,1],[0,-1]].map(([a,b])=>[i+a,j+b]).filter(([a,b])=>a>=0&&b>=0&&a<NX&&b<NY&&!seen.has(a+','+b));
  if(!nb.length){stack.pop();continue;}
  const n=nb[Math.floor(R()*nb.length)];seen.add(n.join(','));edges.push([[i,j],n]);stack.push(n);}
// Zusatzverbindungen (Schleifen)
for(let k=0;k<10;k++){const i=Math.floor(R()*(NX-1)),j=Math.floor(R()*(NY-1));const n=R()<.5?[i+1,j]:[i,j+1];edges.push([[i,j],n]);}
for(let i=0;i<NX;i++)for(let j=0;j<NY;j++)carve(nodeX(i),nodeY(j),nodeX(i)+2,nodeY(j)+2);
for(const [[i,j],[a,b]] of edges)carve(nodeX(Math.min(i,a)),nodeY(Math.min(j,b)),nodeX(Math.max(i,a))+2,nodeY(Math.max(j,b))+2);
// Freiflächen 8x8 (2x2 Knoten)
const rooms=[[2,1],[5,5],[9,1],[8,5],[3,6],[6,2]];
for(const [i,j] of rooms)carve(nodeX(i),nodeY(j),nodeX(i+1)+2,nodeY(j+1)+2);
// Eingang/Basis links Mitte
const by=nodeY(4)+1; carve(1,by-1,OX,by+1); g[by][1]='S';
console.log(JSON.stringify(g.map(r=>r.join(''))));
