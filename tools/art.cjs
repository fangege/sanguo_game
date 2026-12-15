const fs=require('fs'),{createCanvas}=require('@napi-rs/canvas'),world=require('./world'),d=require('../data/bashu.json'),cfg=require('../data/scenario.json')
require('./make.cjs')
const w=world(d),a={tw:1815,th:1072,point:c=>[67+c.x*82/w.A,67+c.z*82*.88/w.A]}
let H='#define MW '+a.tw+'\n#define MH '+a.th+'\n#define W '+w.W+'\n#define H '+w.H+'\n#define COUNT '+w.cells.size+'\n#define LAST '+cfg.limit+'\n'
let id=c=>c?c.p[0]+c.p[1]*w.W:-1,table=(name,rows)=>H+='static const int '+name+'['+rows.length+']['+rows[0].length+']={\n'+rows.map(r=>'{'+r.join(',')+'}').join(',\n')+'};\n'
const sites=Array.from(w.sites.values()),names=sites.map(c=>c.site.name),kinds=Object.keys(d.tiles)
table('cells',Array.from(w.cells.values(),c=>[...a.point(c).map(Math.round),w.land(c)?c.mp:0,sites.indexOf(c),kinds.indexOf(c.code)]))
table('adj',Array.from(w.cells.values(),c=>w.neighbors(c).map(id).concat(Array(6).fill(-1)).slice(0,6)))
table('costs',Array.from(w.cells.values(),c=>w.neighbors(c).map(n=>isFinite(w.cost(c,n))?w.cost(c,n):0).concat(Array(6).fill(0)).slice(0,6)))
H+='#define SITES '+sites.length+'\n'
table('bases',sites.map(c=>[id(c),{city:1,gate:2,port:3}[c.site.type],({wei:1,shu:2,wu:3})[d.strategy.owners[c.site.id]]||0,cfg.garrison[c.site.id]]))
table('troops',[...cfg.units,...cfg.field].map(u=>[id(w.get(u.at)),u.men,u.max||0]))
H+='static const int goals[3]={'+cfg.goals.map(g=>sites.indexOf(w.sites.get(g))).join(',')+'};\n'
for(let [k,v] of Object.entries(cfg.action))H+='#define RULE_'+k+' '+Math.round(v<1?v*100:v)+'\n'
const armies=[...cfg.units,...cfg.field]
const groups=armies.map(u=>u.commanders)
const captains=sites.map(c=>cfg.captains[c.site.id])
for(const [i,g] of groups.entries())if(!Array.isArray(g)||g.length<1||g.length>3||g[0]!==armies[i].name)throw Error('每队必须有 1 至 3 名主将，首将须与队名一致')
const people=groups.flat().concat(captains)
if(new Set(people).size!==people.length||people.some(v=>typeof v!=='string'||!/^([一-鿿]){1,5}$/.test(v)))throw Error('主将姓名需唯一，长度为 1 至 5 个汉字')
H+='static const unsigned short officers[4][3][6]={'+groups.map(g=>'{'+g.map(v=>'L"'+v+'"').join(',')+'}').join(',')+'};\n'
H+='static const int starting[4]={'+groups.map(g=>(1<<g.length)-1).join(',')+'};\n'
let chars=people.join('')
for(let [k,v] of Object.entries({names,captains,types:kinds.map(k=>d.tiles[k].name),generals:[...cfg.units,...cfg.field].map(u=>u.name)})){
 H+='static const unsigned short '+k+'['+v.length+'][10]={'+v.map(n=>'L"'+n+'"').join(',')+'};\n';chars+=v.join('')}
chars=Array.from(new Set(Array.from(chars+(fs.readFileSync('src/game.c','utf8')+fs.readFileSync('src/contact.h','utf8')+fs.readFileSync('src/panel.h','utf8')+fs.readFileSync('src/art.h','utf8')+fs.readFileSync('src/win.h','utf8')+fs.readFileSync('src/demo.h','utf8')).replace(/[^\u3000-\u9fff\uff00-\uffef·→—×]/g,'')+Array.from({length:95},(_,i)=>String.fromCharCode(i+32)).join(''))))
H+='static const unsigned short glyphs[]={'+chars.map(c=>c.charCodeAt(0)).join(',')+',0};\n'
let font=createCanvas(32*32,32*Math.ceil(chars.length/32)),f=font.getContext('2d')
f.fillStyle='white';f.textAlign='center';f.textBaseline='middle'
chars.forEach((ch,i)=>{f.font='bold 26px "Noto Serif CJK SC"' ;f.fillText(ch,(i%32)*32+16,Math.floor(i/32)*32+15)})
fs.writeFileSync('out/font',Buffer.from(f.getImageData(0,0,font.width,font.height).data.filter((_,i)=>i%4===3)))
fs.writeFileSync('out/data.h',H)
