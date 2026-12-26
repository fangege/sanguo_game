"""Original timber street set. Right-handed, Y up, storefront faces +Z.
Run in tools/art-gallery. The common glTF writer also exports the terrain."""
import sys,json,random
from pathlib import Path
from math import sin,cos,pi
from functools import lru_cache
import numpy as np
from PIL import Image,ImageFont,ImageDraw
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'valley'))
import land as L

rnd=random.Random(2312)
pick=rnd.choice
A=np.array
L.dye.update(Wood='80482c',Roof='605d59',Plaster='ded1b5',Stone='938977',Cloth='b34228',Gold='e1b45f')
wood='794129';dark='46291f';post='663321';terra='a05a36';paper='e9d8b8';tile='59585a';coal='373334'
gray='948878';ochre='c59a62';red='c53e20';gold='f9cd72';ivory='f6e5bb'

def color(c):return L.c(c) if isinstance(c,str) else c
def tint(c,m):return color(c)*m
def face(p,c,k='Wood'):
    f=[[0,j,j+1] for j in range(1,len(p)-1)]
    L.add(k,p,f,color(c))

unit=A([[-1,-1,-1],[1,-1,-1],[1,1,-1],[-1,1,-1],[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]])*.5
inds=A([[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]])
bf=A([[0,1,2],[0,2,3]])[None,:,:]+np.arange(6)[:,None,None]*4
shade=np.repeat([.9,1,.92,.92,1.08,.61],4)[:,None]
def box(x,y,z,w,h,d,c,k='Wood',rot=0):
    p=unit*[w,h,d]
    if rot:p=p@A([[cos(rot),sin(rot),0],[-sin(rot),cos(rot),0],[0,0,1]])
    L.add(k,(p+[x,y,z])[inds],bf,shade*color(c))
def pole(a,b,r,c=wood,k='Wood',s=None,n=7):
    L.stick(A(a,float),A(b,float),r,s if s else r,color(c),k,n)
def turn(x,z,levels,c,k='Wood',n=10):
    ang=np.arange(n)*2*pi/n
    disk=A([np.cos(ang),0*ang,np.sin(ang)]).T
    t=[disk*r+[x,y,z] for y,r in levels]
    L.add(k,t,L.faces(len(t),n),color(c))
def urn(x,y,z,r,c='876247',grain=False):
    turn(x,z,[(y,.64*r),(y+.76*r,r),(y+1.4*r,.89*r),(y+1.6*r,.67*r),(y+1.7*r,.76*r),(y+1.76*r,.56*r),(y+1.4*r,.02*r)],c,'Painted')
    if grain:turn(x,z,[(y+r*1.72,.59*r),(y+1.97*r,.005)],'f9d59b','Painted')
def crate(x,y,z,s=.75):
    box(x,y+s*.42,z,s,s*.84,s*.8,ochre)
    for u in (-1,1):
        for v in (-1,1):box(x+u*s*.37,y+s*.42,z+v*s*.4,s*.066,s*.86,.036,wood)
        box(x,y+s*(.42+.32*u),z,s*1.02,s*.067,s*.83,terra)
def lamp(x,y,z,s=1):
    pole((x,y+.01,z),(x,y-.85*s,z),.023,gold)
    turn(x,z,[(y+s*a,s*b) for a,b in [(-.72,.115),(-.58,.22),(-.32,.22),(-.2,.117)]],red,'Cloth',12)
    for a in [-.7,-.23,-.52,-.4]:box(x,y+s*a,z,s*(.42 if a in [-.52,-.4] else .26),.035,s*.21,gold,'Gold')
    pole((x,y-.76*s,z),(x,y-1.03*s,z),.024,red,'Cloth',.045)
def steps(x,z,y,w,n=3):
    for i in range(n):
        h=y*(n-i)/n
        box(x,h*.5,z+.13+.25*i,w,h,.28,tint('baaa96',1-i*.045),'Stone')
