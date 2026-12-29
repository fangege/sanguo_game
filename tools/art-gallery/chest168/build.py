"""Apply the same inventory changes to the private V1.67.1 entry or source modules."""
from pathlib import Path
import json,sys
here=Path(__file__).resolve().parent
src=here.parent/'src/winter'
def module():
    return (src/'inventory-art.js').read_text().removeprefix('export ')+(src/'inventory.js').read_text().split('\n',1)[1].replace('export function ','function ')

def ops():
    return [
    ['function take(b,k,n,to){check(n>0&&n<=count(b,k),\'数量不够，先去备货\');for(const r of [...b])',"""function take(b,k,n,to,index=null){
  const rows=index===null?[...b]:[b[index]]
  check(n>0&&(index===null?n<=count(b,k):rows[0]?.k===k&&rows[0].n>=n),'数量不够，先去备货')
  for(const r of rows)"""],
    ['function act(state,op,k,n=1,force=false){','function act(state,op,k,n=1,force=false,batch=null){'],
    *[[f"case '{op}':{pre}take(s.{a},k,n,s.{b})",f"case '{op}':{pre}take(s.{a},k,n,s.{b},batch)"] for op,pre,a,b in [('put','','bag','store'),('take','','store','bag'),('stash',"here('city');",'bag','locker'),('retrieve',"here('city');",'locker','bag')]],
    ["if(k==='all'||['rice','wood','free','letter','veg','egg','seed','grain'].includes(x))","if(k==='rice'?['rice','letter'].includes(x):k==='all'||['rice','wood','free','letter','veg','egg','seed','grain'].includes(x))"],
    ['function inv(which){',"""const chest=makeChest({W,$,state:()=>s,near,notice:note,run:(cmd,batch=null)=>doIt(cmd,false,false,batch)})
""",'function sleepUI('],
    ["case 'bag':show('行囊与家仓'", """case 'bag':case 'jar':case 'locker':
  z.clear();chest(id,!keep);break
 ""","case 'map':mapUI()"],
    ['function doIt(code,force=false,done=false){','function doIt(code,force=false,done=false,batch=null){'],
    ['let [next,msg]=W.act(s,op,k,n?Number(n):1,force)','let [next,msg]=W.act(s,op,k,n?Number(n):1,force,batch)'],
    ["if(op==='jar')return panel('bag')","if(op==='jar')return panel('jar')"],
    ["if(msg)note(msg)\n  if(s.end)","if(msg&&op!=='jar')note(msg)\n  if(s.end)"]]
def apply(text,changes):
    for old,new,*stop in changes:
        if text.count(old)!=1:raise ValueError(old)
        i=text.index(old)
        j=text.index(stop[0],i) if stop else i+len(old)
        text=text[:i]+new+text[j:]
    return text
def build(text):
    if text.count('V1.67.1')!=3:raise ValueError('Expected V1.67.1')
    text=apply(text,ops()).replace('V1.67.1','V1.68.0')
    return text.replace('const chest=makeChest(',module()+'\nconst chest=makeChest(')
if __name__=='__main__':
    if sys.argv[1]=='--edits':
        print(json.dumps(ops(),ensure_ascii=False))
    else:
        old,new=map(Path,sys.argv[1:])
        if old.resolve()==new.resolve():raise ValueError('Choose a new file')
        new.write_bytes(build(old.read_bytes().decode()).encode())
