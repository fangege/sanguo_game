"""Upgrade a V1.93.1 gallery script or stand-alone build to V1.93.2."""
from pathlib import Path
import json,sys

def build(source):
    edits=[]
    def change(a,b):
        nonlocal source
        if source.count(a)!=1: raise ValueError('Unexpected base near '+a[:60])
        edits.append([a,b])
        source=source.replace(a,b)
    change("  if(s.met&&!s.gift189){","""  if(!s.helpPlots194){
   // Older saves track individual cells, including unfinished morning rounds.
   const done=plotOrder194(s.help189)
   if(s.met&&skyDay(s.day)!==2)for(const start of done)waterPlot194(s,start)
   s.help189=done
   if(s.route189){
    s.route189=plotOrder194(s.route189).filter(start=>!done.includes(start))
    if(s.route189.length&&done.length<3){
     s.visit189=-1
     mother189(s)
    }
   }
   s.helpPlots194=true
  }
  if(s.met&&!s.gift189){""")
    change('  if(!s.farm)return !s.gift189',"""  if(!s.farm)return !s.gift189
  if(s.helpPlots194!=null){
   if(s.helpPlots194!==true||!Array.isArray(s.help189))return false
   const route=[...s.help189,...(s.route189||[])]
   if(route.some(j=>!num(j,35)||j%12!==0)||new Set(route).size!==route.length)return false
  }""")
    start=source.index(' // Mother makes one morning round.')
    end=source.index(' function grow189(s)',start)
    change(source[start:end],""" // Each mu has three rows of four cells. A visit costs one slot per plot.
 const plotOrder194=indices=>Array.from(new Set(indices.map(j=>j-j%12)))
 const needsWater194=(s,b)=>b.crop&&!b.wild&&!b.dead&&!ready189(b)&&!wet189(s,b)
 function waterPlot194(s,start){
  let watered=false
  for(const b of s.farm.slice(start,start+12)){
   if(!needsWater194(s,b))continue
   b.wet=s.day
   watered=true
  }
  return watered
 }
 function mother189(s,time=s.t){
  if(!s.met||skyDay(s.day)===2||time<365||s.visit189===s.day)return
  if(!s.route189){
   const dry=s.farm.map((b,i)=>i).filter(i=>needsWater194(s,s.farm[i]))
   dry.sort((i,j)=>{
    const a=s.farm[i],b=s.farm[j]
    return (a.days-a.age)-(b.days-b.age)||i-j
   })
   s.route189=plotOrder194(dry).filter(j=>!s.help189.includes(j))
  }
  const plan=s.route189
  while(plan.length&&s.help189.length<3&&time>=381+5*s.help189.length){
   const start=plan.shift()
   if(waterPlot194(s,start))s.help189.push(start)
  }
  if(!plan.length||s.help189.length===3)s.visit189=s.day
 }
""")
    change("""   const [x,d]=place189(j)
   stops.push([379+i*5,x,d+.36],[381.4+i*5,x,d+.36])""","""   // Sweep all three rows, alternating direction between adjacent plots.
   for(let r=0;r<3;r++){
    const [x,d]=place189(j+(i%2?2-r:r)*4),at=378.7+i*5+r*1.1
    stops.push([at,x+.654,d+.36],[at+.64,x+.654,d+.36])
   }""")
    change("const end=v(duty.p[0],duty.p[1]-.36,.139)","const end=v(duty.p[0]+.654*Math.sin(clock*5),duty.p[1]-.36,.139)")
    change("function farmPanel189(){","""function helpText194(){
 if(W.skyDay(s.day)===2)return '今日雨水已浇田'
 if(!s.met)return '先回家见娘'
 return '娘今天已浇 '+s.help189.length+' / 3 块地'
}
function farmPanel189(){""")
    change("const help=W.skyDay(s.day)===2?'今日雨水已浇田':s.met?'娘今天已浇 '+s.help189.length+' / 3 格':'先回家见娘'","const help=helpText194()")
    change("每天清早，娘会帮忙浇最多三格。","每天清早，娘会帮忙浇最多 3 块地，每块 12 格。")
    change("tip('娘今天已浇 '+s.help189.length+' 格 · 成熟 '","tip(helpText194()+' · 成熟 '")
    change("已种 '+sprouts.length+' / 36　缺水 '+dry+'　可收 '+ripe+'　'","已种 '+sprouts.length+' / 36 格　缺水 '+dry+' 格　可收 '+ripe+' 格　'")
    if source.count('V1.93.1')!=3:raise ValueError('Wrong version')
    return source.replace('V1.93.1','V1.93.2'),edits

if __name__=='__main__':
    out,edits=build(Path(sys.argv[1]).read_text())
    Path(sys.argv[2]).write_text(out)
    if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(edits))
