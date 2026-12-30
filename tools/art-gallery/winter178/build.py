"""Upgrade a private V1.77.0 build. Do not commit the model bundle."""
from pathlib import Path
import hashlib,json,sys
root=Path(__file__).resolve().parent
def part(s):return (root/(s+'.js')).read_text().rstrip()
def patch(s):
    changes=[]
    def edit(a,b):
        nonlocal s
        if s.count(a)!=1:raise ValueError((a[:85],s.count(a)))
        changes.append([a,b])
        s=s.replace(a,b)
    def span(a,b,replacement):
        i=s.index(a);j=s.index(b,i)
        edit(s[i:j],replacement+'\n')
    first=s.index('function Winter(){')
    last=s.index(')({scene:lm',first)
    assert hashlib.sha256(s[first:last].encode()).hexdigest()=='98611ec6b120ee96eb1a1947431bf772b8209a6674f7f39e4eb254fdd1ead85c'
    span(' function wildPlace(p){',' function cleared(s,site)',part('regions'))
    edit("if(y==null||f.afloat(x,d))continue","if(y==null||f.afloat(x,d)||solid177.hit(x,d))continue")
    edit('sleep?50:40','sleep?50:s.power')
    edit("  case 'wait':spend(s,s.t<1440&&s.t+n>=1440&&night({...s,t:1440})===\"bandit\"?1440-s.t:n);break","""  case 'wait':spend(s,s.t<1440&&s.t+n>=1440&&night({...s,t:1440})==="bandit"?1440-s.t:Math.min(n,1560-s.t));break
  case 'daybreak':{
   check(s.t>=1560,'还没到凌晨两点')
   s.stay=false
   dawn(s,home?'home':'none',false)
   msg=home?'在家睡到清晨 · 精力 '+s.power:'原地熬到天亮 · 精力未恢复'
   break
  }""")
    edit("function nightGate(){",part('close')+"\nfunction nightGate(){")
    edit("if(!mode)return false\n stop169()", "if(!mode)return finishDay178()\n stop169()")
    edit("  if(s.t>=1560)panel('late')\n  note(msg)", "  if(!finishDay178())note(msg)")
    edit("else if(s.t>=1560)panel('late');else close()","else close()")
    edit("note(result[1]);if(s.t>=1560){stop169();panel('late')}","note(result[1])")
    edit("if(s.t>=1560&&!s.end)return panel('late');","if(finishDay178())return;")
    edit("  if(s.t>=1560)return panel('late')\n","")
    edit("if(s.t>=1560){cancelWalk();panel('late')}","")
    edit("if(!nightGate()&&s.t>=1560)panel('late')","nightGate()")
    for needle in [" case 'late':show(", "   if(action==='shelter')"]:
        line=s[s.index(needle):].splitlines()[0]
        edit(line,'')
    edit("soft('通宵到天亮','sleep none')","near('home')?soft('睡到清晨','sleep'):soft('熬到天亮 · 不回精力','sleep none')")
    edit('零点后，交出全部铜钱且满 100 文才放行，仅限当晚本区。睡足七小时可恢复全部精力。','零点后野外有匪，满 100 文交出全部随身钱才可在本区通行。凌晨两点，在家自动睡到六点，在外原地过夜，精力不恢复。')
    edit('function xp(n,e,t){',part('fields')+"\nfunction xp(n,e,t){")
    edit('u=new a5,d=tp(s);u.add(d)', 'u=new a5,d=tp(s);const fields178=window.__ice?.grove?fieldKit178():null;let yr178=-1;u.add(d)')
    edit('for(let S=0;S<v.count;S++){if(v.userData.trunks','if(v.name==="CS-028")fields178?.far(c.get(v));for(let S=0;S<v.count;S++){if(v.userData.trunks')
    edit('b.userData.source=_,u.add(b),v.children.push(b)', 'b.userData.source=_,fields178?.swap(b,_,E===2),u.add(b),v.children.push(b)')
    edit('if(r&&g!==r.serial){g=r.serial;for(let E of o.values())if(E.level===2)for(let _ of E.children){let C=_.userData.source;_.geometry!==C.geometry&&(_.geometry=C.geometry,_.boundingSphere=null)}}',"""if(r&&g!==r.serial||fields178&&yr178!==window.__ice.season178){
 g=r?.serial;yr178=window.__ice?.season178
 for(let E of o.values())if(E.level)for(let _ of E.children){
  let C=_.userData.source
  if(fields178&&C.name==='CS-028')fields178.swap(_,C,E.level===2)
  else if(E.level===2&&_.geometry!==C.geometry){_.geometry=C.geometry;_.boundingSphere=null}
 }
}""")
    edit('x(),u.removeFromParent(),d.geometry.dispose()', 'x(),fields178?.dispose(),u.removeFromParent(),d.geometry.dispose()')
    edit('window.__ice={grove:true,','window.__ice={grove:true,season178:3,')
    edit('  f.bank166?.update(x,d,yr,','  window.__ice.season178=yr\n  f.bank166?.update(x,d,yr,')
    edit('m=Op(c,d),g=t.base(f,h);','m=window.__ice?.grove&&d.crop==="稻谷"?(window.__ice.season178+1)%4:Op(c,d),g=t.base(f,h);')
    return s.replace('V1.77.0','V1.78.0'),changes
if __name__=='__main__':
    src,dst=sys.argv[1:]
    result,changes=patch(Path(src).read_bytes().decode())
    if dst=='--edits':print(json.dumps(changes,ensure_ascii=False))
    else:
        if Path(src).resolve()==Path(dst).resolve():raise ValueError('Provide a different output path')
        Path(dst).write_bytes(result.encode())
