import json, math, collections, ctypes as C
from pathlib import Path
Path('dist').mkdir(exist_ok=True)
data=json.load(open('world.json'))
land={int(p):c for p,c in data['land'].items()}
town={int(p):n for p,(n,t) in data['sites'].items() if t=='city'}
sites={int(p):(n,t) for p,(n,t) in data['sites'].items()}
sizes=collections.Counter(land.values())
palette=['#82c6af','#ecbb76','#99bcee','#c99ec8','#bed88d','#e88d7b','#6fbaca','#dcd0a1','#98cfdb','#c7b9e5','#89ba83','#db9899']
T=25; H=math.sqrt(3)*T/2
def xy(p):
 y,x=divmod(int(p),80)
 return 35+T*(x+.5*(y%2)),198+H*y
def coord(x,y):return f'{x:.2f},{y:.2f}'
def verts(p):
 x,y=xy(p)
 return [(x+a*T/2,y+b*H/3) for a,b in [(0,-2),(1,-1),(1,1),(0,2),(-1,1),(-1,-1)]]
def near(p):
 y,x=divmod(p,80);i=y%2
 return [p-80+i,p+1,p+80+i,p+79+i,p-1,p-81+i]
neighbors={k:set() for k in town}
for p,c in land.items():
 for q in near(p):
  if q in land and land[q]!=c:neighbors[c].add(land[q])
import random
rng=random.Random(330)
colors={};use=collections.Counter()
def dist(a,b):return sum((int(a[i:i+2],16)-int(b[i:i+2],16))**2 for i in [1,3,5])**.5
while len(colors)<61:
 c=max([k for k in town if k not in colors],key=lambda k:(len(neighbors[k]&colors.keys()),len(neighbors[k]),sizes[k]))
 adj=neighbors[c]&colors.keys()
 def score(col):
  if col in [colors[i] for i in adj]:return -9999
  return min([dist(col,colors[i]) for i in adj]+[134])-use[col]*11+rng.random()*17
 colors[c]=max(palette,key=score);use[colors[c]]+=1
s=[];a=s.append
a("""<svg xmlns="http://www.w3.org/2000/svg" width="2040" height="1320" viewBox="0 0 2040 1320" font-family="Noto Sans CJK SC,Microsoft YaHei,sans-serif">
<defs><clipPath id="sea"><rect x="24" y="155" width="1992" height="1080" rx="12"/></clipPath>
<pattern id="waves" width="42" height="23" patternUnits="userSpaceOnUse"><path d="M2 6q7 -4 14 0t14 0 M19 18q5 -3 10 0" fill="none" stroke="#528f95" stroke-width=".95" opacity=".3"/></pattern>
<pattern id="hill" width="82" height="52" patternUnits="userSpaceOnUse"><path d="M6 22l10 -12 10 12 -4 -2 M20 22l10 -15 11 15 M49 42l7 -10 8 10 M59 43l10 -14 10 14" fill="none" stroke="#486464" stroke-width="1.25" opacity=".46"/></pattern>
<linearGradient id="sky" x1="0" y1="0" x2="1" y2=".85"><stop stop-color="#142d32"/><stop offset="1" stop-color="#233f41"/></linearGradient>
</defs>
<rect width="2040" height="1320" fill="#0d2229"/>
<rect x="24" y="155" width="1992" height="1080" rx="12" fill="url(#sky)"/>
<rect x="24" y="155" width="1992" height="1080" rx="12" fill="url(#hill)"/>""")
def txt(x,y,v,fs=20,color='#fff4d7',align='start',extra=''):
 a(f'<text x="{x}" y="{y}" font-size="{fs}" fill="{color}" text-anchor="{align}" {extra}>{v}</text>')
