const { chromium } = require('playwright');
const ALL=require('./levels_full.json');const L=ALL[process.argv[2]];
const html=`<html><body style="margin:0;background:#14161a"><canvas id=c></canvas><script>
const L=${JSON.stringify(L)};const m=L.map,H=m.length,W=m[0].length,S=13,Q=Math.sqrt(3),M=10;
const c=document.getElementById('c');c.width=M*2+S*Q*(W+.5);c.height=M*2+S*(1.5*(H-1)+2);const x=c.getContext('2d');
x.fillStyle='#14161a';x.fillRect(0,0,c.width,c.height);
const ctr=(cc,r)=>[M+S*Q*(cc+.5*(r&1))+S*Q/2,M+S+S*1.5*r];
function hex(px,py,s){x.beginPath();for(let k=0;k<6;k++){const a=Math.PI/180*(60*k-30);k?x.lineTo(px+s*Math.cos(a),py+s*Math.sin(a)):x.moveTo(px+s*Math.cos(a),py+s*Math.sin(a));}x.closePath();}
const DE=[[1,0],[-1,0],[-1,-1],[0,-1],[-1,1],[0,1]],DO=[[1,0],[-1,0],[0,-1],[1,-1],[0,1],[1,1]];
const nb=(a,b)=>((b&1)?DO:DE).map(([p,q])=>[a+p,b+q]).filter(([p,q])=>p>=0&&q>=0&&p<W&&q<H&&m[q][p]!=='#');
const smell=new Map();
for(const [fx,fy,fe,fc] of L.food){const RAD=L.food.filter(f=>f[3]===fc).length;const d=new Map([[fx+','+fy,0]]);const qq=[[fx,fy]];while(qq.length){const [a,b]=qq.shift();const dd=d.get(a+','+b);if(dd>=RAD)continue;for(const [p,q] of nb(a,b)){const k=p+','+q;if(!d.has(k)){d.set(k,dd+1);qq.push([p,q]);}}}
 for(const [k,v] of d){const s=1-v/(RAD+1);smell.set(k,Math.max(smell.get(k)||0,s));}}
const hexd=(a,b,p,q)=>{const ax=a-(b-(b&1))/2,az=b,ay=-ax-az,bx=p-(q-(q&1))/2,bz=q,by=-bx-bz;return Math.max(Math.abs(ax-bx),Math.abs(ay-by),Math.abs(az-bz));};
for(let r=0;r<H;r++)for(let cc=0;cc<W;cc++){const [px,py]=ctr(cc,r);hex(px,py,S-.6);
 if(m[r][cc]==='#'){x.fillStyle='#0b0c0f';x.fill();continue;}
 x.fillStyle='#4a505c';x.fill();
 const sm=smell.get(cc+','+r);if(sm){x.fillStyle='rgba(108,196,108,'+(0.12+0.3*sm)+')';x.fill();}
 if(L.danger.some(([a,b])=>hexd(cc,r,a,b)<=2)){x.fillStyle='rgba(224,82,82,0.4)';x.fill();}}
for(const [fx,fy,e,n] of L.food){const [px,py]=ctr(fx,fy);hex(px,py,S-.6);x.fillStyle='#6cc46c';x.fill();}
const lab={};for(const [fx,fy,e,n] of L.food){(lab[n]=lab[n]||[]).push([fx,fy,e]);}
x.font='bold 12px system-ui';x.textAlign='center';x.textBaseline='middle';
for(const [n,cs] of Object.entries(lab)){const t=cs.reduce((s,v)=>s+v[2],0);const [px,py]=ctr(cs[0][0],cs[0][1]);x.fillStyle='#000a';x.fillRect(px-22,py-26,44,15);x.fillStyle='#fff';x.fillText(n+' '+t,px,py-18);}
const [bx,by]=ctr(L.base[0],L.base[1]);hex(bx,by,S-.6);x.fillStyle='#e8b33a';x.fill();x.fillStyle='#1a1a1a';x.fillText('B',bx,by);
for(const [a,b] of L.danger){const [px,py]=ctr(a,b);x.strokeStyle='#e05252';x.lineWidth=2;x.beginPath();x.arc(px,py,6,0,7);x.stroke();}
</script></body></html>`;
(async()=>{const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:2,viewport:{width:1400,height:900}});await p.setContent(html);
const el=await p.$('#c');await el.screenshot({path:process.argv[3]});await b.close();})();
