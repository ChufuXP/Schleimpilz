// Kundiger Spieler: lockt über Wegpunkte entlang des kürzesten Wegs zum nächsten Ziel
const S=require('./sim.js');
const base=JSON.parse(JSON.stringify(S.CONFIG));
function run(over,order,maxT=+(process.env.MAXT||2500)){
  Object.assign(S.CONFIG,base,over);
  const LV=S.LEVELS[+(process.env.LV||0)];const g=S.createGame({...LV,sporeE:over.sporeE||LV.sporeE},1);
  const first={};g.cells.forEach((c,i)=>{if(c.cluster&&first[c.cluster]===undefined)first[c.cluster]=i;});
  const reached={};let k=0,peak=0,peakT=0;
  function pathTo(t){const prev=new Map([[t,-1]]),q=[t];const ok=j=>!process.env.SAFE||!g.cells[j].danger||g.cells[j].food>0;while(q.length){const x=q.shift();for(const j of g.nb[x])if(!prev.has(j)&&ok(j)){prev.set(j,x);q.push(j);}}if(process.env.SAFE)for(const i of g.cells.keys())if(!prev.has(i)&&!g.cells[i].wall){} return prev;}
  const prevCache={};
  while(g.status==='running'&&g.tick<maxT){
    g.cells.forEach((c,i)=>{if(c.cluster&&g.pilz.has(i)&&!reached[c.cluster])reached[c.cluster]=g.tick;});
    while(k<order.length&&reached[order[k]])k++;
    if(k<order.length){
      const t=first[order[k]];const prev=prevCache[t]||(prevCache[t]=pathTo(t));
      // nächstes Pilzfeld zum Ziel (entlang Wegbaum), dann 6 Schritte weiter Richtung Ziel
      let best=-1,bd=1e9;for(const i of g.pilz.keys()){let d=0,x=i;while(x!==t&&x!==-1&&d<400){x=prev.get(x);d++;}if(d<bd){bd=d;best=i;}}
      let x=best;for(let s=0;s<(+process.env.STEP||3)&&x!==t;s++)x=prev.get(x);
      g.lures=[x];
    } else g.lures=[];
    S.tick(g);
    if(process.env.V&&g.tick%20===0){const L=g.lures[0];console.log(g.tick,'cells',g.pilz.size,'budget',g.budget.toFixed(1),'net',g.info.net.toFixed(2),'grown',g.info.grown,'mig',g.info.migrating,'marks',g.marks.size,'lure',L!==undefined?g.cells[L].c+','+g.cells[L].r:'-','baseE',g.pilz.get(g.base).e.toFixed(0),'baseB',g.pilz.get(g.base).b.toFixed(0));}
    if(g.pilz.has(g.base)){const e=g.pilz.get(g.base).e;if(e>peak){peak=e;peakT=g.tick;}}
    if(g.sporeReady)S.formSpores(g);
  }
  return `${g.status.padEnd(7)} t=${String(g.tick).padStart(4)} peak=${peak.toFixed(0)}@${peakT} ${Object.entries(reached).map(([a,b])=>a+b).join(' ')}`;
}
let runs=JSON.parse(process.argv[2]);
if(process.env.AUTO){ // Reihenfolgen automatisch: nach Entfernung, mit/ohne G
  const LV=S.LEVELS[+(process.env.LV||0)];const g=S.createGame(LV,1);
  const d=new Map([[g.base,0]]),q=[g.base];while(q.length){const k=q.shift();for(const j of g.nb[k])if(!d.has(j)){d.set(j,d.get(k)+1);q.push(j);}}
  const cd={};g.cells.forEach((c,i)=>{if(c.cluster)cd[c.cluster]=Math.min(cd[c.cluster]??1e9,d.get(i));});
  const byD=Object.keys(cd).sort((a,b)=>cd[a]-cd[b]);
  const sp=JSON.parse(process.env.AUTO);
  const gIdx=byD.indexOf('G');
  runs=[[sp,byD.filter(c=>c!=='G'||true).filter(c=>cd[c]<=cd.G)],[sp,byD.filter(c=>c!=='G')],[sp,[]]];
}
for(const [over,order] of runs)console.log(JSON.stringify(over),order.join(''),'\n  ',run(over,order));