def path(d,style):a(f'<path d="{d}" {style}/>')
def hexagon(p):return 'M'+' '.join(coord(*v) for v in verts(p))+'Z'
def dot(x,y,r,col):a(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{col}"/>')
def icon(x,y,kind):
 if kind=='port':
  dot(x,y,8,'#143346');dot(x,y,5,'#8ce6f2');dot(x,y,2.6,'#173342')
 elif kind=='gate':path(f'M{x-8} {y+6}v-13h4v4h3v-4h3v4h3v-4h4v13h-6v-6h-5v6Z','fill="#742f25" stroke="#ffe8ba" stroke-width="1.35"')
 elif kind=='peak':path(f'M{x-7} {y+6}l7 -13 7 13Z','fill="#baa580" stroke="#152b31" stroke-width="1.55"')
 elif kind=='shore':path(f'M{x} {y-6}l6 6 -6 6 -6 -6Z','fill="#153c4c" stroke="#99dcee" stroke-width="1.55"')
txt(56,55,'三 国 乱 世     /     舆 图 志     01',20,'#cdaa70',extra='font-weight="bold"')
txt(52,122,'城池辖区全图',58,extra='font-family="Noto Serif CJK SC,SimSun,serif" font-weight="bold"')
txt(450,115,'190 年   ·   196 年   ·   228 年',25,'#99bdb5')
for x,v,n in [(1260,'61','城池'),(1465,'1,207','可通行陆地格'),(1750,'0','无归属格')]:
 txt(x,86,v,49,'#f0cd8d',extra='font-weight="bold"')
 txt(x,123,n,21,'#b9d3c9')
path('M1195 40v83 M1405 40v83 M1690 40v83','stroke="#36565b" stroke-width="2"')
water={p for p in range(80*47) if data['rows'][p//80][p%80]=='~'}
for lake in data['lakes'].values():water.update(int(x+y*80) for x,y in lake)
sea=''.join(hexagon(p) for p in water)
a('<g clip-path="url(#sea)">')
path(sea,'fill="#154252" stroke="#154252" stroke-width="1.4"')
path(sea,'fill="url(#waves)"')
a('</g>')
for line in data['rivers']:
 v='M'+' '.join(coord(*xy(y*80+x)) for x,y in line)
 path(v,'stroke="#5094a5" fill="none" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" opacity=".82"')
a('<g id="cells" stroke="#153a40" stroke-width=".78">')
for p,c in land.items():a(f'<path data-p="{p}" data-c="{c}" d="{hexagon(p)}" fill="{colors[c]}"/>')
a('</g><g id="decor" pointer-events="none">')
rim=[];seams=[]
for p,c in land.items():
 vs=verts(p)
 for i,q in enumerate(near(p)):
  if land.get(q)==c or q in land and q<p:continue
  (seams if q in land else rim).append('M'+coord(*vs[i])+'L'+coord(*vs[(i+1)%6]))
path(''.join(rim),'stroke="#a4ccc1" stroke-width="1.28" fill="none"')
path(''.join(seams),'stroke="#142933" stroke-width="3.4" stroke-linecap="round" fill="none"')
path(''.join(seams),'stroke="#f9e7ba" stroke-width="1" stroke-linecap="round" fill="none"')
for p,(name,k) in sites.items():icon(*xy(p),k)
for p in data['shore']:icon(*xy(p),'shore')
for x,y in data['peaks'].values():icon(*xy(x+y*80),'peak')
for p,name in town.items():
 x,y=xy(p)
 a(f'<rect x="{x-23}" y="{y-12.5}" width="46" height="25" rx="5" fill="#10292d" stroke="#eed7a3" stroke-width="1.4"/>')
 txt(x,y+6.5,name,18.5,'#fff6de','middle','font-weight="bold"')
a('</g>')
a('<g id="legend">')
a('<rect x="74" y="531" width="418" height="243" rx="12" fill="#0f272c" stroke="#56706c"/>')
txt(100,578,'读图',26,'#eed19a',extra='font-weight="bold"')
txt(100,619,'城名所在格为城池，粗线为辖界。',21,'#e2e9d9')
txt(100,654,'相邻辖区用异色区分，远处可同色。',21,'#e2e9d9')
for idx,(k,name) in enumerate([('gate','关隘'),('port','港口'),('shore','海港'),('peak','五岳')]):
 x=112+idx*94
 icon(x,705,k);txt(x+16,712,name,19)
txt(100,751,'深色山地和水域不划入辖区。',19,'#99bab3')
a('</g>')
a('<g id="index">')
a('<rect x="1512" y="921" width="450" height="253" rx="12" fill="#0c2933" stroke="#628687"/>')
txt(1540,965,'辖区一览',26,'#f0cd8d',extra='font-weight="bold"')
for j,k in enumerate(['襄平','长安','洛阳','许昌','成都','长沙','建业','交趾']):
 c=next(p for p in town if town[p]==k)
 x=1545+j%2*205;y=1012+j//2*43
 a(f'<rect x="{x}" y="{y-15}" width="15" height="15" rx="3" fill="{colors[c]}"/>')
 txt(x+25,y,k,21);txt(x+157,y,f'{sizes[c]} 格',20,'#c5dfd7','end')
a('</g>')
txt(119,232,'北',20,'#efdaae','middle')
path('M119 243l-13 45 13 -10 13 10Z','fill="#eed39c"')
path('M119 247v29l10 8Z','fill="#674a35"')
txt(53,1288,'按地形和道路计算通行距离。关隘、港口归入所在城池辖区，驻军控制权独立。',22,'#b6cfc7')
txt(1985,1288,'三国乱世    M5.33.0',22,'#d8b77e','end','font-weight="bold"')
a('</svg>')
svg=''.join(s)
Path('districts.svg').write_text(svg)
def render(path,scale):
 lib=C.CDLL('librsvg-2.so.2');ca=C.CDLL('libcairo.so.2')
 def fn(lib,name,restype,*args):
  f=getattr(lib,name);f.argtypes=args;f.restype=restype;return f
 P,I,F=C.c_void_p,C.c_int,C.c_double
 doc=fn(lib,'rsvg_handle_new_from_file',P,C.c_char_p,P)(b'districts.svg',None)
 assert doc
 surf=fn(ca,'cairo_image_surface_create',P,I,I,I)(0,int(2040*scale),int(1320*scale))
 ctx=fn(ca,'cairo_create',P,P)(surf)
 fn(ca,'cairo_scale',None,P,F,F)(ctx,scale,scale)
 assert fn(lib,'rsvg_handle_render_cairo',I,P,P)(doc,ctx)
 assert not fn(ca,'cairo_surface_write_to_png',I,P,C.c_char_p)(surf,str(path).encode())
render('proof.png',.6)
render('dist/M5.33.0-城池辖区全图.png',1.5)
minimal={k:data[k] for k in ('sites','land','shore','isolated','via','years')}
out=Path(__file__).with_name('map5330.template.html').read_text().replace('__SVG__',svg).replace('__DATA__',json.dumps(minimal,ensure_ascii=False)).replace('__REL__',Path('colors.json').read_text()).replace('__COUNT__',json.dumps(dict(sizes)))
Path('dist/M5.33.0-交互辖区图.html').write_text(out)
Path('interactive.js').write_text(out.split('<script>')[1].split('</script>')[0])
