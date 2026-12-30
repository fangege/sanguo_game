"""Upgrade a verified private V1.71.0 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='31cd4790ea9d887e84fc3b87496ec5e2a0f51cb4b792e79a80cffc74ddb61560'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.71.0')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    def before(i,txt):line(i,txt+'\n'+changes.get(i,lines[i-1]))
    before(360,snippet('night'))
    before(363,"""  const pending=night(s)
  if(op==='pay'||op==='fight')check(pending==='bandit','此处没有强盗')
  else check(!pending,'请先处理夜里的遭遇')""")
    before(368,"  case 'fight':case 'pay':msg=settleNight(s,op);break")
    sub(524,'spend(s,n)','spend(s,s.t<1440&&s.t+n>=1440&&night({...s,t:1440})==="bandit"?1440-s.t:n)')
    before(526,"  if(k==='none'&&s.t<1440&&night({...s,t:1440})==='bandit'){s.t=1440;break}")
    sub(543,'{plots','{night,wildPlace,plots')
    before(711,snippet('actor'))
    sub(1009,"id==='sleep'||","id==='sleep'||s.rescue||")
    before(1588," if(s.t>=1380&&s.t<1440&&W.wildPlace(s.pos))$('quest').innerHTML='<b>夜深了</b>零点后山野有强盗，趁早回家歇息。'")
    sub(1584,'str+=s.hand','str+=(s.t>=1380&&s.t<1440?W.wildPlace(s.pos):"")+s.hand')
    before(1606,snippet('encounter'))
    before(1607," z.stageNight?.(s,'')")
    before(1608," if(nightGate())return")
    before(1665,(root/'night.css').read_text().rstrip())
    sub(1739,'note(result[1])','if(nightGate())return;note(result[1])')
    sub(2191,'对话和菜单期间暂停。','零点后，林子和荒野有强盗出没。')
    sub(2259,'初次沿路走，','夜行当心强盗，零点前宜回家或投宿。初次沿路走，')
    before(2279," if(nightGate())return")
    before(2373," if(view==='bandit'||view==='rescue')return answerNight(code)")
    sub(2409,"if(!done&&","if(!done&&!W.night(next)&&")
    sub(2413,"if(op==='sleep')save","if(op==='sleep'&&!W.night(s))save")
    before(2416,"  if(nightGate())return")
    before(2556," if(!p.ride&&s.t>=1440&&nightGate())return")
    sub(2557,";if(s.t>=1560)",";if(!p.ride&&nightGate())return;if(s.t>=1560)")
    sub(2569,"if(showing)look()","if(showing)look();if(z.clash)z.stageNight(s,'bandit');z.portrait?.()")
    sub(2573,'if(s.t>=1560)','if(!nightGate()&&s.t>=1560)')
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (text[:start]+'\n'.join(lines)+text[end:]).replace('V1.71.0','V1.72.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
