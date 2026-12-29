from pathlib import Path
import sys,re,shutil
src=Path(sys.argv[1] if len(sys.argv)>1 else 'cs')
dst=Path(sys.argv[2] if len(sys.argv)>2 else 'next')
base=Path(__file__).parent
dst.mkdir(exist_ok=True)
def grab(pattern,s):
 m=re.search(pattern,s)
 if not m:raise Exception(pattern)
 return m.groups()
def patch(s):
 if 'templeInterior(' in s:raise Exception('duplicate')
 k=s.index('kaifu:!0');end=s.index('return{init:',k)
 j=s.rindex('.build({gateOnly:',0,k);a=s.rindex('roughness:.83',0,j);b=s.rindex('function ',0,a)
 buf=s[b:s.index('computeVertexNormals();let',j)]
 spec,gate,root,color=grab(r'function \w+\((\w+),(\w+)=!1\).*?\(\),(\w+)=new \w+,\w+=new Map,\w+=new \w+,\w+=new (\w+),',buf[:500])
 params,=grab(r'\.build\((\{gateOnly:.*?\})\)',buf)
 figure,=grab(r'figure:(\w+)',params)
 tex,mesh,plane,basic=grab(r'let \w+=new (\w+)\(\w+\);\w+.colorSpace=\w+,\w+.anisotropy=4;let \w+=new (\w+)\(new (\w+)\(.*?\),new (\w+)\(\{map:',buf)
 geo,att=grab(r'let \w+=new (\w+);\w+.setAttribute\("position",new (\w+)',buf)
 sig,=grab('('+r'function '+figure+r'\([^)]*\)\{)',buf)
 types='{Texture:%s,Mesh:%s,Plane:%s,Basic:%s,Geo:%s,Attribute:%s,Color:%s}'%(tex,mesh,plane,basic,geo,att,color)
 args=sig.split('(')[1].split(')')[0].split(',')
 scale=args[3];kind=args[4]
 add='const sanctuary161=!'+gate+'&&!'+spec+'?.scholar?templeInterior('+params+','+types+','+root+',!!'+spec+'):null;'
 # construct after palettes and primitive batches have been initialized
 buf=buf.replace(sig,add+sig+'if(sanctuary161&&'+scale+'>=1.05&&'+kind+'!=="财神")return sanctuary161.statue(...arguments);')
 at=buf.index('uniforms:{time:')
 at=buf.rindex('let ',0,at)
 buf=buf[:at]+'sanctuary161?.build();'+buf[at:]
 o=s.index('computeVertexNormals();let',j)
 stage,=grab('kaifu:!0,stage:(\\w+)',s[k:end])
 restore,=grab('function (\\w+)\\(',s[k:end])
 holder,=grab(r'(\w+).className="kf"',s[s.rindex('?.guide||',0,k):k])
 cam,ctrl=grab(r'camera:(\w+).position.toArray\(\),aim:(\w+).target',s[k:end])
 action='templeViews('+stage+','+holder+','+restore+','+cam+','+ctrl+');'
 s=s[:b]+(base/'temple.js').read_text()+'\n'+(base/'views.js').read_text()+'\n'+buf+s[o:end]+action+s[end:]
 return s.replace('V1.60.9','V1.61.0')
for name in ['古开福寺','麓山寺','竹溪归乡','长沙山水']:
 (dst/(name+'.html')).write_text(patch((src/(name+'.html')).read_text()))
if Path('online.js').exists():
 data=patch(Path('online.js').read_text())
 start=data.index('if(location.search.includes("zhuxi")')
 Path('gallery-new.js').write_text(data[:start]+(base/'entry.js').read_text()+'\n'+data[start:])
