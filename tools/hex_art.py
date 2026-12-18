"""Generate original two-times-resolution battleground and animated company sprites."""
from pathlib import Path
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageColor, ImageOps

out=Path('game/hex')
rng=random.Random(23)
rnd=rng.uniform
pick=rng.choice
S=2
def color(c):
    return ImageColor.getrgb('#'+c) if isinstance(c,str) else c
def bind(canvas):
    global d
    d=ImageDraw.Draw(canvas,'RGBA')
def line(c,w,*a):
    d.line([round(x*S) for x in a],color(c),max(1,round(w*S)),joint='curve')
def poly(c,*a):
    d.polygon([round(x*S) for x in a],color(c))
def oval(c,x,y,w,h):
    d.ellipse([round((x-w)*S),round((y-h)*S),round((x+w)*S),round((y+h)*S)],color(c))
def box(c,x,y,w,h):
    d.rectangle([round(x*S),round(y*S),round((x+w)*S),round((y+h)*S)],color(c))
def center(x,y):
    return 59+83*(x+.5*(y%2)),58+72*y
def rock(x,y,r):
    a,b,c=pick([('454b43','89866e','c9bf9f'),('343f3c','70796b','b4bda8'),('4b4d43','93907a','dfcfab')])
    poly(a,x-r,y,x-r*.6,y-r*.6,x+r*.7,y-r*.45,x+r,y,x+.2*r,y+r*.42)
    poly(b,x-r,y,x-r*.4,y-r*.7,x+r*.72,y-r*.5,x+.3*r,y+.05*r)
    line(c,.7,x-r*.79,y-r*.34,x-r*.46,y-r*.69,x+r*.4,y-r*.61)
def tree(x,y,r):
    shades=pick([('112e27','194834','2d6838','609138','a3bd4f'),('17352f','23533d','3d8044','75ab44','c5d973'),('1a3725','385427','6d842b','a4b635','e5cf60')])
    oval((14,28,21,95),x+r*.5,y+r*.1,r*1.25,r*.45)
    line('453824',r*.26,x,y,x,y-r)
    for i in range(5):
        cx=x+math.cos(i*2.7)*r*.55
        cy=y-r*(.9+i*.22)
        oval(shades[0],cx,cy,r*.7,r*.67)
        for j in range(62):
            a=rnd(0,6.28)
            u=rnd(.05,.62)
            dx,dy=math.cos(a)*u,math.sin(a)*u
            v=round(2-1.6*dx-2*dy+rnd(-.8,.8))
            oval(shades[min(4,max(0,v))],cx+dx*r,cy+dy*r,r*rnd(.07,.22),r*rnd(.065,.15))
