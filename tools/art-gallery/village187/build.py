from pathlib import Path
import sys,json,base64
def patch(s):
 edits=[]
 def edit(a,b):
  nonlocal s
  assert s.count(a)==1,(a[:75],s.count(a))
  s=s.replace(a,b);edits.append([a,b])
 anchor='const cityLots162=new WeakMap()'
 edit(anchor,Path(__file__).with_name('clay.js').read_text()+anchor)
 edit('async function c1(O){let R=G=>','async function c1(O){let startClay187=i&&loadClay187();let R=G=>')
 edit('J=Z[0];if(v){for(let G of[W,...$])','J=Z[0];if(startClay187)await startClay187;if(v){for(let G of[W,...$])')
 edit('const locations=new Map, key=','const mud=clayLots187(group),locations=new Map, key=')
 edit('use[i]?.[j]??(id===38?1:2),v.name','use[i]?.[j]??(id===38?1:2),v.name,j!==[3,0,3,0,3,0,3,0,3,0,0][i]')
 edit('locations.set(key(x,z),[k])','locations.set(key(x,z),[k,null,k===1||k===2])')
 edit('if(!loc){retained.push(j);continue}\n    const [k]=loc',"""if(!loc){
     if(src.name==='CS-039'&&!src.userData.yard?.has(j)&&mud.add(m.clone().scale(dim),'散户'))continue
     retained.push(j);continue
    }
    const [k,vname,pick]=loc
    if((pick||k===2)&&mud.add(m.clone().scale(dim),vname||'村外'))continue""")
 edit('embank166(group,ground164,model,surface)',"""embank166(group,ground164,model,surface,mud)
  group.userData.clay187=mud.finish()
  stats[6]=group.userData.clay187?.lots.length||0""")
 edit('function embank166(group,ground,model,surface){','function embank166(group,ground,model,surface,mud){')
 edit('function house(id,x,z,w,h,d,r=0){',"""function house(id,x,z,w,h,d,r=0,choice=null,area='两岸'){
  const take=choice??(id===303||id===302||id===304&&[797.1,815.51,851.08,845.24].includes(x))""")
 edit('q.setPosition(...unit(x,H,z));list.get(id).push(q)',"""q.setPosition(...unit(x,H,z));if(!take||!mud.add(q,area))list.get(id).push(q)""")
 edit('for(let [id,x,z,w,h,d,r,tag]of county167.houses){',"""const selected187=selectClay187(county167.houses)
 for(let row of county167.houses){
  const [id,x,z,w,h,d,r,tag]=row""")
 edit('else house(id,x,z,w,h,d,r)','else house(id,x,z,w,h,d,r,selected187.has(row),"片区"+tag)')
 edit('for(const [id,matrices]of list){\n  const geom=model','for(const [id,matrices]of list){\n  if(!matrices.length)continue\n  const geom=model')
 edit('function x(v){if(v)i.userData.bank166?.sight','function x(v){i.userData.clay187?.update(v);if(v)i.userData.bank166?.sight')
 return s.replace('V1.86.0','V1.87.0'),edits
if __name__=='__main__':
 inp,asset,out=sys.argv[1:4]
 text,edits=patch(Path(inp).read_text())
 model=base64.b64encode(Path(asset).read_bytes()).decode()
 anchor='<script>'
 assert anchor in text
 Path(out).write_text(text.replace(anchor,'<script id="clay187" type="application/octet-stream">'+model+'</script>\n'+anchor,1))
 if len(sys.argv)>4:Path(sys.argv[4]).write_text(json.dumps(edits,ensure_ascii=False))
