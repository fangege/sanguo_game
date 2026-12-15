"""Procedural ink relief. All paths are authored in logical atlas pixels."""
import json,random,math
from PIL import Image,ImageDraw,ImageFilter
import numpy as np

from scipy.ndimage import gaussian_filter
meta=json.load(open('data/atlas.json'))
world=json.load(open('data/world.json'))
S=2
W,H=1440*S,740*S
def line(draw,path,c,w=1):
 draw.line([(round(x*S),round(y*S)) for x,y in path],c,max(1,round(w*S)),joint='curve')
def poly(draw,path,c):
 draw.polygon([(round(x*S),round(y*S)) for x,y in path],c)
def jitter(path,rate=.11):
 out=[]
 for (x,y),(u,v) in zip(path,path[1:]):
  def seg(x,y,u,v):
   d=math.hypot(x-u,y-v)
   if d<4:out.append((x,y));return
   a=(u+x)/2+random.uniform(-rate,rate)*d;b=(v+y)/2+random.uniform(-rate,rate)*d
   seg(x,y,a,b);seg(a,b,u,v)
  seg(x,y,u,v)
 return out+[path[-1]]
def noise(n):
 return np.array(Image.fromarray(np.random.normal(size=(max(2,H//n),max(2,W//n))).astype('f')).resize((W,H),Image.Resampling.BICUBIC))
def map_y(x,y):
 r=np.interp(x,*zip(*meta['river']))
 b=np.interp(x,*zip(*meta['bottom']))
 return 42+(r-42)*y/8 if y<8 else r+(b-r)*(y-8)/12
def grid(q):
 x=40+29.6*(q[0]+.5*(q[1]%2))
 return x,map_y(x,q[1])
def peak(d,x,y,w,h):
 # Broken silhouettes, shadow washes and dry-brush ridge strokes.
 a=random.uniform(-.23,.23)
 path=jitter([(x-w,y),(x-.54*w,y-.45*h),(x+a*w,y-h),(x+.32*w,y-.69*h),(x+w,y)],.14)
 tone=random.choice([(108,119,98),(124,127,98),(100,122,114),(155,135,101)])
 poly(d,path,(*tone,38))
 line(d,path,(*tone,130),.8)
 for i,(u,v) in enumerate(path[1:-1]):
  if random.random()>.65:continue
  start=(u,v)
  f=random.uniform(.3,1)
  end=(u+(.4 if u>x+a*w else -.55)*w*f,v+(y-v)*f)
  line(d,jitter([start,end],.12),(*tone,random.randint(45,112)),random.uniform(.45,1.3))
  if random.random()<.25:
   d.ellipse((u*S-2,v*S-2,u*S+2,v*S+1),fill=(55,79,63,145))
def render(nation):
 random.seed(351+nation);np.random.seed(542+nation)
 mask=Image.new('L',(W,H));m=ImageDraw.Draw(mask)
 ridges=([[(80,300),(250,302),(410,308),(565,252),(548,142)],[(84,428),(299,510),(375,395),(451,326)],[(290,163),(143,90)],[(460,80),(648,63),(756,43),(962,25)],[(691,122),(677,216),(613,262)],[(341,579),(385,433),(465,451),(524,407),(565,357)],[(442,531),(556,462),(693,514),(791,480),(872,425)],[(425,303),(537,288),(572,310)],[(368,625),(511,651)],[(978,125),(1159,36)]] if nation else [[(0,132),(100,215),(229,147),(313,167),(407,113),(536,169),(640,99)],[(0,306),(162,394),(201,484),(361,510),(411,406),(400,283),(326,192)],[(0,670),(179,616),(326,547),(497,563),(598,639),(755,698)],[(489,386),(503,454),(668,416)],[(711,43),(812,117),(885,207),(918,263)],[(771,644),(901,540),(1005,594),(1068,454),(1146,480),(1249,589),(1313,483)],[(1151,712),(1260,678),(1439,628)],[(1140,52),(1289,103),(1400,57)]])
 peaks=[]
 for path in ridges:
  for x,y in jitter(path,.15):
   if random.random()>.35:continue
   x+=random.gauss(0,16);y+=random.gauss(0,17)
   w=random.uniform(12,49)
   peaks.append((x,y,w,w*random.uniform(.5,1.03)))
   m.ellipse(((x-w)*S,(y-w)*S,(x+w)*S,(y+w)*S),fill=220)
 rough=np.array(mask.filter(ImageFilter.GaussianBlur(40)),dtype='f')/255
 a=noise(220)*.46+noise(93)*.27+noise(41)*.19+noise(19)*.14+noise(8)*.075+noise(3)*.05
 f=rough*(1+a*.56)
 dy,dx=np.gradient(gaussian_filter(f,2))
 wash=np.clip((noise(95)+a)*.24+.16,0,1)
 grain=noise(1)*3.9+noise(5)*2+noise(33)*2
 shade=grain+np.clip((dx+dy)*670,-30,24)
 rgb=np.stack([v+shade+a*9-f*b-wash*c for v,b,c in [(245,39,40),(233,35,19),(201,29,10)]],2)
 im=Image.fromarray(np.clip(rgb,0,255).astype('uint8'))
 d=ImageDraw.Draw(im,'RGBA')
 for x,y,w,h in sorted(peaks,key=lambda p:p[1]):peak(d,x,y,w,h)
 def water(path,width):
  p=jitter(path,.09)
  line(d,p,(62,96,97,188),width+1.5)
  line(d,p,(146,181,177,255),width)
  if width>=4:line(d,p,(215,231,215,172),width*.29)
 if nation:
  for k,path in enumerate(world['rivers']):
   water([((9+18*i+9*(j%2))/1.22,7+14.8*j) for i,j in path],[6,5,3,3][k])
  water([(674,470),(663,413),(650,395)],2)
  water([(728,290),(800,301),(921,281)],2)
  coast=jitter(meta['coast'],.13)
 sea=Image.new('L',(W,H));ms=ImageDraw.Draw(sea)
 poly(ms,coast+[(1450,760),(1450,-20)],255)
 islands=[]
 if nation:
  for ring in [[(967,475),(985,458),(980,496),(961,532),(953,503)],[(649,643),(682,633),(694,661),(666,680),(641,668)]]:
   islands.append(jitter(ring));poly(ms,islands[-1],0)
 ocean=Image.fromarray(np.clip(np.stack([k+grain+a*6 for k in (181,207,203)],2),0,255).astype('uint8'))
 waves=ImageDraw.Draw(ocean,'RGBA')
 for j in range(460):
  x=random.randrange(W);y=random.randrange(H)
  for i in range(3):
   waves.arc((x,y+5*i,x+47,y+15+5*i),0,170,(246,244,218,110),2)
 im.paste(ocean,mask=sea)
 d=ImageDraw.Draw(im,'RGBA');line(d,coast,(64,95,89,210),1.3)
 for island in islands:line(d,island+[island[0]],(64,95,89,210),1.3)
 if nation:im=im.resize((round(W*1.22),H),Image.Resampling.LANCZOS).crop((0,0,W,H))
 im.save('art/'+('realm' if nation else 'scroll')+'.jpg',quality=91)

render(True)
