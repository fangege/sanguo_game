"""Apply verified, line-addressed changes to the private V1.69.0 entry."""
import sys,json,hashlib
from pathlib import Path
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='6ccb32ce23ba8e17faeb7260797fb877894f3139638e9c29fe04c08260806cec'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.69.0')
    lines=body.split('\n')
    changes={}
    def replace(a,b,new=''):
        if any(i in changes for i in range(a,b+1)):raise ValueError(a)
        for i in range(a,b+1):changes[i]=''
        changes[a]=new
    def line(i,new):replace(i,i,new)
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    replace(3,66,snippet('hands'))
    replace(85,174,snippet('food'))
    line(176,'')
    sub(177,';events(s)','')
    line(178,'')
    replace(181,184,"""  const energy=recover(s,sleep)
  s.days.push({day:s.day,cash:s.cash,food:s.ate,energy,rice:rice(s),wood:wood(s)})
  s.made=false;s.rested||=home&&sleep>0
  s.day++;s.power=energy;s.t=360;s.ate=false;s.job=-1;s.me=null;s.ready=0;s.advice='';s.travelled=0""")
    line(188,"  cook(s);s.t=wake")
    sub(190,'life:100,forMe:true,','')
    line(212,"  function eat(){return serve(s,recipes.rice)}")
    sub(213,"'help','box'","'help','pack'")
    sub(216,"cook(s);msg='娘把米淘好了。饭熟后，一起坐下吧。'","cook(s);msg=s.me?'娘已经做好了饭。':'先在家仓放些米和柴。'")
    replace(222,247,snippet('eat'))
    line(262,"   else {check(k==='borrow'&&!s.owe&&!s.me,'先还人情，或吃完桌上的饭');s.owe=true;s.me={dish:'白米饭',at:s.t,n:1}}")
    sub(272,"if(!s.ate)eat('野菜稀粥');","eat();")
    sub(295,"if(op==='go'&&buff(s)==='veg')de=Math.ceil(de/2);","")
    sub(306,'check(!s.tool[k]',"check(Object.hasOwn(tools,k)&&!s.tool[k]")
    replace(347,348)
    # Previously packed portions may put a migrated bag above capacity.
    sub(356,'slots(s.bag)<=s.cap','slots(s.bag)<=Math.max(s.cap,slots(state.bag))')
    line(357,'  mark(s)')
    sub(368,'recipes,cost,cook,lone,dishKey,recover,gain,buff,hunger','recipes,dishes,cook,dishKey,recover')
    line(450,""" const shrubs=[0,1,2].map(j=>batch(...W.point('brush',j),(b,c,r,k)=>{
  for(let i=0;i<7;i++){
   let x=Math.cos(i*2.4)*.26,d=Math.sin(i*2.4)*.26
   c(x,.2,d,.044,.39,.042,wood,.2,i)
   k(x,.36+(i%3)*.06,d,.48,.52,.45,[0x777e34,0x535e2c,0x927c39][i%3],.1,i)
  }
 }))
 const damp=[0,1,2].map(j=>batch(...W.point('field',j),(b,c)=>{
  for(let i=0;i<4;i++)b(i*.436-.64,.071,0,.32,.052,1.53,0x59402b)
 }))
"""+lines[449])
    line(521,"""  shrubs.forEach((g,j)=>g.visible=!W.spent(s,'brush',j))
  damp.forEach((g,j)=>g.visible=s.watered[j]===s.day)
"""+lines[520])
    sub(747,"'pick','saw','hoe'","'pick','hoe'")
    sub(758,"['knife','saw'].includes(id)","id==='knife'")
    replace(770,775,"""  if(id==='knife'){
   part(0,0,.136,.07,.155,.04,brass)
   part(0,0,.39,.036,.13,.48,steel)
   part(0,-.067,.39,.027,.02,.49,edge)
   part(0,-.04,.63,.039,.18,.065,edge).rotation.x=.32""")
    sub(795,"'wild','log'","'wild','log','water'")
    sub(1360,'foodLine()+','')
    sub(1361,"<em style=\"width:'+Math.max(0,power-100)+'%\"></em>","")
    sub(1361,"<span>'+foodLine()+'</span>","<span>'+W.hands[s.hand][0]+'</span>")
    line(1390,"const chestNames={}")
    line(1391,lines[1390].split(",knife:")[0].replace('只剩一份米时，两份野菜能熬粥。','路边采来的野菜。').replace('和冬菜一起做鱼汤饭。','在灶房做鱼肉饭。').replace('山里摘的冬果，趁新鲜卖掉。','吃一枚恢复 5 点精力。')+'}')
    sub(1407,'4.3 *','3.3 *')
    sub(1444,'(i+7)%8','(i+5)%6')
    line(1454,"  if(k==='field'&&!s.plants.some(Boolean))return s.watered.every(d=>d===s.day)?'已浇水':'靠近田畦浇水'")
    line(1458," if(!a.tool)return 'E　'+a.label")
    sub(1466,"field:'clear',well:'water',trunk:'log',twig:'wood'","field:'clear',trunk:'log',brush:'clear'")
    sub(1469,"saw:'log',","")
    replace(1474,1483,"""  try{result=W.act(s,'strike',me().yaw)}
  catch(e){stop169();return note(e.message)}""")
    line(1486," const len=!a?320:({wood:s.hand==='axe'?520:1050,rock:640,fish:1450,log:380})[id]||460")
    line(1526,"""Object.assign(chestTips,{knife:'砍树，也能清理灌木。',axe:'快速砍树。',pick:'凿取塘后石料。',rod:'在芦苇塘钓鱼。',hoe:'清理田畦杂草。',pail:'给清好的田畦浇水。'})
for(let [k,r] of Object.entries(W.dishes))chestTips[k]='恢复 '+r[1]+' 点精力。'""")
    line(1548," const tools=s=>s.belt.filter(k=>W.owned(s,k))")
    sub(1336,",confirmOp=''","")
    sub(1432,',armed169','')
    for i in [1376,1446,1484]:sub(i,'armed169=null;','')
    line(1812,'')
    line(353,'')
    sub(1922,",soft('清晨叮嘱 '+(s.hints?'开':'关'),'hint')","")
    sub(1922,"出门前记得吃饭，回家后把米柴存进家仓。","按 B 吃背包里的饭。")
    sub(1920,"熬到凌晨两点会大幅损失精力。","睡足七小时可恢复全部精力。")
    line(1598,"   if(tool)actions=button(s.hand===k?'已装备':'拿在手上',':equip '+k,'main')+button('左移',':shift '+k)")
    line(1603,"""   if(fromBag&&(k==='fruit'||W.dishes[k])){
    const gain=Math.min(100-s.power,k==='fruit'?5:W.dishes[k][1])
    actions+=button('吃 +'+gain,k==='fruit'?'snack':'eat '+k,'main')
   }""")
    sub(1604,"k==='lunch'?'今日 '+s.lunch.length+' / '+s.boxCap:","")
    replace(1816,1858,snippet('table'))
    replace(1862,1864,""" const r=s.me
 show('竹溪老宅',say(r?'「饭做好了，带一碗路上吃吧。」':'「走累了，回屋烤烤火。」')+
 tip('家仓　米 '+W.rice(s)+'　柴 '+W.wood(s)+'　·　精力 '+s.power+'/100')+""")
    sub(1891,'1–8','1–6')
    sub(1891,'先拿斧头去西坡试试。','按 E 采摘和拾取。')
    line(1896,'')
    line(1907," case 'inn':show('客店 · 小憩',row(b('白饭 +20 · 12文','meal'),b('借灶 · 自备米柴','kitchen'))+sleepUI(near('city')?20:12)+row(soft('行路',':map')));break")
    sub(1913,'W.cost(s,e)','e')
    line(1919," case 'ledger':show('母子的账本',tip('精力 '+s.power+'　家中余米 '+W.rice(s)+'　余柴 '+W.wood(s))+s.days.slice().reverse().map(d=>line('冬'+(d.day+14)+'日　'+d.cash+'文'+tip('次晨精力 '+d.energy))).join('')+head('最近动静')+s.log.slice(0,40).map(x=>line(x)).join(''));break")
    sub(1922,'1–8','1–6')
    sub(1922,'E 互动','E 采摘、拾取与互动')
    sub(1923,"line('吃饱的日子',s.days.filter(d=>d.food&&d.mom).length+' / 14')+","")
    sub(1938,'W.cost(s,ep)','ep')
    sub(1943,"['水井',921,587.67,'well'],","")
    sub(2053,"s.momMiss?'「这两天有点乏，灶上我慢慢来。」':s.advice||","")
    line(2114,'')
    sub(2133,"op==='box'","op==='pack'")
    line(2138,'')
    sub(2264,"dist*(W.buff(s)==='veg'?.5:1)","dist")
    sub(2296,"s.hand==='knife'?'palm':'knife'","'knife'")
    sub(2297,"[1-8]","[1-6]")
    # Keep unrelated code byte-for-byte unchanged.
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    out='\n'.join(lines)
    return (text[:start]+out+text[end:]).replace('V1.69.0','V1.70.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
