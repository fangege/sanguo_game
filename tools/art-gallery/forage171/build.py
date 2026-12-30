"""Upgrade a verified private V1.70.0 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='c2646f869c50c09f71518455efedbfdb8222a1d08294b40b42fab0b58f1ad124'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.70.0')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    sub(2,"'冬果'","'野果'")
    sub(2,"'野菜',8,0,0","'野菜',8,0,3")
    # Old saves without per-plant ids use the original two indices.
    sub(12,'nodes[id][0]-1-i','(forage(id)?2:nodes[id][0])-1-i')
    line(17,snippet('patches')+'\n'+lines[16]+"\n  if(forage(id))return plots[id][j]")
    sub(37,'if(dist','if(!forage(id)&&dist')
    sub(40,'摘冬果','摘野果')
    sub(69,"id==='fish'","id==='fish'||id==='wild'")
    line(74,"  if(forage(id))return [items[id][0]+' +'+amt+'　·　这次能卖 '+amt*price(s,id)+' 文',a]\n"+lines[73])
    sub(140,'fruit:[2,15','fruit:[plots.fruit.length,15')
    sub(140,'wild:[2,10','wild:[plots.wild.length,10')
    sub(325,"'rock','fruit'","'rock','fruit','wild'")
    sub(347,'冬果','野果')
    sub(440,"['wood','rock','fruit','fish','log']",'tradeGoods')
    line(442,'    const available=saleQty(s,item)')
    line(443,"    if(op==='bulk')a=available;else check(a<=available,'已留两天口粮和柴，可在铺子解除保护')")
    sub(511,'{recipes','{plots,forage,quote,yieldLabel,nearby,recipes')
    line(607,snippet('plants')+'\n'+lines[606])
    line(632,'')
    line(633,'')
    line(677,"   g.visible=!W.spent(s,id,j)&&(!W.forage(id)||W.dist(s.pos,W.point(id,j))<25)")
    sub(733,'plan(s,key)','plan(s,key,plant=null)')
    sub(734,'b=W.xy(key)','b=plant||W.xy(key)')
    sub(739,'if(id!=null','if(plant)points=local(a,b,closed)\n  else if(id!=null')
    sub(776,'{at,length:len','{plant,at,length:len')
    sub(1528,'if(dist>16','if((W.forage(id)&&W.spent(s,id,0)&&W.spent(s,id,1))||dist>16')
    line(1533,""" for(const el of gleams){
  const [k,j]=el.plot,p=W.point(k,j),d=W.dist(s.pos,p)
  if(d>10||d<1.35||W.spent(s,k,j)||me().ride){el.hidden=true;continue}
  const v=T.vec([...p,(z.f.floor(...p)??z.f.base(...p))+(k==='fruit'?.115:.074)]).project(z.camera)
  el.hidden=v.z>1||v.z<0||Math.abs(v.x)>.96||Math.abs(v.y)>.9
  if(!el.hidden){el.style.left=(v.x+1)*50+'%';el.style.top=(1-v.y)*50+'%'}
 }
}""")
    line(1550,lines[1549].replace('路边采来的野菜。','带到集镇，可和野果一起卖。'))
    line(1585,"""#zx .trail171{display:flex;flex-wrap:wrap;gap:6px;margin:.45em 0}
#zx .trail171 button{display:inline-flex;align-items:center;gap:5px;padding:6px 10px}
#zx .trail171 .sprite{width:1.75em;height:1.75em}
#zx .glint171{position:absolute;pointer-events:none;width:15px;height:20px;transform:translate(-50%,-50%);filter:drop-shadow(0 1px 3px #ab5315)}
#zx .glint171:after{content:'';position:absolute;inset:0;background:#fff2ad;clip-path:polygon(50% 0,62% 39%,100% 50%,62% 61%,50% 100%,38% 61%,0 50%,38% 39%);animation:shine171 1.65s ease-in-out infinite alternate}
@keyframes shine171{from{transform:scale(.48);opacity:.65}to{transform:scale(1);opacity:1}}
#zx:has(#veil:not([hidden])) .glint171{display:none}
@media(prefers-reduced-motion:reduce){#zx .glint171:after{animation:none}}
`
const gleams=[]
for(let [id,plots] of Object.entries(W.plots))plots.forEach((p,j)=>{
 const mark=document.createElement('span')
 mark.className='glint171';mark.hidden=true;mark.plot=[id,j]
 $('zx').insertBefore(mark,$('status'));gleams.push(mark)
})""")
    line(1614,"  if(W.forage(k)&&!W.nearby(s,k,3).length)return '这一片已采完'\n"+lines[1613])
    line(1617," if(W.forage(a.id))return 'E　'+W.yieldLabel(s,a.id)\n"+lines[1616])
    sub(2049,'冬果','野果')
    line(2049," (s.sold?'':tip('出门按 E 采野果、挖野菜，去东屯渡集卖钱。'))+"+changes[2049])
    sub(2054,"hot('卖山货','bulk')","hot('卖山货'+(W.quote(s)?' +'+W.quote(s)+' 文':''),'bulk')")
    line(2054," tip('野果 '+W.price(s,'fruit')+' 文／枚　野菜 '+W.price(s,'wild')+' 文／份')+\n"+changes[2054])
    sub(2128,"name(trip.to)","(trip.plant?W.items[trip.to][0]:name(trip.to))")
    line(2148,snippet('find')+'\n'+lines[2147])
    sub(2152,"show('竹溪行路',row","show('竹溪行路',marketTrail()+row")
    line(2271,"   if(action==='seek')return seekPlant(k)\n"+lines[2270])
    sub(2454,"note('抵达'+name(q.to)+' · E 互动')","note(q.plant?'找到'+W.items[q.to][0]+' · 按 E 采集':'抵达'+name(q.to)+' · E 互动')")
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (text[:start]+'\n'.join(lines)+text[end:]).replace('V1.70.0','V1.71.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
