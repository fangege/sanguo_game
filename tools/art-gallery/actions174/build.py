"""Upgrade a verified private V1.73.1 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='19a6199b3a40dfae5a55da688d32d5c3e60e0753783aaf5ca7339ff414c9c2c0'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.73.1')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    def before(i,txt):line(i,txt+'\n'+changes.get(i,lines[i-1]))
    before(20,'  if(!Number.isInteger(s.seed174))s.seed174=Math.floor(Math.random()*4294967296)')
    line(22,' // Regional centres only. Keep indices for older harvest timers.')
    before(34,snippet('scatter'))
    sub(37,'plots[k]','scatter(s)[k]')
    sub(52,'id,j','id,j,s')
    sub(53,'plots[id][j]','(s?scatter(s):plots)[id][j]')
    sub(75,'point(id,j)','point(id,j,s)')
    sub(76,'摘野果','捡野果')
    before(85,"""  if(best?.id==='field'){
   const {j}=best
   best.p=[928.035+2*j+.436*(s.plants[j]-1),Math.max(589.98,Math.min(591.14,s.pos[1]))]
  }""")
    before(634,""" const phase=h=>Math.min(1,Math.max(0,(performance.now()-h.t)/h.len))
 const ease=(v,a,b)=>{let x=Math.min(1,Math.max(0,(v-a)/(b-a)));return x*x*(3-2*x)}""")
    sub(634,'return {ransom','return {phase,ease,bindGround,ransom')
    def block(a,b,k):
        line(a,snippet(k))
        for i in range(a+1,b+1):line(i,'')
    line(723,""" for(const shrub of shrubs)shrub.scale.multiplyScalar(.57)
 const freshMat=new T.mat()
 function rows(wet){
  return [0,1,2].map(j=>[0,1,2,3].map(i=>batch(928.035+2*j+.436*i,590.56,(b,c,r,k)=>{
   const h=wet?.107:.089
   k(0,h-.019,0,.41,.084,1.79,wet?0x4a2d1f:0x805334)
   for(let n=0;n<8;n++){
    const theta=n*37+i*13+j
    k(.014*Math.sin(theta),h,.214*n-.75,.413,.079,.301,wet?0x513323:0x97633d,.04,Math.sin(theta)*.23)
    k(.131*Math.cos(theta),h+.039,.214*n-.69,.067,.042,.069,wet?0x3e2819:0x69422e,.09,theta)
   }
  })))
 }
 const furrows=rows(false),damp=rows(true)""")
    line(724,'')
    line(725,'')
    block(734,759,'produce')
    block(919,928,'yard')
    sub(1778,'(W.forage(id)&&W.spent(s,id,0)&&W.spent(s,id,1))','W.forage(id)')
    sub(1784,'W.point(k,j)','W.point(k,j,s)')
    sub(1786,'?.115:.074','?.039:.035')
    sub(1960,"!W.nearby(s,k,3).length","!W.nearby(s,k).length")
    sub(2875,'draw=makeYard','W.bindGround(z.f);draw=makeYard')
    sub(2501,'cancelWalk();close()', 'cancelWalk();me().yaw=Math.atan2(p[0]-s.pos[0],p[1]-s.pos[1]);close()')
    before(2504,"""  if(route.length>.8){
   const stop=route.at(1-.52/route.length).p.slice(0,2)
   const short=routes.plan(s,k,stop)
   if(short&&W.dist(short.at(1).p,p)<.61){route=short;route.plant=p}
  }""")
    sub(2865,'note(q.plant?', 'if(q.plant)p.yaw=Math.atan2(q.plant[0]-s.pos[0],q.plant[1]-s.pos[1]);note(q.plant?')
    before(1186,snippet('motion'))
    sub(1189,'Math.min(1,(performance.now()-ani.t)/ani.len)','W.phase(ani)')
    before(1190,"""  const work=ani?.hand&&ani.a&&id!=='fish'
  const pickup=work&&(W.forage(id)||id==='log')""")
    sub(1190,'held=id','held=pickup?null:id')
    sub(1199,'if(id){','if(work)labour(s,ani,u,held)\n  else if(id){')
    block(1222,1228,'impact')
    sub(1994,'520:1050,rock:640,fish:1450,log:380','575:925,rock:685,clear:620,water:815,fruit:460,wild:495,fish:1450,log:455')
    sub(1157,';continue',';piece(g,new T.cylinder(.158,.156,.012,10),0,-.173,0,1,1,1,0x79cce8);continue')
    before(1469,"""  // Lower the scenic outcrops by the work areas while preserving the RNG stream.
  const buffer=Math.min(Math.hypot(x+1,d+12.6)-3.9,Math.hypot(x+13,d+7)-4.3)
  const open=val(0,1.9,buffer)
  h*=.075+.925*open
  w*=.47+.53*open
  if(h>.25)W.reserveRock(x+923,d+587,w*.59+.36)""")
    sub(1457,'.94,.83,.71','.69,.31,.53')
    sub(1457,'y+.24','y+.066')
    sub(634,'bindGround,ransom','bindGround,reserveRock,ransom')
    sub(2397,'出门按 E 采野果、挖野菜','路边找落果和野菜，按 E 拾取')
    sub(2513,'走近按 E 采集','每天换地方，靠近按 E')
    sub(1994,'const len=',"const baseLen=")
    before(1995,""" const reach=a&&id!=='fish'?Math.max(0,W.dist(s.pos,a.p)-.74):0
 const len=baseLen+Math.min(id==='wood'?56:185,Math.round(165*reach))""")
    sub(1976,"note(hint169(a));id=", "note(hint169(a));if(a||s.hand==='pail')return;id=")
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (text[:start]+'\n'.join(lines)+text[end:]).replace('V1.73.1','V1.74.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
