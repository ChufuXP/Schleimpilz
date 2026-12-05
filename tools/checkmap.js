const m=require(process.argv[2]);const H=m.length,W=m[0].length;
const open=(x,y)=>m[y][x]!=='#';
// Prefixsumme
const S=[...Array(H+1)].map(()=>Array(W+1).fill(0));
for(let y=0;y<H;y++)for(let x=0;x<W;x++)S[y+1][x+1]=S[y][x+1]+S[y+1][x]-S[y][x]+(open(x,y)?0:1);
const walls=(x0,y0,x1,y1)=>S[y1+1][x1+1]-S[y0][x1+1]-S[y1+1][x0]+S[y0][x0];
let bad=[];
for(let y0=0;y0<H;y0++)for(let x0=0;x0<W;x0++)for(let y1=y0+3;y1<H;y1++)for(let x1=x0+3;x1<W;x1++){
  const w=x1-x0+1,h=y1-y0+1; if(!((w>10&&h>3)||(h>10&&w>3)))continue;
  if(walls(x0,y0,x1,y1)===0)bad.push([x0,y0,w,h]);}
console.log('zu große Freiflächen (>10 und >3 breit):',bad.length,bad.slice(0,5));
// minimale Gangbreite: jede offene Zelle muss in einem offenen 3x3 Block liegen
let thin=0;for(let y=1;y<H-1;y++)for(let x=1;x<W-1;x++){if(!open(x,y))continue;let ok=false;
 for(let dy=-2;dy<=0&&!ok;dy++)for(let dx=-2;dx<=0&&!ok;dx++){const a=x+dx,b=y+dy;if(a>=0&&b>=0&&a+2<W&&b+2<H&&walls(a,b,a+2,b+2)===0)ok=true;}
 if(!ok)thin++;}
console.log('Felder ausserhalb 3x3-Blocks:',thin);
