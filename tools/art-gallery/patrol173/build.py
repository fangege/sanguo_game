"""Upgrade a verified private V1.72.0 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='ee58f3b9af418866fc1ae3b3480d3428976000356df93f89c094e550cca8103d'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.72.0')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    def before(i,txt):line(i,txt+'\n'+changes.get(i,lines[i-1]))
    before(7,"""  // Older saves recorded only the night. Preserve at most the saved location.
  if(s.passedNight!=null){
   if(s.passedNight===s.day&&s.t>=1440)grantPass(s,wildPlace(s.pos))
   delete s.passedNight
  }""")
    before(333,'  delete s.patrols')
    line(367,snippet('patrols'))
    for i in range(368,392):line(i,'')
    sub(396,"return site+", "return (choice==='pay'?'钱不够，强盗拔刀。':'')+site+")
    sub(586,'{night','{ransom,patrolNames,cleared,mustFight,night')
    before(781," const obscuring=new Set()")
    before(783," if(!kind){for(const mesh of obscuring)mesh.visible=true;obscuring.clear()}")
    before(833,"""   // Hide foreground harvest props only for the duration of this close-up.
   if(hostile)for(const {g,branch,timber} of props){
    if(g.position.distanceTo(cam.position)>.145)continue
    for(const obj of [g,branch,timber])if(obj?.visible){obscuring.add(obj);obj.visible=false}
   }""")
    sub(1710,'s.t>=1380&&s.t<1440','s.t>=1380')
    line(1714,""" if(s.t>=1380){
  const site=W.wildPlace(s.pos)
  if(site)$('quest').innerHTML='<b>'+site+'</b>'+(W.cleared(s,site)?'今夜已放行，别处仍有强盗。':'零点有匪，钱不足 '+W.ransom+' 文就得打。')
 }""")
    before(1739," const short=s.cash<W.ransom")
    line(1745,"""  (attack?'<p>留下全部铜钱！少于 '+W.ransom+' 文，休想过去。</p>'+""")
    line(1746,"""   '<small>'+(short?'你只有 '+money()+'，交钱也得战斗。':'交钱只保今夜这一区。')+'你尚未习武，战斗必败，钱会丢光，明早在家醒来。</small>'+""")
    line(1747,"""   row(hot(s.cash?'交出全部 '+money():'交空钱袋',':pay172'),b('战斗',':fight172')):""")
    sub(1761,"const fight=code===':fight172'","const choice=code===':fight172'?'fight':'pay',fight=W.mustFight(s,choice)")
    sub(1762,"fight?'fight':'pay'","choice")
    line(1779,""" $('cinema').innerHTML='<strong>'+(choice==='pay'?'钱不够，强盗拔刀！':'')+(next.rescue?'不敌强盗，眼前一黑……':'击退强盗')+'</strong>'""")
    before(1863,"""#land .patrol173{position:absolute;pointer-events:none;top:10px;left:50%;transform:translateX(-50%);display:flex;gap:10px;white-space:nowrap;background:#102e2beb;color:#fff3cf;border-radius:5px;padding:5px 9px;font-size:12px}
#land .patrol173 i{font-style:normal;color:#ff9272}
#land .patrol173 i:last-child{color:#76ebba}""")
    sub(2389,'零点后，林子和荒野有强盗出没。','零点后，交出全部铜钱且满 100 文才放行，仅限当晚本区。')
    before(2453,snippet('layer'))
    sub(2456,"(fee?' · 渡资 '+fee+' 文':'')","(fee?' · 渡资 '+fee+' 文':'')+patrolLabel(W.xy(k))")
    sub(2457,'夜行当心强盗，零点前宜回家或投宿。','零点后，各区强盗分开拦路。交出全部钱且满 100 文才放行。')
    sub(2771,'grove:true','grove:true,riskLayer')
    before(2794,""" atlasEl.querySelector('.atlas-view')?.insertAdjacentHTML('beforeend','<div class="patrol173"><i>● 子夜有匪</i><i>● 今夜已放行</i></div>')""")
    # Optional hook in the existing atlas, after terrain and before route highlights.
    hook='v.setLineDash([4/F,4/F]);'
    if text[:start].count(hook)!=1:raise ValueError('Expected V1.72.0 atlas')
    prefix=text[:start].replace(hook,'window.__ice?.riskLayer?.(v);'+hook)
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (prefix+'\n'.join(lines)+text[end:]).replace('V1.72.0','V1.73.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
