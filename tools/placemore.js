const L=require('./levels_more_raw.json');
const DE=[[1,0],[-1,0],[-1,-1],[0,-1],[-1,1],[0,1]],DO=[[1,0],[-1,0],[0,-1],[1,-1],[0,1],[1,1]];
function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
const hexd=(a,b,p,q)=>{const ax=a-(b-(b&1))/2,az=b,ay=-ax-az,bx=p-(q-(q&1))/2,bz=q,by=-bx-bz;return Math.max(Math.abs(ax-bx),Math.abs(ay-by),Math.abs(az-bz));};
function place(key,seed,opt){
  const lv=L[key];const m=lv.map;const H=m.length,W=m[0].length;const R=rng(seed);
  const open=(x,y)=>x>=0&&y>=0&&x<W&&y<H&&m[y][x]!=='#';
  const nb=(x,y)=>((y&1)?DO:DE).map(([a,b])=>[x+a,y+b]).filter(([a,b])=>open(a,b));
  const bfs=s=>{const d=new Map([[s.join(','),0]]),q=[s];while(q.length){const [x,y]=q.shift();for(const [a,b] of nb(x,y)){const k=a+','+b;if(!d.has(k)){d.set(k,d.get(x+','+y)+1);q.push([a,b]);}}}return d;};
  const d=bfs(lv.base);
  let unreach=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(open(x,y)&&!d.has(x+','+y))unreach++;
  const food=[],used=new Set(),centers=[];
  function cluster(name,x,y,size,eFn){
    if(!open(x,y)){ // nächstes offenes Feld suchen
      let best=null,bd=1e9;for(const k of d.keys()){const [a,b]=k.split(',').map(Number);const h=hexd(a,b,x,y);if(h<bd&&!used.has(k)){bd=h;best=[a,b];}}[x,y]=best;}
    const cells=[[x,y]],set=new Set([x+','+y]);let guard=0;
    while(cells.length<size&&guard++<300){const [cx,cy]=cells[Math.floor(R()*cells.length)];const o=nb(cx,cy).filter(([a,b])=>!set.has(a+','+b)&&!used.has(a+','+b));if(!o.length)continue;const p=o[Math.floor(R()*o.length)];cells.push(p);set.add(p.join(','));}
    cells.forEach(([a,b],n)=>{used.add(a+','+b);food.push([a,b,eFn(n),name]);});centers.push([x,y]);
  }
  const bigs=opt.bigs||[];
  bigs.forEach(([name,x,y,size,total])=>{const base=[3,8,5,4,6,4].slice(0,size);const s=base.reduce((a,b)=>a+b,0);cluster(name,x,y,size,n=>Math.round(total*base[n]/s/10)*10);});
  const routeTo=bigs.length?bfs(food.find(f=>f[3]===bigs[0][0]).slice(0,2)):null;
  const best=routeTo?d.get(food.find(f=>f[3]===bigs[0][0]).slice(0,2).join(',')):0;
  const names='ZIAYBCLEFHDKJMNOPQRSTUVW'.split('');const sizes=opt.sizes||[1,2,1,1,2,4,2,1,5,4,3,1,6,2,3,1,2,3];
  (opt.dists||[]).forEach((td,n)=>{
    const onRoute=n<(opt.routeCount||0);
    const cand=[...d].filter(([k,v])=>Math.abs(v-td)<=2&&(!onRoute||(routeTo&&v+routeTo.get(k)<=best+(opt.routeSlack||4)))).map(([k])=>k.split(',').map(Number))
      .filter(([x,y])=>!used.has(x+','+y)&&centers.every(([cx,cy])=>hexd(x,y,cx,cy)>=(opt.spacing||7))&&hexd(x,y,lv.base[0],lv.base[1])>=3&&!(opt.avoid&&opt.avoid(x,y)));
    if(!cand.length){console.log(key,'kein Platz für',td);return;}
    const [x,y]=cand[Math.floor(R()*cand.length)];
    cluster(names[n],x,y,sizes[n%sizes.length],()=>opt.eCell?opt.eCell(R):4*(30+10*Math.floor(R()*13)));
  });
  (opt.extra||[]).forEach(([name,x,y,size,e])=>cluster(name,x,y,size,()=>e));
  const sum={};food.forEach(([x,y,e,c])=>{sum[c]=sum[c]||{e:0,n:0,d:1e9};sum[c].e+=e;sum[c].n++;sum[c].d=Math.min(sum[c].d,d.get(x+','+y));});
  console.log(key,lv.note,'unerreichbar',unreach,'|',Object.entries(sum).sort((a,b)=>a[1].d-b[1].d).map(([c,v])=>`${c}:${v.n}F/${v.e}@${v.d}`).join(' '));
  return {name:lv.note,map:m,base:lv.base,food,danger:opt.danger||[],harvestAll:!!opt.harvestAll};
}
const out={};
out.L4=place('L4',41,{bigs:[['G',3,3,6,30000]],extra:[['M1',57,3,5,300],['M2',3,37,5,300],['M3',57,37,5,300]],dists:[4,10,16,22,28,34,40,46,52],routeCount:4,danger:[[45,10],[15,30]],spacing:6});
out.L5=place('L5',42,{bigs:[['G',...L.L5.end,6,30000]],dists:[12,30,50,75,100,130,160,190,220],routeCount:9,routeSlack:6,danger:[[30,9]],spacing:6});
out.L6=place('L6',43,{bigs:[['G',56,3,6,30000]],dists:[6,14,22,30,38,46,54,62,70],routeCount:5,routeSlack:12,danger:L.L6.danger,spacing:6,avoid:(x,y)=>L.L6.danger.some(([a,b])=>hexd(x,y,a,b)<=2)});
out.L7=place('L7',44,{bigs:[['G',55,8,6,30000]],dists:[6,14,24,34,44,54,64,74],routeCount:6,routeSlack:10,danger:[[38,20]],spacing:6,avoid:(x,y)=>x>=47});
out.L8=place('L8',45,{bigs:[['G',3,3,6,15000],['H2',57,3,6,15000]],dists:[4,12,20,28,36,44,52,60,70],routeCount:4,danger:[[10,8],[50,8]],spacing:6});
out.L9=place('L9',46,{bigs:[['G',30,15,6,6000]],dists:[5,10,15,20,25,30,35,40,45,50,55,60,65,70],eCell:R=>100+50*Math.floor(R()*7),sizes:[1,2,3,1,2,1,3,2,1,2,3,1,2,1],danger:[[48,8],[12,10]],spacing:8,harvestAll:true,avoid:(x,y)=>x>=19&&x<=41&&y>=12&&y<=27});
require('fs').writeFileSync('levels_more.json',JSON.stringify(out));