def slab(x,z,w,d,h=.38):
    box(x,h*.5,z,w,h,d,'83786c','Stone')
    box(x,h-.04,z,w+.095,.085,d+.08,'baaa93','Stone')
    for j in range(round(w)):
        box(x-w/2+(j+.5)*w/round(w),h*.46,z+d/2,w/round(w)-.015,h*.71,.04,pick(['9c917f','aea392','a19784']),'Stone')

# Recessed gold on timber. Run-length meshing of ink, no external textures.
@lru_cache(None)
def ink(ch):
    font=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc',42,index=2)
    im=Image.new('L',(48,48));d=ImageDraw.Draw(im);b=d.textbbox((0,0),ch,font=font)
    d.text((24-(b[2]+b[0])/2,24-(b[3]+b[1])/2),ch,font=font,fill=255)
    return [np.where(np.diff(np.r_[0,row>96,0]))[0].reshape(-1,2) for row in A(im)]
def sign(text,x,y,z,size=.49,vertical=False):
    w,h=(size*1.32,size*(len(text)+.26)) if vertical else (size*(len(text)+.72),size*1.33)
    box(x,y,z,w+.08,h+.08,.105,'ba823f','Gold')
    box(x,y,z+.03,w,h,.106,'84291a' if vertical else '292421')
    for i,ch in enumerate(text if vertical else text[::-1]):
        t=(i-(len(text)-1)/2)*size
        dx=x+(0 if vertical else t);dy=y-(t if vertical else 0)
        for j,runs in enumerate(ink(ch)):
            for a,b in runs:
                l=dx+(a-24)*size/48;r=dx+(b-24)*size/48
                u=dy+(24-j)*size/48;v=u-size/48-.0005
                face([(l,v,z+.086),(r,v,z+.086),(r,u,z+.086),(l,u,z+.086)],gold,'Gold')

def roof(x,y,z,w,d,rise,rich=False,straw=False):
    # Concave roof pitch, lifted verge, individual rows, piped battens and ridge.
    n=round(w/(.21 if rich else .275));rows=7 if rich else 4
    def pitch(t,u):return y+rise*(.63*t+.37*t*t)+(.19 if rich else .085)*abs(2*u-1)**7
    base=pick(['686565','666568','716964','5e6060']) if not straw else 'b28b54'
    for s in (-1,1):
        def at(t,u,h=0):return (x+w*(u-.5),pitch(t,u)+h,z+s*d/2*(1-t))
        for i in range(n):
            col=tint(base,rnd.uniform(.88,1.08))
            for j in range(rows):
                a=j/rows;b=(j+1)/rows
                pts=[at(a,i/n,.022),at(a,(i+1)/n,.022),at(b,(i+1)/n),at(b,i/n)]
                face(pts[::s],tint(col,rnd.uniform(.92,1.05)*(.88+.13*a)),'Roof')
                if j:face([pts[0],pts[1],at(a,(i+1)/n,-.005),at(a,i/n,-.005)],tint(col,.65),'Roof')
            u=i/n
            if rich or i%2==0:
                for j in range(3):pole(at(j/3,u,.02),at((j+1)/3,u,.02),.043 if rich else .037,tint(col,1.23),'Roof',n=5)
            if rich:pole(at(0,u,-.065),at(.16,u,-.065),.049,terra,n=5)
        for u in [0,1]:
            for j in range(4):pole(at(j/4,u),at((j+1)/4,u),.086,'87817a','Roof')
        for i in range(8):
            a=i/8;b=(i+1)/8
            face([at(0,a),at(0,b),at(0,b,-.145),at(0,a,-.145)],coal,'Roof')
            # Match the inner sheathing to the curved outer pitch.
            for j in range(4):
                t=j*.25
                face([at(t,a,-.125),at(t,b,-.125),at(t+.25,b,-.125),at(t+.25,a,-.125)],dark)
        box(x,y-.15,z+s*d*.46,w-.16,.106,.12,wood)
    for i in range(8):
        a=i/8;b=(i+1)/8
        pole(at(1,a,.105),at(1,b,.105),.139 if rich else .10,'989288','Roof',n=8)
    if rich:
        for s in [-1,1]:
            pole((x+s*(w*.5-.4),y+rise+.24,z),(x+s*(w*.5+.09),y+rise+.5,z),.13,'837f77','Roof',.054)
