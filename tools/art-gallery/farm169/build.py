"""Patch a private 1.68.0 standalone page or gallery entry without copying private assets."""
import json,sys
from pathlib import Path
root=Path(__file__).resolve().parent
def read(name):
    snippet=(root/(name+'.js')).read_text()
    padding={'eat':'  \n','pose':'\n','table':'\n','meals':'\n'}
    return snippet+padding.get(name,'')
def edits():
    changes=[]
    def e(*args):changes.append(args)
    e(' const tools={hoe:',read('hands')+' const tools={hoe:')
    e('return {rev:159','return restore({rev:159')
    e('visits:{home:true}}}', 'visits:{home:true}})}')
    e('const s=structuredClone(state);check(!s.end','const s=restore(structuredClone(state));check(!s.end')
    e('s.power=Math.max(0,s.power-ep);spend(s,n)','s.lastCost=ep;s.power=Math.max(0,s.power-ep);spend(s,n)')
    e("case 'clear':here('field');","case 'strike': [msg]=strike(s,k,force);break\n  ","case 'water':here('home')")
    e("case 'water':here('home');","", "case 'pledge':{")
    e('return {fresh,act,fare','return {hands,owned,targets,point,restore,spent,fresh,act,fare')
    e("let g=batch(x-1+j*.41",read('trees'),"    if(id==='rock')k")
    e("    if(id==='wood'){let t=.21","","    if(id==='log')for")
    e("props.forEach(({g,id,j})=>g.visible=j<W.left(s,id));","""props.forEach(({g,id,j,branch,timber})=>{
   g.visible=!W.spent(s,id,j)
   if(!branch)return
   const h=z.stroke,f=h?.a?.id==='wood'&&h.a.j===j?Math.min(1,(performance.now()-h.t)/h.len):0
   g.rotation.z=f<.55?Math.sin(f*28)*.047:-1.52*((f-.55)/.45)**2
   branch.visible=g.visible&&!W.spent(s,'twig',j)&&f<.55
   timber.visible=W.spent(s,'trunk',j)
  });""")
    e(" for(let id of ['wood','rock','fish','log','clear','eat']){",read('pose'),' const load=new T.Group();')
    e("if(active!==id){for(let k in gear)gear[k].visible=k===id;active=id}","""const held=id==='eat'?id:id==='sleep'||z.ui.hidden?null:s.hand
  if(held&&gear[held]&&held!=='eat'){
    gear[held].rotation.set(held==='pail'?0:-.32*(1-w),.89*(1-w),.06)
    gear[held].position.y=-.054
   }
  if(active!==held){for(let k in gear)gear[k].visible=k===held;active=held}""")
    e("if(id&&id!=='sleep'&&id!=='eat'&&u>.26){","if(id&&ani.a&&u>.26){")
    e("grid(p[0]+.32*Math.sin(angle)+Math.sin(i*7)*r*.44,p[1]+.32*Math.cos(angle)+Math.cos(i*7)*r*.44","grid(ani.a.p[0]+Math.sin(i*7)*r*.44,ani.a.p[1]+Math.cos(i*7)*r*.44")
    e('<div id="belt"></div>','<div id="belt"></div><button id="swing" aria-label="使用手持装备"></button>')
    e("const chestRice=k=>",read('art')+read('bar')+"""Object.assign(chestNames,Object.fromEntries(Object.entries(W.hands).map(([k,[name]])=>[k,name])))
Object.assign(chestTips,{knife:'削下西坡枯枝。',axe:'砍倒西坡的树，留下倒木。',pick:'凿取塘后石料。',rod:'在芦苇塘垂钓。',hoe:'冬天可清理荒田杂草。',saw:'锯开倒木，取得木料。',pail:'到院中井旁打水。'})
const chestRice=k=>""")
    e("const i=chestKeys.indexOf(k)","return sprite(k,'ci')","\n }\n const button=(label,cmd")
    e("const tools=s=>['knife','hammer',...['hoe','pail','saw'].filter(k=>s.tool[k]),","const tools=s=>[...s.belt.filter(k=>k!=='palm'&&W.owned(s,k)),")
    e("if(tool){if(k==='lunch')actions=button('吃饭','eat','main')}","if(tool){actions=k==='lunch'?button('吃饭','eat','main'):button(s.hand===k?'已装备':'拿在手上',':equip '+k,'main')+button('左移',':shift '+k)}")
    e("k==='saw'?'工具柜':k==='lunch'?s.me.dish:'腰带'","k==='lunch'?s.me.dish:'快捷格 '+(s.belt.indexOf(k)+1)")
    e("s=x;s.story??={};s.visits","s=W.restore(x);armed169=null;stop169();s.story??={};s.visits")
    e("function panel(id,keep=false){","""function panel(id,keep=false){
 stop169()
 if(W.nodes[id]||id==='field'||id==='well'){close();return note(hint169(aim169()))}""")
    e("case 'field':show('冻土","case 'seeds':show('春耕预排',","(s.goals?.[7]?head('立春排种')")
    e("default:if(W.nodes[id]){","default:if(id.startsWith('job'))","job(+id.slice(3))")
    e("case 'log':show('母子的账本'","case 'ledger':show('母子的账本'")
    e("row(b('流水账',':log'),soft('行路',':map')","row(b('流水账',':ledger'),soft('行路',':map')"+ "+(s.goals?.[7]&&near('field')?b('立春排种',':seeds'):'')")
    e("if(op==='jar')return panel('jar')","if(op==='plan')return panel('seeds')\n  if(op==='jar')return panel('jar')")
    e("else if(id==='well')show('院里的井'","","else if(id==='mother')")
    e("soft('打水',':well'),","")
    e("if(near('home')&&s.met&&station())return station()[0]","if(direct169())return hint169(aim169())\n if(near('home')&&s.met&&station())return station()[0]")
    e("if(me().ride)return ferry()","if(me().ride)return ferry()\n if(direct169())return swing169()")
    e("if(str===lastUI)return;lastUI=str","str+=s.hand+s.belt+JSON.stringify(s.tool);if(str===lastUI)return;lastUI=str")
    e("$('belt').innerHTML=['wood'","renderBelt()","\n $('quest').innerHTML")
    e("$('action').textContent='E　'+prompt","$('action').textContent=(direct169()?'':'E　')+prompt")
    e("let action=op.slice(1)","let action=op.slice(1)\n   if(action==='equip'||action==='shift')return select169(k,action==='shift')")
    e("['gather','clear','sleep','eat'].includes(op))return animate(code,force,op==='gather'?k:op)","['sleep','eat'].includes(op))return animate(code,force,op)")
    e("if(op==='gather'||op==='clear'){close();return}","")
    e("if(busy){if(code===':skip')finish();return}","if(busy){if(!busy.hand&&code===':skip')finish();return}")
    e("if(busy){if(e.key==='Escape')finish();","if(busy){if(!busy.hand&&e.key==='Escape')finish();")
    e("if(active&&!view&&!e.repeat&&/^[1-6]$/","if(active&&!view&&/^[jk]$/i.test(e.key)){e.stopImmediatePropagation();if(!e.repeat){if(e.key.toLowerCase()==='j')swing169();else select169(s.hand==='knife'?'palm':'knife',false)}return}\n  if(active&&!view&&!e.repeat&&/^[1-8]$/.test(e.key)){e.stopImmediatePropagation();doIt(':equip '+s.belt[+e.key-1]);return}\n  ","let k=e.key.toLowerCase(),a=({m:'atlas'")
    e("$('zx').onclick=e=>{let cmd=", """bind169()
 $('zx').onclick=e=>{
  if(e.target.closest('#action')&&e.detail&&direct169())return
  if(e.target.closest('#swing')&&!e.detail)return swing169()
  let cmd=""")
    e('WASD 行走　E 互动　B 布包　M 地图','1–8 换装备　左键使用，按住连续劳作　拖动转向　WASD 行走　E 互动　B 布包　M 地图')
    e("手机横屏可用摇杆，点「行路」沿路赶集。","手机点底栏换装备，按右下角出手。先拿斧头去西坡试试。")
    e("西坡枯木","西坡柴林")
    e("b('流水账',':log')","b('流水账',':ledger')")
    e("b('看流水账',':log')","b('看流水账',':ledger')")
    e("if(k==='0')z.act.start('cut');panel('manor')","panel('manor')")
    e(" let clock=0,mp=[924,586.84]",""" const ring=batch(923,587,(b,c)=>{
  for(let i=0;i<16;i++){
   let a=i*Math.PI/8
   b(.34*Math.sin(a),.04,.34*Math.cos(a),.081,.018,.032,0xffd57b,0,a)
  }
 },true)
 let clock=0,mp=[924,586.84]""")
    e("  flame.visible=cooking","""  const focus=z.stroke?.a||W.targets(s,z.sim.s.yaw)
  ring.visible=!!focus?.match&&focus.ready&&!z.sim.s.ride
  if(ring.visible)ring.position.copy(v(...focus.p,.065+.025*Math.sin(clock*4)))
  flame.visible=cooking""")
    from food import apply_food
    apply_food(e,read)
    return changes
def apply(text):
    if 'V1.68.0' not in text: raise ValueError('Expected 1.68.0')
    for old,new,*stop in edits():
        if text.count(old)!=1: raise ValueError((old,text.count(old)))
        i=text.index(old)
        j=text.index(stop[0],i) if stop else i+len(old)
        text=text[:i]+new+text[j:]
    return text.replace('V1.68.0','V1.69.0')
if __name__=='__main__':
    if sys.argv[1]=='--edits':print(json.dumps(edits(),ensure_ascii=False))
    else:
        old,new=map(Path,sys.argv[1:])
        assert old.resolve()!=new.resolve()
        new.write_bytes(apply(old.read_bytes().decode()).encode())
