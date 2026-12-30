"""Upgrade a verified private V1.75.0 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='047d4ef6b452e030c22f476e7abd7275cfdecd583cc235a49bcfd35b6775f967'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.75.0')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    def before(i,txt):line(i,txt+'\n'+changes.get(i,lines[i-1]))
    line(1221,snippet('ground'))
    for i in range(1222,1242):line(i,'')
    line(1250,'  fill(x,d,yr)')
    before(3192,snippet('start'))
    before(3193," await progress176('正在准备老宅与行路',86)")
    before(3217," intro176.remove();delete window.__ice.boot176;delete window.__ice.first176")
    sub(3218,"$('paper').textContent","document.getElementById('enter176')?.remove();$('veil').hidden=false;$('paper').textContent")
    engine=[]
    def replace(a,b):
        nonlocal text
        if text.count(a)!=1:raise ValueError(a)
        text=text.replace(a,b)
        engine.append([a,b])
    # Only the OpenGame canvas bypasses the gallery's overview and thumbnail.
    replace(' const sprouts=(x,z)=>{',snippet('rice')+'\n const sprouts=(x,z)=>{\n  if(window.__ice?.grove)return ricePlan176(x,z)')
    replace('function tuft(x,z,y,scale,k,key){\n  if(!near.has(key))near.set(key,batch())\n  const g=near.get(key),i=g.p.length/3',
            'function tuft(x,z,y,scale,k,key,data,random=rng){\n  if(!data&&!near.has(key))near.set(key,batch())\n  const g=data||near.get(key),i=g.p.length/3')
    replace('let ang=rng()*6.28,H=scale*(.83+.34*rng())','let ang=random()*6.28,H=scale*(.83+.34*random())')
    replace('   sprouts(x,z)\n   px=x;pz=z\n  }','   sprouts(x,z)\n   px=x;pz=z\n  }\n  if(arguments.length>3&&window.__ice?.grove)riceWork176()')
    replace('function lm(n,e,t){let i=t==="SCENE-002",','function lm(n,e,t){let i=t==="SCENE-002",play176=i&&!!window.__ice?.boot176,')
    replace('o.setPixelRatio(Math.min(1.6,window.devicePixelRatio)),o.shadowMap.enabled','o.setPixelRatio(Math.min(play176?1:1.6,window.devicePixelRatio)),o.shadowMap.enabled')
    replace('function i1(O){if(w=0,v||m)return;if(T&&O-b<31)','function i1(O){if(w=0,v||m||play176&&!g)return;if(T&&O-b<31)')
    replace('o1(),X(),O.tris=F.toLocaleString','o1(),play176||X(),O.tris=F.toLocaleString')
    replace('O.img=a.toDataURL("image/webp",.78)','play176||(O.img=a.toDataURL("image/webp",.78))')
    replace('),Z=await Promise.all([O,...i?_r.map', '),early176=play176&&window.__ice.first176(),Z=await Promise.all([O,...i?_r.map')
    replace('].map(G=>i&&(((window.startCounty','].map(G=>G===O&&early176?early176.then(data=>data||R(G)):i&&(((window.startCounty')
    replace('))),[W,...$]=await Promise.all(Z.map(G=>G.scene?', '))),step176=play176&&await window.__ice.boot176("正在铺设山川与道路",48),[W,...$]=await Promise.all(Z.map(G=>G.scene?')
    replace('let r=Uint8Array.from(atob(n[s]),o=>o.charCodeAt(0));return new Response(new Blob([r])','let r;if(Uint8Array.fromBase64)r=Uint8Array.fromBase64(n[s]);else{let bytes=atob(n[s]);r=new Uint8Array(bytes.length);for(let j=0;j<r.length;j++)r[j]=bytes.charCodeAt(j)}return new Response(new Blob([r])')
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (text[:start]+'\n'.join(lines)+text[end:]).replace('V1.75.0','V1.76.0'),dict(engine=engine,edits=edits)
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
