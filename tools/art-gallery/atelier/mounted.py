"""Regenerate mounted characters from private master GLBs and aligned face maps.

Run from the gallery directory with Python, numpy and scipy. The checked-in
TSV is an art assignment only. It does not determine game attributes.
"""
from forge import *
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
assets = root / 'assets'
spec = [line.split('\t') for line in (root/'atelier/roster.tsv').read_text(encoding='utf8').splitlines()[1:]]
def read(id):
 b=(assets/(id+'.glb')).read_bytes()
 n=struct.unpack_from('<I',b,12)[0]
 return json.loads(b[20:20+n]),b[28+n:]

def make(i):
 key,base,name,hat,wep,col,steel,horse,beard,size=spec[i];size=int(size)*.01;L=int(beard)*.01
 civil=base=="HERO-403"
 g,b=read(base)
 vi=g['images'][0]['bufferView'];im=g['bufferViews'][vi];jpg=(assets/'faces'/(key+'.jpg')).read_bytes();im['byteLength']=len(jpg)
 buf=bytearray(b[:im['byteOffset']]+jpg)
 g['nodes'][0]['name']=name;g['images'][0]['name']=name
 def acc(a,norm=False):
  buf.extend(b'\0'*(-len(buf)%4))
  idx=len(g['accessors']);v=len(g['bufferViews']);g['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes));buf.extend(a.tobytes())
  x=dict(bufferView=v,type=['','SCALAR','VEC2','VEC3','VEC4'][1 if a.ndim==1 else a.shape[1]],count=len(a),componentType={'f':5126,'B':5121,'H':5123}[a.dtype.char])
  if norm:x['normalized']=True
  if a.dtype.char=='f':x.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  g['accessors'].append(x);return idx
 def arr(k):
  a=g['accessors'][k];st=g['bufferViews'][a['bufferView']]['byteOffset']
  return np.frombuffer(b,'f',a['count']*3,st).reshape(-1,3)
 mats=g['materials']
 def paint(k,c,label):
  m=mats[k];m['name']=label;m['pbrMetallicRoughness']['baseColorFactor']=[(x/255)**2.2 for x in bytes.fromhex(c)]+[1]
 paint(0,horse,'战马 · 毛色');paint(12,col,'鞍毯与披风');paint(8,steel,'甲胄 · 锻铁');paint(13,steel,'内衬');paint(14,col,'绒里')
 if civil:
  paint(21,col,'外袍');paint(23,steel,'云边');paint(24,steel,'腰封');paint(25,steel,'巾冠')
 else:
  paint(9,steel if i not in [4,14,34,38,43,53] else 'bdc8d4','精钢 · 明甲')
  paint(21,col,'盔缨');paint(22,steel,'盔缨 · 暗部')
 mats[17]['name']='面部 · '+name
 mats.extend([dict(name='须发 · '+name,pbrMetallicRoughness=dict(roughnessFactor=.82,metallicFactor=0),doubleSided=True),dict(name='须发 · 亮丝',pbrMetallicRoughness=dict(roughnessFactor=.8,metallicFactor=0),doubleSided=True)])
 hair=len(mats)-2
 white=i in [5,37,63];grey=i in [19,21,23,44,50,59]
 paint(hair,'c3bdaf' if white else '58504a' if grey else '71361e' if i==28 else '271e1c','须发')
 paint(hair+1,'f1ede3' if white else '918579' if grey else '50372a','须发 · 束光')
 head=9 if civil else 23;arm=8 if civil else 19
 hm=g['meshes'][head];wm=g['meshes'][arm]
 wm['name']=wep;wm['primitives']=[p for p in wm['primitives'] if civil and p['material']==16]
 for node in g['nodes']:
  if node.get('mesh')==arm:node['name']=wep
 def hide(j):
  for node in g['nodes']:
   if node.get('mesh')==j:node.pop('mesh');node.pop('skin',None)
 if civil:
  hide(10);hm['primitives']=[p for p in hm['primitives'] if p['material'] in (16,17,18)]
 else:
  if hat.endswith(('巾','钗','冠','雉翎')):hide(24)
  if hat.endswith(('巾','钗','冠','角','耳','雉翎','盔')):hide(25)
 g['animations'][3 if civil else 4]['name']=('展令' if civil else '举弓' if wep.endswith('弓') else '进击')
 F=unit(V(1,-.04,-.019) if civil else V(1,.21,-.085));R=unit(np.cross(Z,F));H=np.cross(F,R)
 O=V(.066,0,2.597) if civil else V(.529,.012,2.61)
 def P(x,y,z):return O+x*F+y*R+z*H
 for p in hm['primitives']:
  a=p['attributes'];xyz=arr(a['POSITION'])[:,[2,0,1]]
  u,v,z=((xyz-O)@np.stack((F,R,H),1)).T
  jaw=np.exp(-((z+.116)/.071)**2)
  profile=.006*np.sin(i*2.17)*np.exp(-((z+.061)/.036)**2-(v/.025)**2)*(u>0)
  profile+=.007*np.cos(i*1.9)*jaw*(u>.091)*np.clip((u-.09)/.03,0,1)
  width=1+(size-1)*(.24+.95*jaw)+.024*np.sin(i*1.3)*np.exp(-((z+.024)/.04)**2)
  new=xyz+np.outer(profile,F)+np.outer(v*(width-1),R)
  a['POSITION']=acc((np.round(new[:,[1,2,0]]*65536)/65536).astype('f'))
 parts.clear();part(head)
 gold=11;silver=10;silk=21 if civil else 12;dark=25 if civil else 8
 def ring(k,h,rx,ry,r):tube(k,[P(-.015+rx*cos(t),ry*sin(t),h-.007*cos(t*2)) for t in np.linspace(0,tau,41)],r,7,ref=H)
 if civil or hat.endswith(('巾','钗','冠','雉翎')):
  oval(hair,P(-.046,0,.019),(.141,.139,.178),30,17,H,F)
  for s in [-1,1]:
   for q in range(5):
    t=q*.012;tube(hair+(q==2),[P(.1-t,s*.078,.095),P(.05-t,s*.121,.054),P(.008-t,s*.128,-.039),P(-.04-t,s*.115,-.145)],[.009,.016,.012,.001],7,10)
  wrap=hat.endswith('巾')
  h=.211+(.016*(i%5)) if wrap else .197+.023*(i%6)
  if hat in ('峨冠','楼冠','帝冠','魏冠'):h=.342
  def row(x,z,w,d):return [*P(x,0,z),w,d]
  rad=.098 if wrap else .051+.011*(i%4)
  loft(silk if wrap else dark,[row(-.018,.051,.155,.145),row(-.02,.085,.163,.153),row(-.023,.149,.137,.131),row(-.045,.186,rad*1.18,rad),row(-.068,h,rad,.82*rad)],32,0,F,R)
  ring(gold,.057,.159,.15,.006);ring(silk,.083,.165,.154,.01);ring(gold,.104,.161,.147,.004)
  for s in [-1,1]:
   tube(gold,[P(.145,0,.061),P(.135,s*.063,.11),P(.061,s*.123,.12),P(-.129,s*.106,.09)],.0045,6,17)
  if wrap:
   for s in [-1,1]:tube(silk,[P(-.162,0,.1),P(-.251,s*.062,.096),P(-.362,s*.108,.037),P(-.491,s*.081,.082)],[.031,.037,.032,.003],10,14,ref=H,squash=.34)
  else:
   for q in [-1,0,1]:
    tube(gold,[P(.113,.039*q,.115),P(.085,.037*q,.154),P(-.063+rad,.037*q,h+.003),P(-.142,.036*q,h-.012)],.005,7)
   disk(gold,P(-.067,0,h),H,rad*1.02,.016,16)
   tube(gold,[P(-.04,-.177,.168),P(-.04,.177,.168)],.009,10)
   for s in [-1,1]:oval(15,P(-.04,s*.175,.168),(.015,.016,.024))
  disk(gold,P(.153,0,.083),F,.029,.013,8);oval(15,P(.162,0,.082),(.013,.02,.026),12,7,H,F)
 if hat.endswith(('翎','羽','翼','钗')) or hat in ('雉冠','牙冠','虎耳','牛角','麟角','赤角','白角','独角','狮鬃','兽冠','胡冠'):
  for s in [-1,1]:
   if hat=='独角' and s==1:continue
   if hat in ['双雉翎','雉冠','凤钗','蝶翎','凤翎'] or hat.endswith(('翼','羽')):
    long=hat=='双雉翎'
    for j in range(1 if long else 3):
     def stem(t):
      return P(-.018-(1.03 if long else .25+.059*j)*t*t,s*(.073+.213*t if long else .138+.045*t+j*.016),(.155+.94*t-.986*t**3) if long else .035+.083*j+.144*t+.063*sin(t*pi))
     ts=np.linspace(0,1,32)
     tube(silk if j%2==0 else gold,[stem(t) for t in ts],[.004+(.041 if long else .037)*sin(pi*t)**.62 for t in ts],10,ref=F,squash=.28)
     tube(gold,[stem(t)+s*.011*R for t in ts],.003,5)
     if long:
      for t in np.linspace(.18,.91,14):disk(gold,stem(t),stem(t+.01)-stem(t),.028,.009)
   else:
    horn=hat.endswith('角') or hat in ['牙冠','兽冠']
    tube(gold if not horn else silver,[P(.009,s*.128,.057),P(.038,s*.18,.126),P(.069,s*.195,.201),P(.123 if horn else -.02,s*.18,.319 if horn else .231)],[.046,.044,.028,.001],14,16)
 if i in [1,8,28,41,42,49]:
  z=h-.023
  for j in range(-3,4):
   for s in [-1,1]:
    x=-.061+.105*s
    tube(gold,[P(x,j*.023,z),P(x,j*.023,z-.072)],.0018,5)
    for t in range(4):oval(15 if t==3 else gold,P(x,j*.023,z-.019*(t+1)),(.005,.005,.007),7,5)
  loft(dark,[[*P(-.061,0,z+.01),.165,.116],[*P(-.061,0,z+.022),.166,.119]],8,0,F,R)
  loft(gold,[[*P(-.061,0,z+.022),.166,.12],[*P(-.061,0,z+.028),.165,.119]],8,0,F,R)
 if i in (38,48):
  for s in [-1,1]:
   tor(gold,P(-.009,.143*s,-.085),R,.026,.004);oval(15,P(-.003,.143*s,-.126),(.01,.01,.021))
   for j in range(5):
    tube(hair+(j==1),[P(-.037,.116*s,.038),P(-.09,.12*s,-.101),P(-.185,.129*s,-.192),P(-.29-j*.025,.15*s,-.28+j*.012)],[.021,.022,.015,.001],7,12)
 if L:
  # A rounded tapered base below the lower lip, with overlapping curls.
  f=L/.38
  for j in range(-10,11):
   t=j/10; y=t*.067*size;l=L*(1-.59*t*t+.068*sin(j*2.41))
   tube(hair,[P(.101-.031*t*t,y,-.139+.024*t*t),P(.126-.036*t*t,.96*y,-.169+.028*t*t),P(.132-.027*t*t,.74*y,-.182-.37*l),P(.124-.035*f,.4*y,-.174-.9*l)],[.015,.021,.019,.002],8,10)
  for j in range(-10,11):
   t=j/10;y=t*.069*size;l=L*(1-.63*t*t+.102*sin(j*2.41));e=.006*sin(j*3.8)
   tube(hair,[P(.114-.034*t*t,y,-.139+.033*t*t),P(.14-.031*t*t,.99*y,-.164+.03*t*t),P(.148-.028*t*t+e,.83*y,-.173-.46*l),P(.128-.11*l+.013*cos(j),.52*y+e,-.173-l)],[.002,.015,.012,.0003],8,12)
   tube(hair+1,[P(.117-.033*t*t,y,-.139+.033*t*t),P(.154-.031*t*t,.99*y,-.164+.03*t*t),P(.16-.028*t*t+e,.83*y,-.173-.46*l),P(.127-.11*l+.013*cos(j),.52*y+e,-.171-l)],[.0004,.0016,.001,.0001],5,12)
  if L>=.12:
   for s in [-1,1]:
    for q in range(3):
     tube(hair,[P(.128,.005*s,-.092-q*.003),P(.128,.033*s,-.096-q*.003),P(.116,.054*s,-.115-q*.005),P(.115,.061*s,-.174-q*.009)],[.002,.005,.006,.0002],6,10)
 part(arm)
 c=V(.488,-.411,2.053) if civil else V(1.049,-.722,2.385)
 d=unit(V(.67,-.54,1) if civil else V(1,-.178,-.393));v,w=frame(d,unit(V(1.26,1,0)) if civil else Z)
 if wep.endswith('弓'):
  d=unit(V(.77,-.177,.697));v,w=frame(d,V(-.1,.9,.3))
 def Q(x,y=0,z=0):return c+x*d+y*v+z*w
 def blade(rows,k=9):
  patch(k,[[Q(x,y+a*r,z*b) for a,b in [(1,0),(0,1),(-1,0),(0,-1)]] for x,y,r,z in rows],True,True)
  for s in [-1,1]:tube(silver,[Q(x,y+s*r) for x,y,r,z in rows],.0035,5)
 short=civil or wep[-1] in '弓剑鞭' or wep in ['铃刀','古锭刀','火焰刀','弯刀']
 end=.128 if short else 1.167+.036*(i%6);tail=-.171 if short else -1.14
 tube(19,[Q(tail),Q(end+.053)],.022,14)
 for x in [tail,tail+.055,-.095,.094,end-.048,end]:
  disk(gold,Q(x),d,.03,.025,12)
 for x in np.arange(-.08,.084,.014):disk(6,Q(x),d,.024,.011,12)
 k=wep[-1]
 if k in '刀剑枪戟':
  sword=k=='剑';length=.687 if civil else .91 if short else .54 if k=='刀' else .416
  scale=1.37 if i in (0,39,27) else 1
  if k=='刀':
   rows=[(0,0,.031),(.13,0,.082),(.42,.011,.098),(.75,.051,.089),(.91,.115,.05),(1,.19,.001)]
  else:rows=[(0,0,.032),(.15,0,.058),(.62,0,.036),(1,0,.001)]
  blade([(end+x*length,y*scale,r*scale,.018*(1-x)+.002) for x,y,r in rows],10 if i in (4,43) else 9)
  if k=='戟' or wep=='钩镰刀':
   for s in ([-1,1] if i in (39,11) else [1]):
    blade([(end+x,s*y,z,.012) for x,y,z in [(-.141,.036,.002),(-.059,.103,.035),(.071,.141,.039),(.154,.135,.027),(.271,.085,.001)]])
    for x in [-.034,.072]:tube(gold,[Q(end+x),Q(end+x,s*.135)],.016)
  if sword or short:
   tube(gold,[Q(end+.051,-.134),Q(end,-.032),Q(end,.032),Q(end+.051,.134)],[.005,.023,.023,.005],10,10)
  if i==0 or k=='枪':
   for j in range(12):
    t=j*pi/6;tube(12,[Q(end,.024*cos(t),.024*sin(t)),Q(end-.126,.073*cos(t),.072*sin(t)),Q(end-.294,.085*cos(t)+.045,.065*sin(t))],[.013,.017,.001],7,9)
  if i==1:
   for z1 in [-.025,.025]:
    tube(11,[Q(end,-.02,z1),Q(end+.102,-.039,z1),Q(end+.166,0,z1)],.006)
   # Companion blade kept in its lacquered scabbard.
   part(2)
   a=V(.105,.247,1.946);axis=unit(V(1,.04,.29))
   tube(6,[a-.747*axis,a],[.029,.041],12,ref=Z,squash=.56)
   tube(19,[a,a+.236*axis],.02,10)
   for x in [-.728,-.635,-.12,0,.221]:disk(gold,a+x*axis,axis,.045 if x else .08,.024)
   part(arm)
  if i==31:
   for y in [-.074,0,.074]:oval(gold,Q(tail,y,-.047),(.036,.033,.034))
 elif k=='弓':
  for s in [-1,1]:
   ps=[Q(s*x,y) for x,y in [(0,0),(.22,-.063),(.48,-.193),(.66,-.328),(.764,-.302)]]
   tube(6,ps,[.024,.033,.028,.012,.006],12,19);tube(gold,[p+w*.023 for p in ps],.004,6,19)
   for p in ps[1:]:oval(gold,p,(.021,.029,.026))
  tube(7,[Q(-.764,-.302),Q(.764,-.302)],.0026,6)
 elif k=='斧':
  for s in ([-1,1] if i==13 else [1]):
   blade([(end+x,y*s,z,.027) for x,y,z in [(-.19,.24,.001),(-.12,.17,.106),(-.046,.15,.143),(.076,.143,.144),(.192,.181,.09),(.23,.22,.001)]])
  disk(gold,Q(end),d,.067,.239)
 elif k=='锤':
  oval(9,Q(end),(.163,.163,.221),12,9,d,v)
  for j in range(12):
   u=v*cos(j*pi/6)+w*sin(j*pi/6)
   tube(gold,[Q(end+x)+u*y for x,y in [(-.198,.061),(-.098,.159),(.097,.159),(.198,.061)]],.018,6)
   if i==40:tube(10,[Q(end)+u*.154,Q(end)+u*.244],[.032,.001])
 elif k in '简书鞭':
  tube(7 if civil else 9,[Q(-.16),Q(.275 if civil else .85)],.043,18)
  for j in range(12):
   t=j*pi/6;u=v*cos(t)+w*sin(t)
   if civil:tube(19,[Q(-.15)+u*.043,Q(.256)+u*.043],.01)
   else:disk(11,Q(.15+j*.06),d,.054,.021,10)
  for x in [-.135,.125,.225]:disk(gold,Q(x),d,.056,.022,16)
 elif k=='笏':
  tube(10,[Q(-.154),Q(.2),Q(.36,-.009),Q(.389,-.013)],[.035,.049,.053,.046],10,ref=v,squash=.29)
 elif k=='意':
  tube(15,[Q(.101),Q(.214,.03),Q(.32,-.04),Q(.389,.028)],.024,12,16)
  for j in [-1,0,1]:oval(15,Q(.388+.032*(j==0),.03+.051*j),(.038,.019,.048),14,9,d,v)
 else:
  for j in range(-6,7):
   t=j*.104;pts=[Q(.116+x*cos(t),x*sin(t),j*.005+.09*x*x) for x in np.linspace(0,.375-.003*j*j,12)]
   tube(30 if i==21 else 29,pts,[.013+.022*sin(pi*t/11) for t in range(12)],10,ref=v,squash=.21)
   tube(gold if j%3==0 else 31,[p+w*.006 for p in pts],.0028,5)
 for (m,mat),pairs in parts.items():
  vs=[];fs=[];total=0
  for vert,tri in pairs:vs.append(vert);fs.append(tri+total);total+=len(vert)
  vert=np.concatenate(vs)[:,[1,2,0]];tri=np.concatenate(fs);a1,b1,c1=vert[tri].transpose(1,0,2)
  norm=np.zeros_like(vert);np.add.at(norm,tri.ravel(),np.repeat(np.cross(b1-a1,c1-a1),3,axis=0));norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-13)
  joint=[g['nodes'][j]['name'] for j in g['skins'][0]['joints']].index('J_body' if m==2 else 'J_gaze' if m==head else 'J_fan' if civil else 'J_weapon')
  def tile(row,dt='B',nm=False):return acc(np.tile(np.array(row,dt),(total,1)),nm)
  attr=dict(POSITION=acc((np.round(vert*32768)/32768).astype('f')),NORMAL=acc((np.round(norm*1024)/1024).astype('f')),COLOR_0=tile([237,237,237,255],'B',True),_DYE=tile([-1,-1,-1],'f'),JOINTS_0=tile([joint,0,0,0],'H'),WEIGHTS_0=tile([255,0,0,0],'B',True))
  g['meshes'][m]['primitives'].append(dict(attributes=attr,indices=acc(tri.ravel().astype('H')),material=mat))
 buf.extend(b'\0'*(-len(buf)%4));g['buffers'][0]['byteLength']=len(buf)
 js=json.dumps(g,ensure_ascii=False,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
 out=struct.pack('<4sIII4s',b'glTF',2,len(js)+len(buf)+28,len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf
 (assets/(key+'.glb')).write_bytes(out)

if __name__=='__main__':
 for i,row in enumerate(spec):
  if len(sys.argv)==1 or row[0] in sys.argv[1:]: make(i)
