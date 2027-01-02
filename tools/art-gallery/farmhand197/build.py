"""Upgrade a V1.96.0 game script or offline HTML. Refuse ambiguous replacement points."""
from pathlib import Path
import sys,json
here=Path(__file__).parent
def read(n):return (here/(n+'.js')).read_text()
s=Path(sys.argv[1]).read_text()
assert 'V1.96.0' in s
s=s.replace('V1.96.0','V1.96.1')
changes=[]
def edit(a,b):
 global s
 assert s.count(a)==1,(a[:70],s.count(a))
 s=s.replace(a,b)
 changes.append((a,b))
def before(a,b):edit(a,b+a)
def after(a,b):edit(a,a+b)
before(" function act(state,op,",read('work'))
after("return {tales195,step196,","hired197,valid197,wages197,plots197,feed197,")
edit("function tend189(s,a){","function tend189(s,a,bin=s.bag){")
edit("give(s.bag,c.k,n,s.day+c.life-1)","give(bin,c.k,n,s.day+c.life-1)")
after("mother189(s,1560)",";shift197(s,1560)")
after("init189(s);mother189(s)",";shift197(s)")
before("  case 'estate196':","  case 'hire197':msg=contract197(s,k,pay);break\n")
after("W.valid196(x)&&","W.valid197(x)&&")
before("function goal196(){",read('panel'))
after("function custom184(id){","\n if(['worker197','week197','month197','seed197','feed197'].includes(id)){workerPage197(id);return true}")
before("  if(op==='estate196')save('.before')","  if(op==='hire197'&&(k==='7'||k==='28'))save('.before')\n")
before("  if(op==='estate196')return panel","  if(op==='hire197')return panel('worker197')\n")
after("row(b('家书与支线',':book'),","workerBtn197(),")
after("case 'manor':show('沈家田庄',row(hot(goal196()[0],':estate196')",",workerBtn197()")
after("row(hot('庄园主线',':estate196'),b(s.estate196.west?'四块田':'三块田',':farm189'),","workerBtn197(),")
edit("娘只照料家旁三块。","娘只照料家旁三块，可雇长工管西田。")
edit(" let bucket189,spray189\n function carry189(person,duty,clock){"," function makeBucket197(){\n let bucket189,spray189\n return function(person,duty,clock){")
after("   spray189.instanceMatrix.needsUpdate=true\n  }\n }","\n }\n const carry189=makeBucket197(),carry197=makeBucket197()")
before(" const crowd=['town','manor','inn','road'",read('person'))
after("  carry189(mom,duty,clock)",";crew197(s,dt,clock)")
Path(sys.argv[2]).write_text(s)
if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(changes,ensure_ascii=False,separators=(',',':')))