def landscape():
    w,h=1140*S,694*S
    gen=np.random.default_rng(921)
    def noise(scale):
        arr=gen.normal(size=(h//scale+2,w//scale+2)).astype('f')
        return np.asarray(Image.fromarray(arr).resize((w,h),Image.Resampling.BICUBIC))
    y,x=np.indices((h,w),dtype='f')/S
    n=noise(6)
    broad=noise(100)
    grain=noise(1)
    small=noise(23)
    heights=np.zeros_like(n)
    crag=np.zeros_like(n)
    for cx,cy in [(3,3),(4,5),(8,3),(9,5),(8,1),(4,7),(4,0),(8,8),(5,6),(7,2)]:
        a,b=center(cx,cy)
        mountain=(cx,cy) in [(4,0),(8,8),(5,6),(7,2)]
        for dx,dy,r in [(0,-9,36),(-20,9,23),(17,14,25)]:
            xx=(x-a-dx)*.88
            yy=y-b-dy
            radius=np.hypot(xx,yy)
            if mountain:
                theta=np.arctan2(yy,xx)
                radius*=1+.14*np.sin(7*theta+n*.16)+.09*np.cos(4*theta+small*.25)
            v=np.maximum(0,1-radius/r)
            heights+=v**1.25*(40 if mountain else 11)
            if mountain:crag=np.maximum(crag,v)
    heights+=np.maximum(0,heights)**.65*(n*.13+small*.26+grain*.027)
    gy,gx=np.gradient(heights)
    lit=np.clip((gx+gy)*.95,-.64,.8)
    ground=np.zeros((h,w,3),dtype='f')+[114,139,68]
    def paint(c,f):
        t=np.clip(f,0,1)[...,None]
        ground[:]=ground*(1-t)+np.array(c)*t
    paint([55,102,57],.31+broad*.46+n*.11)
    paint([173,156,78],small*.19-broad*.28)
    paint([181,158,92],heights*.075)
    paint([102,104,94],crag*4+n*.13)
    paint([192,182,155],(crag-.58)*2.6+small*.12)
    road=np.minimum.reduce([abs(y-(58+72*j)-np.sin(x/54+j)*6+np.sin((x-580)/123)*9-small*1.4-n*.4) for j in (1,4,7)])
    paint([189,154,92],(14-road)/8+n*.15)
    paint([216,185,124],(7-road)/8+n*.15)
    paint([101,114,64],heights*.085)
    paint([122,123,111],crag*4+n*.12)
    paint([213,208,184],(crag-.63)*2.5+small*.15)
    river=577.75-20.75*np.cos((y-58)*np.pi/72)+small*1.7+n*.6
    bank=abs(x-river)+n*.7
    paint([53,90,54],(39-bank)/8)
    paint([202,184,124],(32-bank)/3)
    paint([98,173,159],(27-bank)*.8)
    paint([30,111,135],(26-bank)/8)
    paint([17,79,107],(20-bank)/17+small*.08)
    shade=1+lit+n*.043+small*.038+grain*.041+noise(3)*.035+broad*.036
    shade*=np.clip(.65+np.minimum.reduce([x,y,w/S-x,h/S-y])*.006,0,1)
    im=Image.fromarray(np.uint8(np.clip(ground*shade[...,None],0,255)))
    bind(im)
    for i in range(24000):
        a,b=rnd(0,1139),rnd(0,693)
        z=int(b*S),int(a*S)
        if bank[z]<30 or road[z]<10 or crag[z]>.13:continue
        if i%7==0:
            line((51,72,29,100),.8,a,b,a+2,b+1)
            line(pick(['b8b958','94ac50','dbb857']),.7,a,b,a+1,b-2)
            if i%21==0:oval(pick(['faf0be','f3cf54','cdb1dd']),a,b-2,1,.65)
        else:line((208,214,105,65),.5,a,b,a+1,b-rnd(.5,2))
    for cx,cy in [(4,0),(8,8),(5,6),(7,2)]:
        a,b=center(cx,cy)
        for i in range(25):
            t=rnd(.25,2.9)
            rock(a+math.cos(t)*rnd(26,37),b+math.sin(t)*rnd(18,30),rnd(1.7,5.3))
    for i in range(1400):
        b=rnd(0,692)
        a=river[int(b*S),0]
        if i%3==0:
            rock(a+pick([-1,1])*rnd(25,33),b,rnd(.7,3.8))
        else:
            a+=rnd(-23,23)
            line((200,249,245,rng.randint(30,145)),.55,a,b,a+rnd(1,5),b-.6)
    for j in [1,4,7]:
        a,b=center(6,j)
        box('453523',a-40,b-10,80,24)
        for i in range(-39,40,5):
            box(pick(['b7834b','996037','c39253']),a+i,b-10,4,20)
            line('dfbb77',.6,a+i,b-10,a+i,b+9)
        for y0 in (b-12,b+10):
            line('462d1f',3,a-41,y0,a+41,y0)
            line('d3a466',1,a-41,y0-1,a+41,y0-1)
            for x0 in range(-40,41,20):
                box('533626',a+x0-2,y0-5,4,9)
                oval('e4be78',a+x0,y0-5,2,1.3)
    forest=[]
    for cx,cy in [(3,1),(4,2),(5,2),(7,7),(8,6),(9,7),(3,6),(9,1)]:
        a,b=center(cx,cy)
        for i in range(17):
            t=i*2.4
            r=math.sqrt(i)*7
            forest.append((b+math.sin(t)*r+9,a+math.cos(t)*r,rnd(6,11)))
    for i in range(180):
        a,b=rnd(0,1140),rnd(0,695)
        if i%2:a=pick([rnd(0,22),rnd(1116,1140)])
        else:b=pick([rnd(0,19),rnd(675,695)])
        if abs(a-578)>55:forest.append((b,a,rnd(6,15)))
    for b,a,r in sorted(forest):tree(a,b,r)
    im.save(out/'valley.bin',format='WEBP',quality=92)

if __name__=='__main__':landscape()

ink='18202b'
gold='efbc55'
steel='9daec0'
cream='fff1b1'
wood='7d4526'
def soldier(x,y,k,i,frame):
    step=math.sin((frame+i)*math.pi*.5)
    stride=3*step
    rider=k in (4,5,7)
    heavy=k in (5,7)
    if rider:
        coat=['4a3027','743f24','aa5a2a'] if k==4 else ['191d29','303440','565461']
        if k==7:coat=['615b5d','ad9984','eee3c5']
        for j in range(4):
            a=x+(-6 if j<2 else 6)+j%2*3
            f=a+stride*(-1 if j in (0,3) else 1)
            line(ink,2.4,a,y-10,f+1,y-4,f-1,y)
            line(coat[2],.9,a-.6,y-9,f,y-4)
        line(ink,3,x-7,y-14,x-12,y-12,x-15,y-6+step*2)
        oval(coat[0],x,y-11,10,5.8)
        oval(coat[1],x-1,y-12,9.5,4.7)
        oval(coat[2],x-5,y-14,4,1.8)
        poly(coat[1],x+4,y-15,x+8,y-23,x+14,y-20,x+9,y-9)
        line(ink,2.3,x+4,y-15,x+8,y-23,x+12,y-21)
        line(coat[2],3,x+9,y-21,x+14,y-17)
        line(ink,1.4,x+11,y-22,x+11,y-24)
        oval(ink,x+14,y-17,1.6,1.6)
        oval(ink,x+11,y-21,.8,.8)
        line(gold,1,x+13,y-20,x+11,y-17,x+2,y-14)
        if heavy:
            poly('465366',x-9,y-14,x+8,y-14,x+7,y-7,x,y-5,x-8,y-7)
            for a in range(-8,8,2):line(steel,.6,x+a,y-14,x+a-.5,y-8)
            line(gold,1.1,x-9,y-9,x,y-6,x+7,y-8)
        y-=12
    else:
        for j in [-1,1]:
            line(ink,2.7,x+j*1.6,y-7,x+j*(2+stride*.7),y-1,x+j*(2+stride*.7)+1.2,y-1)
    y-=abs(step)*.7
    if rider or k==2:poly(dark,x-1,y-15,x-12,y-13+step,x-9,y-10,x-13,y-8,x-2,y-5)
    poly(ink,x-5,y-14,x+4,y-14,x+5,y-4,x-5,y-4)
    poly(team,x-4,y-14,x+3,y-14,x+4,y-5,x-4,y-5)
    box('303a4b',x-3,y-13,6,6)
    for a in [-12,-10,-8]:line(steel,.6,x-3,y+a,x+1,y+a)
    line(gold,1,x-4,y-7,x+4,y-7)
    oval(ink,x-3,y-13,3,2.7)
    oval(team,x-3,y-13,2.7,2.2)
    line(light,1,x-5,y-14,x-2,y-14)
    oval(ink,x,y-17,4,4.3)
    box('c88a5a',x,y-18,3.8,3.6)
    line(ink,1,x+2,y-17,x+4,y-17)
    oval('323944',x,y-19,4.5,3.5)
    oval(steel if not heavy else gold,x-1,y-20,2.8,1.8)
    line(gold if k else 'df9951',1,x-4.5,y-18,x+5,y-18)
    if k==0:poly('d39a4e',x-6,y-18,x,y-23,x+6,y-18)
    if rider or k==1:
        line(team,2.6,x,y-22,x-2,y-25,x-6,y-24+step)
        line(light,.9,x,y-23,x-3,y-26,x-6,y-25+step)
    line(ink,2.5,x-3,y-12,x,y-9,x+5,y-11)
    oval('efb475',x+5,y-11,1.4,1.4)
    if k==1:
        poly(ink,x-5,y-13,x+3,y-15,x+6,y-5,x+1,y-2,x-4,y-5)
        poly(gold,x-4,y-12,x+2,y-14,x+5,y-5,x+1,y-3,x-3,y-5)
        poly(dark,x-3,y-11,x+1,y-13,x+4,y-6,x+1,y-4,x-2,y-6)
        oval(cream,x,y-8,1.7,1.7)
    if k==3:
        line(gold,1.5,x+4,y-19,x+8,y-15,x+8,y-8,x+4,y-4)
        line('fcf0ca',.65,x+4,y-19,x+2,y-11,x+4,y-4)
        line('e9ddd3',.9,x+1,y-11,x+11,y-11)
    elif k in (2,4,5,7):
        a,b=x+13+step*2,y-(32 if k==2 else 25)+step*3
        line(ink,1.8,x+1,y-2,a,b)
        line('c38c46',.8,x+1,y-2,a,b)
        poly(cream,a-2,b+1,a+2,b-6,a+2,b+2)
        line(team,2,a,b+3,a-6,b+1+step)
    else:
        line(ink,2.5,x+5,y-11,x+10,y-19+step*3)
        line('eef5ff',1.45,x+5,y-12,x+10,y-19+step*3)

def catapult(x,y,f):
    for a in [-10,8]:
        oval(ink,x+a,y,5,5)
        oval('b57334',x+a,y,3.6,3.6)
        oval(ink,x+a,y,2,2)
    for c,w in [(ink,4),('be7736',2)]:
        line(c,w,x-14,y-2,x+14,y-2,x+1,y-20,x-12,y-2)
    a=math.radians(130-f*24)
    tx,ty=x+20*math.cos(a),y-19-20*math.sin(a)
    line(ink,4,x-9*math.cos(a),y-19+9*math.sin(a),tx,ty)
    line('edac5c',2,x-9*math.cos(a),y-19+9*math.sin(a),tx,ty)
    oval(gold,x+1,y-19,2,2)
    oval(ink,tx,ty,5.2,4)
    oval('6c7278',tx,ty-1,4,3.5)
    oval('c9ccbb',tx-1,ty-2,2,1.3)
    line(team,3,x-12,y-6,x+11,y-6)
def roof(x,y,r):
    box('451f19',x-r*.72,y-r*.4,r*1.44,r*.45)
    for i in range(-2,3):
        box('dd7031',x+i*r*.28-1,y-r*.35,2,r*.35)
        box('ffce68',x+i*r*.28+.85,y-r*.27,r*.12,r*.17)
    poly(ink,x-r,y-r*.6,x-r*.62,y-r*.59,x-r*.42,y-r*.98,x+r*.42,y-r*.98,x+r*.62,y-r*.59,x+r,y-r*.6,x+r*.8,y-r*.32,x-r*.8,y-r*.32)
    for i in range(-7,8):
        line(light if i%2 else team,r*.08,x+i*r*.055,y-r*.94,x+i*r*.116,y-r*.47)
    line(gold,1.1,x-r,y-r*.63,x-r*.75,y-r*.41,x+r*.75,y-r*.41,x+r,y-r*.63)
    line(gold,1,x-r*.48,y-r*.99,x+r*.48,y-r*.99)
def fort(city,broken):
    w=36 if city else 27
    x,y=48,61
    oval((12,17,17,110),x+2,y-3,w+5,16)
    if broken:
        for i in range(54):
            rock(rnd(48-w,48+w),rnd(45,65),rnd(2,7))
        for a in [-w,w]:box('544335',x+a-2,y-18,4,19)
        return
    box('353339',x-w,y-28,2*w,29)
    roof(x,y-15,21 if city else 16)
    if city:roof(x,y-29,15)
    for j in range(4):
        for i in range(-w,w,7):
            a=x+i+(j%2)*3
            box(pick(['888781','a5a190','7f7e79','666d6a']),a,y-4*j,6.6,3.5)
    for a in range(x-w,x+w,7):
        box('77746c',a,y-17,4,6)
        box('ded3aa',a,y-17,4,1)
    for a in [x-w+4,x+w-4]:
        box('45484a',a-5,y-20,11,25)
        box('908f83',a-5,y-20,7,24)
        line('dac799',1,a-4,y-20,a-4,y+3)
        if city:roof(a,y-18,11)
        else:
            for j in [-5,0,5]:box('baaf94',a+j-1.6,y-23,3,5)
    oval(ink,x,y-5,8,8)
    box(ink,x-8,y-6,16,10)
    box('733723',x-6,y-7,12,11)
    for j in [-4,0,4]:line('cc8442',.6,x+j,y-7,x+j,y+3)
    for j in [-6,-2]:line('3d2117',1.1,x-6,y+j,x+6,y+j)
    roof(x,y-11,12)
def atlas():
    global S,team,dark,light
    S=4
    rng.seed(34)
    sheet=Image.new('RGBA',(8*192,11*192))
    for side in range(2):
        team,dark,light=[('1676e6','0d365e','80dafa'),('d63821','661626','ff9261')][side]
        for k in range(11):
            for f in range(4):
                im=Image.new('RGBA',(96*S,96*S))
                bind(im)
                if k>=8:fort(k==8,k==10)
                else:
                    places=[(-17,-5),(0,-8),(17,-5),(-10,10),(10,10)] if k<4 else [(-14,-5),(11,6)]
                    if k==7:places=[(0,5)]
                    for i,(dx,dy) in enumerate(places):
                        x,y=48+dx,58+dy
                        oval((14,17,20,105),x+2,y,9 if k<4 else 16,3.8)
                        if k==6:catapult(x,y-3,f)
                        else:soldier(x,y,k,i,f)
                if side and k<8:im=ImageOps.mirror(im)
                sheet.paste(im.resize((192,192),Image.Resampling.LANCZOS),(f*192+side*768,k*192))
    sheet.save(out/'legions.bin',format='PNG')

if __name__=='__main__':atlas()
