const L=require('./levels_fixed.json');
const DE=[[1,0],[-1,0],[-1,-1],[0,-1],[-1,1],[0,1]],DO=[[1,0],[-1,0],[0,-1],[1,-1],[0,1],[1,1]];
function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
const hexd=(a,b,p,q)=>{const ax=a-(b-(b&1))/2,az=b,ay=-ax-az,bx=p-(q-(q&1))/2,bz=q,by=-bx-bz;return Math.max(Math.abs(ax-bx),Math.abs(ay-by),Math.abs(az-bz));};
function place(lv,seed,opt){
  const m=lv.map;const H=m.length,W=m[0].length;const R=rng(seed);
  const open=(x,y)=>x>=0&&y>=0&&x<W&&y<H&&m[y][x]!=='#';
  const nb=(x,y)=>((y&1)?DO:DE).map(([a,b])=>[x+a,y+b]).filter(([a,b])=>open(a,b));
  const d=new Map([[lv.base.join(','),0]]),q=[lv.base];
  while(q.length){const [x,y]=q.shift();for(const [a,b] of nb(x,y)){const k=a+','+b;if(!d.has(k)){d.set(k,d.get(x+','+y)+1);q.push([a,b]);}}}
  const food=[];const used=new Set();const centers=[];
  function cluster(name,x,y,size,energyFn){
    const cells=[[x,y]];const set=new Set([x+','+y]);let guard=0;
    while(cells.length<size&&guard++<200){const [cx,cy]=cells[Math.floor(R()*cells.length)];const o=nb(cx,cy).filter(([a,b])=>!set.has(a+','+b)&&!used.has(a+','+b));if(!o.length)continue;const p=o[Math.floor(R()*o.length)];cells.push(p);set.add(p.join(','));}
    cells.forEach(([a,b],n)=>{used.add(a+','+b);food.push([a,b,energyFn(n),name]);});centers.push([x,y]);
  }
  // großes Vorkommen
  const [bx,by]=opt.big;cluster('G',bx,by,6,n=>[3000,8000,5000,4000,6000,4000][n]);
  // Wegnahrung an Zielentfernungen
  const names='ZIAYBCLEFHDKJ'.split('');const sizes=[1,2,1,1,2,4,2,1,5,4,3,1,6];
  // Entfernung zum großen Vorkommen (für Wegnahrung entlang des Weges)
  const dg=new Map([[opt.big.join(','),0]]),qg=[opt.big];
  while(qg.length){const [x,y]=qg.shift();for(const [a,b] of nb(x,y)){const k=a+','+b;if(!dg.has(k)){dg.set(k,dg.get(x+','+y)+1);qg.push([a,b]);}}}
  const best=d.get(opt.big.join(','));
  opt.dists.forEach((td,n)=>{
    const onRoute=n<(opt.routeCount||0);
    const cand=[...d].filter(([k,v])=>Math.abs(v-td)<=2&&(!onRoute||v+dg.get(k)<=best+(opt.routeSlack||4))).map(([k])=>k.split(',').map(Number))
      .filter(([x,y])=>!used.has(x+','+y)&&centers.every(([cx,cy])=>hexd(x,y,cx,cy)>=7)&&hexd(x,y,lv.base[0],lv.base[1])>=3&&!(opt.avoid&&opt.avoid(x,y)));
    if(!cand.length){console.log('kein Platz für',td);return;}
    const [x,y]=cand[Math.floor(R()*cand.length)];
    cluster(names[n],x,y,sizes[n],()=>4*(30+10*Math.floor(R()*13)));
  });
  const fd=Object.entries(food.reduce((a,[x,y,e,c])=>{a[c]=a[c]||{e:0,d:1e9,n:0};a[c].e+=e;a[c].n++;a[c].d=Math.min(a[c].d,d.get(x+','+y));return a;},{}));
  console.log(fd.map(([c,v])=>`${c}:${v.n}F ${v.e}E @${v.d}`).join('  '));
  console.log('Wegnahrung',food.filter(f=>f[3]!=='G').reduce((s,f)=>s+f[2],0),'G',food.filter(f=>f[3]==='G').reduce((s,f)=>s+f[2],0));
  return {map:m,base:lv.base,food,danger:opt.danger};
}
// L2: fernster Punkt bestimmen
function farthest(lv){const m=lv.map;const H=m.length,W=m[0].length;const open=(x,y)=>x>=0&&y>=0&&x<W&&y<H&&m[y][x]!=='#';
  const nb=(x,y)=>((y&1)?DO:DE).map(([a,b])=>[x+a,y+b]).filter(([a,b])=>open(a,b));
  const d=new Map([[lv.base.join(','),0]]),q=[lv.base];while(q.length){const [x,y]=q.shift();for(const [a,b] of nb(x,y)){const k=a+','+b;if(!d.has(k)){d.set(k,d.get(x+','+y)+1);q.push([a,b]);}}}
  return [...d].sort((a,b)=>b[1]-a[1]).slice(0,3);}
console.log('L2 fernste',farthest(L.L2),'L3 fernste',farthest(L.L3));
const out={};
out.L2=place(L.L2,11,{big:[3,3],dists:[4,12,22,32,42,52,62,25,40,55],routeCount:7,routeSlack:4,danger:[[30,20],[8,8]]});
out.L3=place(L.L3,13,{big:[54,7],dists:[4,12,20,28,36,44,52,60,70,80,90],danger:JSON.parse(process.env.DAN3||'[[33,22],[42,3]]'),avoid:(x,y)=>x>=47&&y<=13});
require('fs').writeFileSync('levels_full.json',JSON.stringify(out));
