"""Apply to a V1.94.0 gallery script or stand-alone document."""
import sys,json
from pathlib import Path
src=Path(sys.argv[1]).read_text()
assert 'V1.94.0' in src
def part(n):return Path(__file__).with_name(n+'.js').read_text()+'\n'
delta=[]
def edit(a,b):
 global src
 assert src.count(a)==1,(a,src.count(a))
 src=src.replace(a,b)
 delta.append([a,b])
def before(a,b):edit(a,b+a)
src=src.replace('V1.94.0','V1.95.0')
before(' const outcrops=[]',part('quest'))
edit('return min+Number(summer)+Math.floor','return min+bonus195(s,k)+Number(summer)+Math.floor')
edit('return sleep>=420?100:sleep>=300?85','return sleep>=(done195(s,1)?300:420)?100:sleep>=300?85')
edit("hours<420?soft('睡足七小时", "hours<(W.done195(s,1)?300:420)?soft('睡足七小时")
before("  case 'fit192':", "  case 'find195':msg=act195(s,k);break\n")
edit('return {count194,relics194','return {tales195,site195,state195,done195,valid195,bonus195,count194,relics194')
edit('return x?.rev===159&&','return x?.rev===159&&W.valid195(x)&&')
before("   if(Math.abs(x-923)<4&&Math.abs(d-586)<4", """   if(tales195.some(q=>q.sites.some(([a,b])=>Math.abs(a-x)<2.35&&d>b-3.54&&d<b+1.68)))return false
""")
before(' const crowd=[',part('exterior'))
edit('  shopTick(s,dt,clock)','  shopTick(s,dt,clock);update195(s,dt,clock)')
before(' function hit(x,z,pad=0){',""" for(const q of W.tales195)q.sites.forEach(([x,z],j)=>{
  if(j===0){add(x,z-.51,.29,'host195');add(x,z-1.11,1.31,'stand195',0,.39)}
  else for(let n=-2;n<=2;n++)add(x+n*.75,z-1.51,.83,'house195',0,1.27)
 })
""")
before('function custom184(id){',part('interior').replace('  // CRAFT_DETAILS',part('props'))+part('play'))
before(" if(id==='hunt194'){"," if(id==='tales195'){journal195();return true}\n")
edit("row(b('四季物候册',':almanac'),soft('行路',':map'))","row(hot('山中故人',':tales195'),b('四季物候册',':almanac'),soft('行路',':map'))")
edit("row(hot('山野寻珍 · '+W.count194(s)+'/24',':hunt194'))","row(hot('山野寻珍 · '+W.count194(s)+'/24',':hunt194'),hot('山中故人',':tales195'))")
edit("row(hot('山野寻珍',':hunt194'),hot('商街'", "row(hot('山中故人',':tales195'),hot('山野寻珍',':hunt194'),hot('商街'")
edit('function direct169(){','function direct169(){\n if(nearby195())return false')
edit(" if(trip)return '停步 · 前往'+(trip.plant?", " if(trip?.hidden195)return '停步 · 前往'+trip.hidden195\n if(nearby195())return nearby195().title\n if(trip)return '停步 · 前往'+(trip.plant?")
edit(" if(W.counter192(s))return openShop192()\n if(direct169())"," const site=nearby195();if(site)return enter195(site.i,site.j)\n if(W.counter192(s))return openShop192()\n if(direct169())")
edit('note(q.store192?q.store192.title', "note(q.hidden195?'抵达'+q.hidden195+' · 按 E 互动':q.store192?q.store192.title")
before("   if(dispatch192(action,k,n))", """   if(action==='trail195')return seek195(Number(k),Number(n))
   if(action==='vow195'){
    const [next,m]=W.act(s,'find195',k+'/talk')
    s=next;refresh();enter195(+k,0)
    if(W.done195(s,+k))note(m)
    return
   }
""")
edit("const summer=k==='wild'&&index===1?1:0","const summer=(k==='wild'&&index===1?1:0)+(a?W.bonus195(s,k):0)")
edit("range(k==='ear'&&index===3?1:a.min+summer","range(k==='ear'&&index===3?1+summer:a.min+summer")
edit("const visible184=W.local184(s)","""const visible184=W.local184(s)
 for(const [i,q] of W.tales195.entries())q.sites.forEach(([x,d],j)=>{
  const el=$('marker195_'+i+'_'+j),r=W.dist([x,d],s.pos)
  if(!el)return
  if(r>10||me().ride||r<1.38){el.hidden=true;return}
  const a=T.vec([x,d,(z.f.floor(x,d)??z.f.base(x,d))+(j?.17:.104)]).project(z.camera)
  el.hidden=a.z>1||a.z<0||Math.abs(a.x)>.95||Math.abs(a.y)>.82
  if(!el.hidden){el.style.left=(a.x+1)*50+'%';el.style.top=(1-a.y)*50+'%'}
 })
""")
before(' bind169()\n',""" for(const [i,q] of W.tales195.entries())q.sites.forEach((_,j)=>{
  const el=document.createElement('span')
  el.id='marker195_'+i+'_'+j;el.className='pin';el.hidden=true;el.textContent=names195(q,j);$('pins').append(el)
 })
""")
edit("for(let el of $('pins').children){","for(let el of $('pins').children){\n  if(!el.dataset.id)continue")
Path(sys.argv[2]).write_text(src)
if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(delta,ensure_ascii=False))
