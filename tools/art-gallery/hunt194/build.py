"""Build from production V1.93.2 JS or its matching standalone page."""
import sys,json
from pathlib import Path
src=Path(sys.argv[1]).read_text()
assert 'V1.93.2' in src
base=Path(__file__).parent
def read(n):return (base/n).read_text()
changes=[]
def edit(a,b):
 global src
 assert src.count(a)==1,(a,src.count(a))
 src=src.replace(a,b)
 changes.append([a,b])
def before(a,b):edit(a,b+a)
src=src.replace('V1.93.2','V1.94.0')
before(' const cropList=Object.values',""" plant('zhi194','赤灵芝','0123','',1,1,42,10,0,8,2,5,7)
 plant('ginseng194','野山参','0123','',1,1,38,10,0,9,2,5,7)
 plant('crystal194','青晶石','0123','',1,1,46,5,0,10,3,5,7,'pick')
 plant('pearl194','河珠','0123','',1,1,48,10,0,6,1,5,7)
""")
edit("mine=k==='rock'||a.farm","mine=k==='rock'||k==='crystal194'||a.farm")
edit("hard=k==='rock'||ani.a.farm","hard=k==='rock'||k==='crystal194'||ani.a.farm")
edit("W.forage(k)&&!!a.tool&&!dig","W.forage(k)&&!!a.tool&&!dig&&!mine")
before('  // Preserve terrain height', '''  f.trees194=(x,z)=>{
   for(let a=(x>>2)-1;a<=(x>>2)+1;a++)for(let b=(z>>2)-1;b<=(z>>2)+1;b++){
    if(cells.get(a*1024+b)?.some(o=>o.kind==='tree'&&(o.x-x)**2+(o.z-z)**2<16))return true
   }
   return false
  }
''')
before(' function scatter(s){',read('wild.js'))
edit('  return cache=out','  return cache=wild194(s,out,dry)')
edit('const rows=[],a=Math.floor(s.pos[0]/8),b=Math.floor(s.pos[1]/8),bins=scatter(s).buckets',"""const board=scatter(s),rows=board.window194(s.pos,15).filter(r=>!spent(s,r.k,r.j)),a=Math.floor(s.pos[0]/8),b=Math.floor(s.pos[1]/8),bins=board.buckets""")
edit('  return scatter(s)[k].filter((p,j)=>p&&!spent(s,k,j)&&zone(p[0])===zone(s.pos[0])&&dist(s.pos,p)<=reach)',"""  const board=scatter(s)
  return board.all.concat(board.window194(s.pos,reach)).filter(a=>a.k===k&&!spent(s,k,a.j)&&zone(a.p[0])===zone(s.pos[0])&&dist(s.pos,a.p)<=reach).map(a=>a.p)""")
edit(' const spent=(s,id,j)=>s.used?.[id+j]>s.day',""" const key194=(id,j)=>j>=first194?'wild@'+j:id+j
 const spent=(s,id,j)=>id==='cache194'?!!s.found194?.[j]:s.used?.[key194(id,j)]>s.day""")
