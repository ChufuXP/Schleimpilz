const fs=require('fs');
const html=fs.readFileSync(require('path').join(__dirname,'..','schleimpilz.html'),'utf8');
const code=html.split('// ==SIM-START==')[1].split('// ==SIM-END==')[0];
module.exports=new Function(code+'\nreturn {CONFIG,LEVEL1,LEVELS,createGame,tick,togglePoint,placeSnack,formSpores,baseComponent,components,totals,cap};')();