def window(x,y,z,w,h,panes=6):
    box(x,y,z,w,h,.052,'382920')
    box(x,y+.08*h,z+.03,w-.15,h*.62,.04,'ad8861')
    for j in range(panes+1):box(x+w*(j/panes-.5),y,z+.065,.054,h,.081,wood)
    for j in [-.49,-.26,.135,.36,.48]:box(x,y+h*j,z+.076,w+.04,.05,.083,post)
def gallery(x,y,z,w):
    for j in range(21):
        u=x+(j/20-.5)*w
        box(u,y+.39,z,.096 if j%5==0 else .043,.79,.07,terra)
    for a in [.1,.56,.78]:box(x,y+a,z,w+.09,.07,.111,'884328')
def firewall(x,z,d,level,rise):
    # Stepped Hunan fire gable with pale coping and dark tile cap.
    for i in range(-2,3):
        h=level+.24+rise*(1.17-.38*abs(i))
        a=z+i*d/5
        box(x,h/2,a,.235,h,d/5+.006,'d7c6a9','Plaster')
        box(x,h-.085,a,.33,.15,d/5+.057,'afa492','Stone')
        box(x,h+.045,a,.45,.115,d/5+.11,'4d4e4e','Roof')
        box(x,h+.128,a,.14,.08,d/5+.115,'777671','Roof')
    box(x,.34,z,.26,.68,d,'8a8275','Stone')