before("   const tool=k==='bamboo'", """   if(k==='cache194'){add(k,j,p,null,'开启旧木箱',1.38);continue}
""")
before('  if(forage(id)){\n   const def=',"""  if(id==='cache194'){
   check(!spent(s,id,j),'箱子已经打开')
   const [,,place,title]=relics194[j],coins=24+Math.floor(roll(s,id,j,93)*22)
   ;(s.found194??={})[j]=s.day
   s.cash+=coins
   const n=count194(s)
   return [place+' · '+title+'　'+n+'/24'+(n===3?' · 获得采药囊':n===6?' · 获得登山履':n===24?' · 山河遍历':''),a]
  }
""")
edit('work(s,def.minutes,def.power)','work(s,minutes194(s,id),def.power)')
edit('s.used[id+j]=until\n   ;(s.took[id]??=[]).push(until)\n   return [name184','s.used[key194(id,j)]=until\n   ;(s.took[id]??=[]).push(until)\n   return [name184')
before('  for(const k of Object.keys(s.took))',"""  for(const k in s.used)if(k.startsWith('wild@')&&s.used[k]<=s.day)delete s.used[k]
""")
edit('return {market192,stock192','return {count194,relics194,minutes194,rare194,region194,market192,stock192')
edit('s.walk+=dist;if(s.walk>16)','s.walk+=W.count194(s)>=6?dist*.8:dist;if(s.walk>16)')
edit('function valid(x){return x?.rev===159',"""function valid(x){return x?.rev===159&&(!('found194' in x)||x.found194&&typeof x.found194==='object'&&!Array.isArray(x.found194)&&Object.entries(x.found194).every(([i,d])=>String(+i)===i&&Number.isInteger(+i)&&+i>=0&&+i<24&&Number.isInteger(d)&&d>0&&d<=x.day))""")
edit('if(!(kits192[k]||packs192[k]||bites192[k]))return false',"if(!(kits192[k]||packs192[k]||bites192[k]||['cache194','zhi194','ginseng194','crystal194','pearl194'].includes(k)))return false")
before('   if(kits192[k]){\n    const slot=',read('models.js'))
edit('new T.inst(g,mat,W.plots[k].length)','new T.inst(g,mat,40+(W.plots[k]?.length||0))')
edit('hit=a&&W.forage(a.id)&&u>=.48?a:null',"hit=a&&(W.forage(a.id)||a.id==='cache194')&&u>=.48?a:null")
edit('for(const {k,j,p} of rows.all){','for(const {k,j,p} of rows.all.concat(rows.window194(s.pos,27))){')
edit("const size=['reed','bamboo'", "const size=k==='cache194'?.92:W.rare194.includes(k)?.68:['reed','bamboo'")
edit("const pickup=work&&(W.forage(id)", "const pickup=work&&(id==='cache194'||W.forage(id)")
edit("gather=W.forage(k)||id==='log'", "gather=k==='cache194'||W.forage(k)||id==='log'")
edit('if(d>10||d<1.35||W.spent(s,k,j)',"""el.classList.toggle('box194',k==='cache194')
  el.classList.toggle('rare194',k!=='cache194'&&!!visible184[i].rare)
  if(d>(visible184[i].rare?15:10)||d<1.35||W.spent(s,k,j)""")
edit("+(k==='fruit'?.039:.035)", "+(k==='cache194'?.081:k==='fruit'?.039:.035)")
before('#zx:has(#veil:not([hidden])) .glint171',"""#zx .glint171.box194{width:24px;height:31px;filter:drop-shadow(0 0 5px #ffae21)}
#zx .glint171.rare194:after{background:#a6fff6}
#zx .glint171.rare194{width:18px;height:25px;filter:drop-shadow(0 0 4px #03867b)}
""")
edit("W.flora[a.id].minutes+'分'","W.minutes194(s,a.id)+'分'")
edit("tool+' · '+a.minutes+' 分", "tool+' · '+W.minutes194(s,k)+' 分")
edit("[...a.area].map(c=>W.areas[c][0]).join('、')","(a.area?[...a.area].map(c=>W.areas[c][0]).join('、')+'等山野':({zhi194:'山林深处',ginseng194:'远郊山野',pearl194:'河湖浅滩',crystal194:'高处石坡'})[k]+' · 稀有')")
before(" if(id==='farm189'||id==='seeds')",read('journal.js'))
edit("+nav+b('背包',':bag')+'</nav><div class=\"columns184", "+nav+hot('山野寻珍',':hunt194')+b('背包',':bag')+'</nav><div class=\"columns184")
edit("marketTrail()+row(b('长沙府全图　M'", "row(hot('山野寻珍 · '+W.count194(s)+'/24',':hunt194'))+marketTrail()+row(b('长沙府全图　M'")
edit("hot('商街',':district192 '+(W.marketTown(s)||'town'))", "hot('山野寻珍',':hunt194'),hot('商街',':district192 '+(W.marketTown(s)||'town'))")
edit('1–6 换装备　左键使用','物候册可查山野寻珍　1–6 换装备　左键使用')
Path(sys.argv[2]).write_text(src)
if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(changes,ensure_ascii=False))
