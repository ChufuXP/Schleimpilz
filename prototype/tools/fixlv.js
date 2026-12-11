// Nachbearbeitung: zu schmale Reste (nicht in einem offenen 3x3-Block) zu Wand, Unerreichbares zu Wand
const L=require('./levels_raw.json');
const DE=[[1,0],[-1,0],[-1,-1],[0,-1],[-1,1],[0,1]],DO=[[1,0],[-1,0],[0,-1],[1,-1],[0,1],[1,1]];
function fix(lv,keep=[]){
  const m=lv.map.map(r=>r.split(''));const H=m.length,W=m[0].length;
  const keepS=new Set(keep.map(([x,y])=>x+','+y));keepS.add(lv.base.join(','));
  const open=(x,y)=>m[y][x]!=='#';
  let changed=true;
  while(changed){changed=false;
    for(let y=1;y<H-1;y++)for(let x=1;x<W-1;x++){if(!open(x,y)||keepS.has(x+','+y))continue;let ok=false;
      for(let dy=-2;dy<=0&&!ok;dy++)for(let dx=-2;dx<=0&&!ok;dx++){let all=true;for(let a=0;a<3&&all;a++)for(let b=0;b<3&&all;b++){const X=x+dx+a,Y=y+dy+b;if(X<0||Y<0||X>=W||Y>=H||!open(X,Y))all=false;}if(all)ok=true;}
      if(!ok){m[y][x]='#';changed=true;}}}
  // Erreichbarkeit
  const nb=(x,y)=>((y&1)?DO:DE).map(([a,b])=>[x+a,y+b]).filter(([a,b])=>a>=0&&b>=0&&a<W&&b<H&&open(a,b));
  const d=new Map([[lv.base.join(','),0]]),q=[lv.base];
  while(q.length){const [x,y]=q.shift();for(const [a,b] of nb(x,y)){const k=a+','+b;if(!d.has(k)){d.set(k,d.get(x+','+y)+1);q.push([a,b]);}}}
  let removed=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(open(x,y)&&!d.has(x+','+y)){m[y][x]='#';removed++;}
  return {map:m.map(r=>r.join('')),base:lv.base,dist:d,removed,nb,W,H};
}
const r2=fix(L.L2), r3=fix(L.L3,L.L3.neck);
console.log('L2 unreachable removed',r2.removed,'open',r2.dist.size);console.log(r2.map.join('\n'));
console.log('L3 unreachable removed',r3.removed,'open',r3.dist.size);console.log(r3.map.join('\n'));
require('fs').writeFileSync('levels_fixed.json',JSON.stringify({L2:{map:r2.map,base:r2.base},L3:{map:r3.map,base:r3.base,neck:L.L3.neck}}));