def shop(i):
    upper=i in [5,6];rich=i not in [1,2]
    official=i==12
    w={1:7,2:7.7,3:7,4:7.6,5:8.6,6:10,9:10.4,12:11}[i]
    d=5 if i!=2 else 4
    h=4.5 if official else 3.4
    z=-1.85 if i==2 else -.55
    front=z+d/2
    base=.64 if official else .34
    roofY=h+(2.87 if upper else 0)
    rise=1.94 if official else 1.5
    frame='8f3526' if official else pick([wood,post,'74402a'])
    slab(0,z,w+.4,d+.45,base)
    steps(0,front+.23,base,3.8 if official else 2.45,5 if official else 2)
    box(0,(roofY+base)/2,z-.38,w,roofY-base,d-.76,paper if i!=9 else 'ae875d','Plaster')
    for s in [-1,1]:
        a=w*s/2
        if i in (2,4,6):firewall(a,z,d+1,roofY,rise)
        else:
            face([(a,z0,z1) for z0,z1 in [(roofY-.07,z-d*.5),(roofY+rise,z),(roofY-.07,z+d*.5)]],paper,'Plaster')
            for j in [-1,0,1]:box(a,(roofY+base)/2,z+j*(d/2-.16),.15,roofY-base,.143,frame)
            for py in [base+.24,h-.21,roofY-.1]:box(a,py,z,.13,.19,d,frame)
            for j in (-1,1):
                box(a,1.93,z+j*d*.21,.184,1.24,1.18,dark)
                for k in range(-2,3):box(a,1.93,z+j*d*.21+k*.21,.21,1.3,.065,terra)
    roof(0,roofY,z,w+(.08 if i in [2,4,6] else 1.16),d+1.6,rise,rich)
    for j in range(4):
        x=w*(j/3-.5)*.945
        for f in [front-.041,z-d/2]:
            box(x,base+.105,f,.34,.25,.34,'8e8576','Stone')
            pole((x,base+.12,f),(x,roofY-.095,f),.142,frame,n=9)
            if rich:
                for a in range(3):box(x,roofY-.58+a*.152,f,.41+a*.21,.14,.42+a*.27,frame if a%2 else terra)
    for y in [base+.12,h-.31,h-.09,roofY-.23]:
        box(0,y,front,w-.02,.16,.23,frame)
        box(0,y,z-d/2,w,.15,.13,frame)
    # Shops have a shadowed open front with a low wood counter and stocked recess.
    for j in [-1,0,1]:
        x=w*j*.313
        if i in (1,2,12) and j:
            window(x,base+1.4,front-.65,w*.29,1.84,8)
        else:
            box(x,base+1.23,front-.735,w*.304,2.52,.092,'2e231e')
            if not j:
                for a in range(-4,5):box(a*w*.031,base+1.2,front-.62,w*.029,2.38,.06,frame if a%2 else post)
                for a in [-1,1]:box(a*.118,base+1.22,front-.56,.098,.128,.05,gold,'Gold')
            elif i==9:
                for a in range(3):crate(x-.75+.81*a,base,front-.29,.76)
                crate(x+.19,base+.64,front-.29,.71)
            else:
                box(x,base+.4,front-.1,w*.282,.82,.59,wood)
                box(x,base+.86,front-.1,w*.298,.11,.73,ochre)
                for level in range(2):
                    box(x,base+1.43+.42*level,front-.584,w*.276,.06,.24,terra)
                    for a in range(6):
                        box(x+(a-2.5)*.28,base+1.6+.42*level,front-.59,.2,.26,.18,pick([ochre,paper,'846f59','925334']))
                if i==4:
                    for a in range(6):
                        pole((x+(a-2.5)*.29,base+.97,front-.33),(x+(a-2.5)*.29,base+1.76,front+.048),.132,pick(['c88263','dba761','699599','879393','d7c6a9']),'Cloth')
                else:
                    for a in range(4):urn(x+(a-1.5)*.44,base+.935,front,.168,pick(['b58862','744a36','abac9c']),i==3)
    if upper:
        for j in [-1,0,1]:
            window(j*w*.313,h+1.16,front-.65,w*.288,2.06,9)
            window(j*w*.313,h+1.16,z-d/2-.1,w*.277,1.39)
        box(0,h-.1,front,w-.03,.16,1.92,frame)
        gallery(0,h,front+.84,w)
        for a in [-1,1]:
            box(a*w/2,h+.39,front,.087,.76,1.64,frame)
            box(a*w/2,h+.78,front,.137,.07,1.64,terra)
        roof(0,h-.39,front+.44,w+.44,1.6,.38,True)
        for a in [-1,1]:
            for j in range(2):lamp(a*(w*.43-j*.65),roofY-.35,front+.1,.9)
    if rich:
        label={3:'米行',4:'布莊',5:'茶樓',6:'酒樓',9:'貨棧',12:'公堂'}[i]
        sign(label,0,h-(.68 if upper else .52),front+(1.33 if upper else .25),.57 if official else .49)
        for s in [-1,1]:lamp(w*.408*s,h-.42,front+.28,1.08)
        if i in (3,4,5,6):
            box(-w*.423,h-.48,front+.74,.092,.09,1.8,wood)
            sign(label[0],-w*.423,h-1.06,front+1.56,.69,True)
    if i in (3,9):
        for j in range(6):urn(1.69+(j%3)*.65,.018,front+.59+(j//3)*.61,.305,'bd935f',True)
        for j in range(2):crate(-1.76-j*.89,.02,front+.82,.86)
    if i in (4,5):
        for t in range(10):
            a=w/10
            x=-w/2+a*t
            face([(x,2.75,front+.21),(x+a,2.75,front+.21),(x+a,2.19,front+1.41),(x,2.19,front+1.41)],pick(['bd8a56','ca9d6d']) if t%2 else 'dec592','Cloth')
            box(x+a/2,2.09,front+1.41,a,.2,.04,'916448' if t%2 else paper,'Cloth')
        for s in [-1,1]:pole((s*w*.49,.01,front+1.4),(s*w*.49,2.29,front+1.4),.049)
    if official:
        for x in [-4.6,-2.36,2.36,4.6]:
            box(x,.88,front+.18,.245,1.02,.29,'b7ad9c','Stone')
            box(x,1.41,front+.18,.34,.15,.34,paper,'Stone')
        for x in [-3.47,3.47]:
            for yy in [.78,1.16]:box(x,yy,front+.18,2.24,.11,.18,'cec2a6','Stone')
    if i==2:
        slab(0,2.72,w,5.08,.1)
        for s in [-1,1]:
            box(s*w*.49,1.06,2.8,.18,2.12,5.28,paper,'Plaster')
            box(s*w*.49,2.16,2.8,.33,.13,5.33,tile,'Roof')
            box(s*w*.32,1.02,5.32,w*.36,2.04,.215,paper,'Plaster')
            box(s*w*.32,2.12,5.32,w*.36,.16,.37,tile,'Roof')
            pole((s*1.14,.11,5.28),(s*1.14,2.65,5.28),.122)
            for a in range(2):urn(s*2.9,.13,1.47+.77*a,.34)
        box(0,1.17,5.28,2.23,2.24,.18,wood)
        box(0,2.46,5.28,2.67,.43,.46,frame)
        roof(0,2.57,5.28,3.16,1.73,.61)
        for s in [-1,1]:lamp(.92*s,2.42,5.72,.63)

def stall(fish=False):
    slab(0,0,3.95,2.42,.09)
    box(0,.52,0,3.57,.82,1.38,wood)
    for a in range(11):box((a-5)*.314,.49,.695,.28,.84,.034,pick([terra,wood,'ad764e']))
    box(0,.953,0,3.76,.125,1.55,ochre)
    if fish:
        for x in [-1.76,1.76]:
            for z in [-.96,.96]:pole((x,0,z),(x,2.49,z),.069)
        roof(0,2.4,0,4.36,2.87,.77,False,True)
        for x in [-1.76,1.76]:lamp(x,2.35,.95,.62)
    else:
        pole((-.63,0,-.52),(-.63,3.16,-.52),.066)
        for j in range(24):
            def rad(a,r,h):return (-.63+r*cos(a*pi/12),h,-.52+r*sin(a*pi/12))
            for y,r,t,d in [(3.17,.017,2.82,.74),(2.82,.74,2.39,1.82)]:
                face([rad(j,r,y),rad(j+1,r,y),rad(j+1,d,t),rad(j,d,t)],['d89645','f2c575','e8af59'][j%3],'Cloth')
            pole(rad(j,0,3.15),rad(j,1.84,2.38),.018,terra)
    for j in range(4):
        x=(j-1.5)*.87
        box(x,1.055,0,.81,.1,1.31,'604433')
        for s in [-1,1]:
            box(x+s*.398,1.134,0,.058,.18,1.33,ochre)
            box(x,1.134,s*.62,.81,.18,.06,ochre)
        for q in range(4):
            for a in range(1 if fish else 3):
                z=(q-1.5)*.29
                if fish:
                    L.clump(A([x,1.207,z]),A([.29,.092,.114]),L.c('a4b9b8'),'Painted',13)
                    face([(x+.14,1.23,z),(x+.36,1.23,z+.13),(x+.36,1.23,z-.12)],'627b79','Painted')
                else:L.clump(A([x+(a-1)*.243,1.22,z]),A([.133,.143,.134]),L.c(['bd4225','f69c2a','879838','edca67'][j]),'Painted',13)
    for j in range(2):crate(1.43+j*.365,0,1.03-j*.74,.63)

def landing():
    for j in range(10):
        z=3.45-.49*j
        for a in range(-4,5):
            h=1.96 if abs(a)>2 else .21+j*.191
            box(a*1.14,h/2,z,1.131,h,.495,pick(['807b70','898374','918978','9d9182']),'Stone')
    slab(0,-2.61,10.22,2.9,1.96)
    for s in (-1,1):
        for j in range(4):
            x=s*4.77
            box(x,2.38,3.32-j*1.83,.32,.88,.36,'ada291','Stone')
            box(x,2.82,3.32-j*1.83,.42,.16,.46,paper,'Stone')
        for h in [2.18,2.62]:box(s*4.77,h,.53,.17,.13,5.63,'c7baa5','Stone')
        for j in range(3):crate(s*3.94,1.965,.74-j*.94,.86)
        crate(s*3.97,2.69,.2,.77)
        pole((s*3.72,1.95,2.98),(s*3.72,2.64,2.98),.17)
        for h in (2.24,2.33,2.42):turn(s*3.72,2.98,[(h,.19),(h+.07,.19)],ochre)

def boat():
    def point(a,t):
        u=(a-10)/10
        return (u*5.2,.06+.69*t+.69*u**4,(1.13-.84*u**4)*(.64+.36*t))
    for j in range(20):
        x,h,w=point(j,.95);x1,h1,w1=point(j+1,.95)
        face([(x,h,-w),(x1,h1,-w1),(x1,h1,w1),(x,h,w)],pick([terra,'ab744c','98643f']))
        for s in [-1,1]:
            for i in range(4):
                face([(p,q,r*s) for p,q,r in [point(j,i/4),point(j+1,i/4),point(j+1,(i+1)/4),point(j,(i+1)/4)]],[dark,'623719',wood,'432619'][i])
            pole((x,h+.07,w*s),(x1,h1+.07,w1*s),.051,ochre)
    for j in [0,20]:
        x,h,w=point(j,1)
        box(x,h-.31,0,.1,.79,.51,wood)
    for j in range(14):
        def arc(x,k):return (x,.82+1.54*sin(k*pi/14),1.07*cos(k*pi/14))
        for i in range(6):
            a=-2.71+i*.89
            face([arc(a,j),arc(a+.89,j),arc(a+.89,j+1),arc(a,j+1)],pick(['826346','b18b5f','9a7b57','a98656']),'Cloth')
            pole(arc(a,j),arc(a,j+1),.044,dark)
        pole(arc(2.63,j),arc(2.63,j+1),.041,wood)
    for s in [-1,1]:
        crate(s*3.18,.867,.26,.68)
        pole((s*3.8,1.04,-.94),(s*1.2,.27,-2.13),.055,ochre)

names=['青瓦三间宅','封火墙院宅','麻石街米行','晒布棚布庄','临街茶楼','重檐酒楼','纸伞果摊','竹棚鱼市','湘江货栈','麻石埠头','竹篷货船','府衙正堂']
notes=['三开间、穿枋木柱和灰瓦双坡顶','前门内院与阶梯式封火墙','谷袋、陶缸与粮柜','挑檐布幔、斜插布匹和挑牌','二层槛窗、临街廊栏和茶幌','重檐木楼、灯笼与封火山墙','分瓣油纸伞与四色时果','竹竿顶棚与分格鱼盘','木箱、货缸和宽开间货廊','临水石阶、系船桩、护栏和箱货','翘首船身、竹篾拱篷与船桨','石栏台阶、朱柱与公堂匾']
def build():
    L.rng.seed(921421)
    cat=Path('catalog.json')
    rows=[m for m in json.loads(cat.read_text()) if m['id'] not in {'CS-%03d'%j for j in range(1,13)}]
    for i,name in enumerate(names,1):
        id='CS-%03d'%i
        L.batches.clear()
        if i==10:landing()
        elif i==11:boat()
        elif i in [7,8]:stall(i==8)
        else:shop(i)
        print(id,name)
        L.export(id)
        rows.append(dict(id=id,name=name,folder='长沙模型库',version=1,desc=notes[i-1]+'。长沙府 · 明清街市配套馆藏。',
            check='旋转观察屋面、侧面及背面，切换到 SCENE-002 查看场景效果。' if i not in (7,8,10,11) else '旋转查看近景陈设，切换到 SCENE-002 查看组合效果。',
            themes=['classic'],usage=[dict(theme='classic',context='长沙府 · 明清街市 / SCENE-002',source=id+'.glb')],references=[],
            previewDirection=[.47,.36,1] if i!=10 else [.52,.68,1],paletteLabels={'#80482c':'木构','#605d59':'瓦面','#ded1b5':'墙灰','#938977':'石基','#b34228':'织物','#e1b45f':'彩饰'}))
    cat.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
if __name__=='__main__':build()
