"""Changsha countryside study mesh set. Local metres, Y up, frontage +Z.
Build from tools/art-gallery. Stays independent of the city placement layer."""
from houses import (L,A,box,turn,pole,slab,face,sign,roof,lamp,crate,urn,steps,
                    dark,wood,tint,post,ochre,terra,paper,gray,gold,red,coal,
                    ivory,rnd,pick,pi,cos,sin,Path,json,window)
from trades import oval,cord,sack,table,steel,teal,linen,rope
import numpy as np
from math import hypot,atan2
spec=json.loads(Path(__file__).with_name('country.json').read_text())
L.dye.update(Grass='728943',Mud='886d4e',Brook='639f94',Fur='966237',Feather='ede2bf')
u=rnd.uniform
greens=['637934','74983c','79934c','8fa942','91ac57','507841']
straw=['cca054','c29140','d8ac56','b8833f']
stones=['948e7c','858575','a8a18e','817c71','a19784']
brown=['895436','733f25','9c663e','895239']
def spot(p,size,col,k='Painted',n=13):
    L.clump(A(p),A(size),tint(col,1),k,n)
def flat(x,z,w,d,h=.11,c='927353',k='Mud'):
    box(x,h/2,z,w,h,d,c,k)
def leaf(p,a,h,r,w,c,k='Grass'):
    x,y,z=p
    def at(t,s):
        l=r*t**1.4
        m=w*sin(t*pi*.95+.05)*s
        return (x+l*sin(a)+m*cos(a),y+h*(1.73*t-.78*t*t),z+l*cos(a)-m*sin(a))
    for j in range(3):
        q=j/3;b=(j+1)/3
        face([at(q,-1),at(q,1),at(b,1),at(b,-1)],tint(c,.68+j*.21),k)
def tuft(x,y,z,h=.2,n=6):
    for i in range(n):leaf((x,y,z),i*2.4+u(-.3,.3),h*u(.46,1.3),h*u(.35,.91),h*.085,pick(greens))
def tuftrow(w,z,y,n):
    for j in range(n):tuft(u(-w,w),y,z+u(-.06,.06),u(.12,.27),4)
def stone(x,y,z,w,h,d):box(x,y,z,w,h,d,pick(stones),'Stone')
def hoop(x,z,y,r,c=wood):
    turn(x,z,[(y-.023,r),(y+.023,r)],c)
def tub(x,y,z,r,h,c=ochre):
    turn(x,z,[(y,r*.8),(y+h,r),(y+h,r-.028),(y+.028,r*.82-.028),(y+.028,.003)],c,'Wood',16)
    for t in [.14,.84]:hoop(x,z,y+h*t,r*(.81+.21*t),dark)
def frame(x,y,z,w,h,d,c=wood):
    for s in (-1,1):
        for t in (-1,1):box(x+s*w/2,y+h/2,z+t*d/2,.132,h,.132,c)
        box(x+s*w/2,y+h-.12,z,.15,.2,d+.25,c)
        box(x,y+h-.12,z+s*d/2,w+.26,.16,.17,c)
def crop(i):
    if i in (28,29):
        ripe=i==28;w,d=(6,4) if ripe else (4,3)
        flat(0,0,w,d,.065);box(0,.077,0,w-.11,.037,d-.11,'71977a' if ripe else '87aba1','Brook')
        for s in [-1,1]:
            box(0,.084,s*(d/2-.055),w,.16,.11,'836a43','Mud')
            box(s*(w/2-.055),.084,0,.11,.16,d,'827040','Mud')
        for j in range(14 if ripe else 12):
            for l in range(10 if ripe else 9):
                if not ripe and l>6 and 4<=j<=6:continue
                x=(j-(6.5 if ripe else 5.5))*(.401 if ripe else .299)+u(-.031,.031)
                z=(l-(4.5 if ripe else 4))*(.37 if ripe else .309)+u(-.037,.037)
                h=u(.66,.93) if ripe else u(.19,.31)
                for k in range(7):
                    leaf((x,.084,z),k*2.4+j,h*u(.56,1.04),u(.13,.31) if ripe else .095,.039 if ripe else .015,pick(['acaa34','c5b340','c6bc52','97962f'] if ripe else greens))
                if ripe:
                    for m in (-1,1):
                        a=x+u(-.07,.08);b=z+.068*m
                        pole((x,.1,z),(a,h+.145,b),.012,'a19330','Grass',n=4)
                        for k in range(3):
                            pole((a+.06*k,h+.144-.018*k*k,b),(a+.06*(k+1),h+.144-.018*(k+1)**2,b),.043-.009*k,pick(['f1c95d','edc24b','e9ae42']),'Grain',.034-.009*k,n=4)
    if i==30:
        flat(0,0,4,3)
        for t in [-1,0,1]:
            box(0,.17,t*.942,3.94,.146,.792,'725339','Mud')
            for j in range(10):
                for s in [-1,1]:
                    x=(j-4.5)*.381;z=t*.94+s*.177
                    if t==-1:tuft(x,.23,z,u(.24,.38),10)
                    else:
                        for k in range(9):
                            leaf((x,.209,z),k*2.4,.202+.016*k,.191-.014*k,.064,pick(greens if not t else ['809847','aac764','aac352','9bad54']))
                        spot((x,.414,z),(.096,.122,.098),'bbcf74','Grass')
    if i==31:
        for x in (-1.68,0,1.68):
            for s in [-1,1]:
                pole((x,0,s*.96),(x,2.38,s*.686),.041,ochre)
                pole((x,.21,s*.93),(x,2.179,-s*.685),.025,wood)
                pole((-1.79,2.24,s*.705),(1.79,2.24,s*.705),.036,rope) if x==0 else None
        for j in range(-5,6):
            pole((j*.34,2.27,-.955),(j*.34,2.27,.955),.027,ochre)
            for s in (-1,1):
                for _ in range(4):
                    x=j*.34+u(-.17,.17);z=u(.02,.85)*s
                    spot((x,2.32+u(-.042,.118),z),(.20,.052,.23),pick(greens),'Grass')
                    if rnd.random()<.25:oval(x,2.427,z,.055,.041,.046,'f2cf45')
                if (j+s)%3==0:
                    x=j*.34;z=.59*s;h=u(.24,.54)
                    pole((x,2.32,z),(x+.07,2.32-h,z),.026,'647a35','Grass',.064)
                    oval(x+.07,2.33-h,z,.065,.073,.065,'658f3e','Grass')
        for x in [-1.68,0,1.68]:
            for j in range(12):
                a=j*1.72;z=.956-j*.023
                spot((x+.08*sin(a),.18+j*.181,z+.092*cos(a)),(.148,.095,.154),pick(greens),'Grass')
    if i in [32,33,61]:
        canal=i==33;w,h=(8,1.25) if i==61 else (5,.26)
        if canal:
            flat(0,0,5,1.6,.105,'729b8a','Brook')
            for s in [-1,1]:
                for j in range(10):stone(.5*j-2.25,.211,.661*s,.494,.42,.281)
                box(.81,.573,.57*s,.116,1.14,.136,wood)
            for j in range(4):box(.8,.161+j*.136,0,.071,.128,1.1,pick(brown))
            box(.81,1.1,0,.18,.114,1.52,post)
            pole((.8,.51,0),(.8,1.445,0),.044)
            box(.81,1.39,0,.087,.086,.45,terra)
        else:
            d=.419 if i==32 else 1.095
            profile=[(-d-.56*h,0),(-d,h),(d,h),(d+.56*h,0)]
            for j in range(24):
                x=w*(j/24-.5);x1=x+w/24
                for m,((z,y),(v,t)) in enumerate(zip(profile,profile[1:])):
                    face([(x,y,z),(x,t,v),(x1,t,v),(x1,y,z)],tint('ae9063' if m==1 else '718042',u(.93,1.06)),'Mud' if m==1 else 'Grass')
                if i==61:
                    for r in range(4):stone(x+w/48,.158+r*.29,1.76-r*.16,w/24-.009,.286,.24)
            for s in (-1,1):
                face([(s*w/2,y,z) for z,y in profile], '886747','Mud')
                tuftrow(w*.48,d*s,h-.04,28)
            if i==61:
                for x in [-3.6,-1.2,1.2,3.6]:stone(x,1.48,.788,.243,.74,.24)
    if i==34:
        for z in [-.66,.66]:
            for s in [-1,1]:pole((s*1.235,0,z),(0,2.04,z),.088,post)
            for y in [.34,1.74]:box(0,y,z,2.53 if y<1 else .964,.165,.153,wood)
        pole((0,2,-.935),(0,2,.935),.14,dark,n=12)
        for i in range(24):
            a=i*pi/12;b=a+pi/12
            def pt(t,r,z):return (r*cos(t),2+r*sin(t),z)
            for z in [-.311,.311]:
                pole(pt(a,.085,z),pt(a,1.73,z),.042,wood)
                for r in [1.435,1.72]:pole(pt(a,r,z),pt(b,r,z),.045,terra)
            box(*pt(a,1.67,0),.319,.046,.73,pick(brown),rot=a)
            pole(pt(a,1.65,.371),pt(b,1.842,.371),.076,'ad834b')
    if i==35:
        turn(0,0,[(0,.89),(.59,.98),(1.37,1.04),(1.42,1.181),(2.41,.138),(2.48,0)],'b78635','Grain',28)
        for j in range(94):
            a=j*pi/47
            for y,h,r,t in [(.048,1.45,.95,1.02),(1.33,2.41,1.213,.137)]:
                pole((r*sin(a),y+u(-.045,.066),r*cos(a)),(t*sin(a),h,t*cos(a)),.067,pick(straw),'Grain',.024,n=5)
        for h in [.37,.76,1.23]:hoop(0,0,h,1.058+.041*h,dark)
        pole((0,0,0),(0,2.76,0),.051,post)
    if i==36:
        flat(0,0,7,5,.052,'ad916f')
        for j in range(18):
            x=(j-8.5)*.282
            box(x,.082,-.21,.273,.06,u(2.29,2.82),pick(straw),'Grain')
        for _ in range(186):
            spot((u(-2.445,2.445),.116,u(-1.32,.93)),(.053,.028,.074),pick(['efd37a','daa854','deb059']),'Grain',9)
        for x in (-2.8,-1.75):sack(x,.05,1.88)
        tub(2.63,.052,1.86,.431,.12)
        pole((-.61,.107,1.89),(1.417,.107,1.551),.029,wood)
        box(1.43,.134,1.55,.131,.15,.817,terra)
    if i==37:
        pole((0,0,0),(0,1.91,0),.052)
        pole((-1,1.41,0),(1,1.41,0),.046)
        turn(0,0,[(.72,.35),(1.06,.197),(1.441,.278),(1.51,.088)],'686e69','Cloth')
        oval(0,1.671,0,.177,.196,.181,ochre)
        hat(0,1.75,0,.45)
        for s in [-1,1]:
            pole((0,1.4,0),(.711*s,1.349,0),.161,'787969','Cloth',.108)
            for j in range(8):pole((.62*s,1.37,0),(.93*s,1.28+u(-.13,.14),u(-.113,.113)),.016,rope)
            oval(.077*s,1.682,.156,.016,.018,.021,coal)
        hoop(0,0,1,.23,'913a23')
def hat(x,y,z,r):
    turn(x,z,[(y,r),(y+.03,r),(y+r*.6,.064),(y+r*.62,.004)],'c79755',n=18)
    for j in range(18):
        t=j*pi/9
        pole((x,y+r*.623,z),(x+r*sin(t),y+.025,z+r*cos(t)),.006,'dfb972')

def house(x,z,w,d,h,kind):
    shrine=kind in (41,47)
    thatch=kind in (38,43,60)
    store=kind==42
    bottom=.68 if store else .14
    r=min(d*.315,1.58);front=z+d*.5
    skin='c5a475' if thatch else ('dccaaa' if kind!=39 else 'bb9570')
    if not store:slab(x,z,w+.17,d+.19,bottom)
    else:
        for a in [-1,0,1]:
            for b in (-1,1):
                stone(x+a*w*.43,.302,z+b*d*.41,.24,.606,.24)
                stone(x+a*w*.43,.574,z+b*d*.41,.429,.106,.428)
        box(x,bottom-.055,z,w+.36,.159,d+.34,wood)
    H=h-bottom
    frame(x,bottom,z,w,H,d,'853321' if shrine else post)
    for s in [-1,1]:
        a=x+s*w*.5
        if kind not in [43,60]:
            box(a,bottom+H/2,z,.135,H,d,skin,'Plaster')
            face([(a,h-.06,z-d/2),(a,h+r,z),(a,h-.06,front)],skin,'Plaster')
            for j in [-1,0,1]:box(a,bottom+H*.5,z+j*d*.452,.19,H,.105,post)
            if not shrine and not store:
                for j in range(5):box(a+s*.094,bottom+H*.59,z+(j-2)*.142,.074,.74,.123,dark)
            for y in [bottom+.18,h-.33]:box(a,y,z,.196,.146,d+.065,wood)
    if kind!=60:
        box(x,bottom+H*.5,z-d*.5,w,H,.128,skin,'Plaster')
        for s in [-1,0,1]:box(x+s*w*.345,bottom+H*.5,z-d*.5,.135,H,.19,wood)
    roof(x,h,z,w+.88,d+.96,r,shrine or kind==40,thatch)
    if thatch:
        for s in [-1,1]:
            for j in range(round(w*11)):
                a=x-w*.5-.34+j*.09
                pole((a,h+.145,front+.10 if s>0 else z-d/2-.1),(a,h-u(.06,.232),z+s*(d*.5+.52)),.058,pick(straw),'Grain',.021,n=4)
    if kind in (60,43):
        for s in [-1,1]:
            for t in [-1,1]:pole((x+s*w/2,h-.8,z+t*d/2),(x+s*(w/2-.7),h-.15,z+t*d/2),.052)
        if kind==43:
            for j in range(10):box(x-w/2+.24+j*.5,bottom+.54,z-d/2+.064,.443,1.08,.101,pick(brown))
            for s in [-1,1]:
                for y in [.6,1.1]:box(x+s*w/2,y,z,.128,.116,d,wood)
            box(x+w/2-.48,.41,z+.2,.64,.517,d*.75,dark)
            for j in range(12):spot((x+w/2-.47,.683,z+(j-5.5)*.212),(.302,.143,.21),pick(straw),'Grain')
            hoop(x-w*.5,front,.97,.135,rope)
        else:
            for t in [-1,1]:table(x+t*(w/2-.39),z,.44,1.75,.41,.13)
        return
    if shrine:
        for s in [-1,1]:
            pole((x+s*w*.32,.139,front),(x+s*w*.32,h,front),.116,'963923')
            lamp(x+s*w*.264,h-.21,front+.094,.77)
        sign('宗祠' if kind==41 else '土地',x,h-.32,front+.196,.48 if kind==41 else .347)
        table(x,z-.174,w*.651,.701,.873,.146)
        box(x,1.584,z-d*.5+.104,w*.614,2.18 if kind==41 else 1.49,.117,'603123')
        for j in [-1,0,1]:
            box(x+w*.182*j,1.785,z-d*.5+.199,.304,1.064,.099,post)
            box(x+w*.182*j,1.785,z-d*.5+.256,.106,.71,.036,gold,'Gold')
            urn(x+w*.192*j,1.03,z-.13,.149,'997234')
            for a in [-1,0,1]:pole((x+w*.192*j,1.21,z-.13),(x+w*.192*j+.047*a,1.61,z-.13),.011,red)
        if kind==41:
            for s in [-1,1]:window(x+s*w*.413,1.682,front,w*.157,2.26,9)
            steps(x,front+.13,.167,3.8,2)
        return
    f=front-.56
    gap=1.38 if w>5 else 1.156
    for s in [-1,1]:
        center=x+s*(w+gap)/4
        box(center,bottom+H/2,f,(w-gap)/2,H,.139,skin,'Plaster')
        if not store:window(center,bottom+H*.534,f+.076,(w-gap)*.31,1.10)
        else:
            for j in range(9):box(center+(j-4)*.155,bottom+H/2,f+.111,.142,H,.066,pick(brown))
        box(x+s*gap/2,bottom+H/2,f,.122,H,.214,wood)
        box(x+s*w*.442,bottom+H/2,front,.116,H,.129,wood)
        # One leaf folded inward on the jamb.
        box(x+s*(gap/2-.088),bottom+1.013,f-.34,.088,2.022,.64,wood)
    box(x,h-.202,f,gap,.412,.18,post)
    if store:steps(x,front,.688,1.295,4)
    if kind in [38,39]:
        urn(x+w*.328,.015,front+.417,.29,'776244')
        for j in range(7):
            a=x-w*.316+(j%3)*.153
            pole((a,.12+j//3*.143,front+.116),(a,.12+j//3*.143,front+.844),.076,pick(brown))
    if kind==40:
        for s in (-1,1):lamp(x+s*1.155,h-.22,front,.911)

def buildings(i):
    if i in (38,39,41,42,43,47):
        house(0,0,*{38:(5,4,2.53),39:(7,5,2.92),41:(10,8,3.77),42:(4,3,3.162),43:(5,3.6,2.62),47:(3,2.6,2.58)}[i],i)
    if i==40:
        flat(0,0,16,14,.08,'b3ab95','Stone')
        house(0,-4.21,13.66,4.76,3.69,40)
        for s in (-1,1):
            house(s*5.61,1.927,3.66,6.17,2.857,39)
            box(s*4.488,1.132,6.46,6.98,2.18,.236,paper,'Plaster')
            # Shallow wall coping only needs two pitches and a continuous ridge.
            for f in [-1,1]:
                for j in range(25):
                    a=s*4.484-3.52+j*.282
                    face([(a,2.214,6.46+f*.42),(a+.282,2.214,6.46+f*.42),
                          (a+.282,2.461,6.46),(a,2.461,6.46)],pick(['635c55','6e685d','5e5a56']),'Roof')
            box(s*4.484,2.45,6.46,7.05,.129,.135,'5f584e','Roof')
            box(s*7.84,1.125,0,.219,2.11,13.07,paper,'Plaster')
            box(s*7.84,2.245,0,.346,.176,13.42,'665d57','Roof')
            box(s*1.001,1.41,6.45,.215,2.756,.327,post)
            lamp(s*1.58,2.547,6.764,.784)
            for j in range(5):stone(s*2.424,.114,-1.05+j*.854,1.488,.095,.819)
        roof(0,2.75,6.46,4.04,1.954,.816,True)
        box(0,2.601,6.46,2.42,.335,.425,wood)
        sign('耕讀',0,2.61,6.78,.397)
    if i==44:
        for j in range(19):
            x=-1.477+j*.164
            pole((x,0,0),(x+u(-.071,.071),u(.91,1.214),0),u(.034,.051),pick(['aa8454','c59a62','928652']))
        for h in [.269,.823]:
            pole((-1.5,h,.028),(1.5,h,.028),.044,wood)
            for j in range(6):pole((-1.47+j*.574-.05,h-.086,.074),(-1.47+j*.574+.05,h+.078,.074),.021,rope)
        pole((-1.46,.284,-.055),(1.462,.823,-.055),.047)
    if i==45:
        for j in range(14):
            a=pi*j/7
            for t in range(3):
                b=a+t*.22
                def st(b,y,r):return (r*sin(b),y,r*cos(b))
                c=pick(stones)
                for r in [.60,.855]:
                    face([st(b,t*.22,r),st(b+.439,t*.22,r),st(b+.439,.218+t*.22,r),st(b,.218+t*.22,r)],c,'Stone')
                face([st(b,.22*(t+1),.6),st(b,.22*(t+1),.855),st(b+.439,.22*(t+1),.855),st(b+.439,.22*(t+1),.6)],c,'Stone')
        turn(0,0,[(.17,.588),(.17,.001)],'314f46','Brook')
        for s in (-1,1):box(s*.779,1.24,0,.126,2.258,.134,wood)
        pole((-1.104,1.644,0),(1.104,1.644,0),.074,wood)
        pole((-.412,1.644,0),(.412,1.644,0),.157,terra,n=12)
        for j in range(10):pole((-.229+j*.045,1.644,0),(-.187+j*.045,1.644,0),.17,rope,n=10)
        cord([(1.086,1.644,0),(1.086,1.307,0),(1.373,1.307,0)],.046)
        pole((0,1.647,.163),(0,.922,.163),.016,rope)
        tub(0,.616,.163,.201,.313)
        roof(0,2.37,0,2.31,1.598,.556)
    if i==46:
        for s in [-1,1]:
            for j in [1.617,2.91]:
                x=j*s;h=4.01 if j<2 else 3.09
                stone(x,.34,0,.51,.68,.58)
                box(x,h/2,0,.231,h,.227,post)
                for t in range(3):box(x,h-.51+t*.138,0,.37+.23*t,.117,.354+t*.18,terra)
            roof(s*2.32,3.102,0,1.878,1.247,.423,True)
            lamp(s*2.31,2.806,0,.734)
            pole((s*1.615,2.23,0),(s*.68,3.12,0),.089,wood)
        for y in [2.91,3.49]:box(0,y,0,3.7,.177,.276,wood)
        roof(0,3.99,0,4.066,1.737,.621,True)
        sign('望稻',0,3.251,.226,.528)

def mound(x,z,w,d,h):
    n=36
    rings=[]
    for j in range(8):
        t=j/7;r=1-t**1.67
        rings.append([(x+w*r*sin(a)*u(.956,1.044),h*t+u(-.017,.017)*h,z+d*r*cos(a)*u(.95,1.05)) for a in np.arange(n)*pi*2/n])
    L.add('Grass',rings,L.faces(8,n)[:,::-1],np.repeat([tint('7f9142',.69+.38*i/7) for i in range(8)],n,axis=0))
    for j in range(48):
        a=u(0,2*pi);t=u(.015,.87);r=1-t**1.67
        tuft(x+w*r*sin(a),h*(t-.047),z+d*r*cos(a),u(.108,.286)*w**.44,3)
def stele(x,z,h=1):
    stone(x,h*.121,z,.942*h,h*.25,.417*h)
    stone(x,h*.688,z,.513*h,h*.996,.177*h)
    stone(x,h*1.203,z,.604*h,h*.123,.247*h)
    for a in [-1,1]:box(x+a*.216*h,.71*h,z+.092*h,.034*h,.883*h,.023*h,'77796e','Stone')
def graves(i):
    if i==48:mound(0,0,1.173,.852,.761)
    if i==49:
        mound(0,-.243,1.217,.934,.744);stele(0,.646,.971);stone(0,.093,1.016,.86,.177,.42)
    if i==50:
        for j in [-1,0,1]:
            z=abs(j)*.758-.812
            mound(j*2.422,z,1.127,.859,.729)
            stele(j*2.422,z+.747,1.11 if not j else .87)
        for s in [-1,1]:
            for j in range(8):
                stone(s*3.86,.224,j*.601-2.133,.26,.432,.59)
                stone(s*(j*.478+.24),.224,-2.36,.463,.448,.267)
        for j in range(4):stone(0,.047,.55+j*.494,1.174,.086,.454)
    if i==51:
        mound(-.54,-.342,2.219,1.56,1.076)
        stele(1.662,.865,1.341)
        for j in range(10):stone(-2.446+j*.524,.127,1.845,.511,.244,.21)
    if i==52:mound(0,0,8,5.5,3.426)
    if i==53:
        mound(0,-1.57,5,4,2.714)
        for j in range(6):
            for m in [-1,0,1]:stone(m*1.083,(6-j)*.069,2.33+j*.53,1.069,(6-j)*.139,.505)
        for s in [-1,1]:
            for j in range(9):
                for l in range(1+int(u(0,3))):stone(s*(1.847+.56*j),l*.32+.162,2.51,.546,.315,.46)
                tuft(s*(2.05+j*.55),0,2.928,.371)
    if i==54:
        stone(0,.126,0,1.029,.246,1.44)
        for s in [-1,1]:
            oval(s*.255,.489,-.296,.226,.307,.362,gray,'Stone')
            oval(s*.218,.39,.389,.15,.135,.229,gray,'Stone')
            pole((s*.22,.425,.383),(s*.222,1,.215),.132,gray,'Stone',.166)
            oval(s*.236,1.62,.21,.104,.161,.102,gray,'Stone')
        oval(0,.882,-.066,.378,.66,.5,gray,'Stone')
        for j in range(14):
            a=j*pi/7
            oval(.374*cos(a),1.376+.339*sin(a),.143,.118,.123,.119,'878476','Stone')
        oval(0,1.4,.336,.35,.343,.332,gray,'Stone')
        oval(0,1.295,.616,.225,.119,.124,'a29b87','Stone')
        for s in [-1,1]:oval(s*.129,1.466,.651,.044,.038,.023,'49473a','Stone')
        oval(0,1.38,.713,.097,.063,.039,'746e64','Stone')

def export(start=28,end=72):
    cat=Path('catalog.json')
    remove={o['id'] for o in spec if start<=int(o['id'][3:])<=end}
    rows=[m for m in json.loads(cat.read_text()) if m['id'] not in remove]
    labels={'Wood':'木料','Roof':'瓦顶','Stone':'石料','Plaster':'墙灰','Cloth':'布料','Silk':'衣饰','Grass':'草叶','Grain':'稻谷','Brook':'水色','Mud':'土色','Gold':'彩饰','Fur':'毛色','Feather':'羽色','Iron':'铁件'}
    for i in range(start,end+1):
        m=spec[i-28];key=m['id'];assert key=='CS-%03d'%i
        rnd.seed(i+25000);L.rng.seed(i*777);L.batches.clear()
        if i<=37:crop(i)
        elif i<=47:buildings(i)
        elif i<=54:graves(i)
        elif i<=61:water(i)
        elif i<=67:person(i)
        else:animal(i)
        print(key,m['name'])
        L.export(key)
        rot=[.57,.79,1] if i in (28,29,30,32,33,36,40,50,51,52,53,55,57,58,59,60,61) else [.43,.247,1]
        if i>=68:rot=[.68,.258,1]
        if i in [31,34,41,44,45,56]:rot=[.52,.392,1]
        rows.append(dict(id=key,name=m['name'],version=1,folder='长沙模型库',
          desc=m['category']+' · '+m['detail']+'。'+('静态姿态，供近景检查。' if i>=62 else '乡野场景配套馆藏。'),
          check='设计参考（米） '+m['scale']+'。后续游戏检查项：'+m['review']+'。',themes=['classic'],
          usage=[dict(theme='classic',context='长沙府 · 乡野模型 / '+m['category'],source=key+'.glb')],references=[],previewDirection=rot,
          paletteLabels={'#'+L.dye[k]:v for k,v in labels.items() if k in L.batches}))
    rows=[m for m in rows if not m['id'].startswith('CS-')]+sorted([m for m in rows if m['id'].startswith('CS-')],key=lambda m:m['id'])
    cat.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')

def water(i):
    if i==61:return crop(61)
    if i==55:
        outline=[]
        for j in range(52):
            a=pi*j/26;r=.96+.05*cos(a*3)+.038*sin(a*7)
            x,z=4.7*r*sin(a),3.18*r*cos(a)
            outline.append((x,z))
            if abs(x)<1.17 and z>0:continue
            if j%3:tuft(x,.14,z,u(.3,.84))
            if j%7==1:
                for k in range(6):
                    a,b=x+u(-.31,.31),z+u(-.26,.26);h=u(.63,1.3)
                    pole((a,.1,b),(a,h,b+.08),.018,'728646','Grass')
                    pole((a,h-.18,b+.068),(a,h,b+.08),.039,wood)
        for k,rings,c in [('Mud',[(1.1,0),(1.043,.18),(.99,.23),(.905,.065)],'9a835d'),
                          ('Brook',[(.96,.122),(.01,.122),(0,.122)],'639e91')]:
            L.add(k,[[(x*r,y,z*r) for x,z in outline] for r,y in rings],L.faces(len(rings),52)[:,::-1],L.c(c))
        for j in range(36):
            x=pick([-1.9,2.1])+u(-1,.98);z=u(-1.5,1.26);r=u(.08,.255)
            oval(x,.134+.005*j% .017,z,r,.017,r,pick(greens),'Grass',8)
            if j%8==0:oval(x,.21,z,.077,.081,.063,'ecad9c')
        for j in range(5):stone(0,.067+.033*j,2.16+.285*j,1.47,.15,.295)
    elif i==56:
        for s in (-1,1):
            pole((1.44*s,0,0),(1.5*s,2.22,0),.049,ochre)
            for y in [1.73,1.79,1.85]:hoop(1.49*s,0,y,.063,rope)
        def knot(j,k):
            x=(j-10)*.145;return (x,1.81-.19*k-.36*(1-(x/1.49)**2),.135*sin(k*pi/6))
        for k in range(7):
            if k in [0,6]:cord([knot(j,k) for j in range(21)],.018)
            for j in range(k%2,21,2):
                if k==0:oval(*knot(j,k),.06,.049,.043,'ddac57')
                if k==6:oval(*knot(j,k),.033,.073,.036,steel)
                if k:
                    for m in [j-1,j+1]:
                        if 0<=m<=20:pole(knot(j,k),knot(m,k-1),.008,'826746')
    elif i==57:
        for j in range(-5,6):
            x=j*.16;t=2.5-j*j*.012
            pole((x,.045,-t),(x,.045,t),.083,pick(['b18c4c','988445','a99957']),n=10)
            for k in range(9):
                z=(k-4)*.509+u(-.1,.1)
                pole((x,.045,z),(x,.045,z+.033),.087,'776431')
            for z in [-1.76,0,1.76]:
                if not j:pole((-.934,.159,z),(.934,.159,z),.052,wood)
                cord([(x-.073,.08,z-.09),(x,.223,z),(x+.073,.08,z+.09)],.016,rope)
        pole((-.82,.247,-2.36),(.67,.247,2.63),.039,ochre)
        tub(.45,.12,-.93,.233,.37)
    elif i==58:
        def arch(x):return 1.36-.018*x*x-.0037*x**4
        def deck(x):return 1.78-.083*x*x
        for j in range(-8,8):
            x=j*.5;b=x+.5;c=pick(stones)
            for s in (-1,1):
                face([(x,arch(x),s*1.07),(b,arch(b),s*1.07),(b,deck(b),s*1.07),(x,deck(x),s*1.07)],c,'Stone')
                face([(x,arch(x),s*1.09),(b,arch(b),s*1.09),(b,arch(b)+.223,s*1.09),(x,arch(x)+.223,s*1.09)],pick(stones),'Stone')
            face([(x,arch(x),-1.07),(b,arch(b),-1.07),(b,arch(b),1.07),(x,arch(x),1.07)],c,'Stone')
            box(x+.25,deck(x+.25)+.045,0,.51,.147,2.32,c,'Stone',atan2(deck(b)-deck(x),.5))
        for s in (-1,1):
            stone(s*3.67,.208,0,.858,.416,2.34)
            for x in range(-4,5):
                stone(x,deck(x)+.465,s,.168,.896,.17)
                oval(x,deck(x)+.973,s,.122,.115,.122,gray,'Stone')
                if x<4:
                    for h in [.32,.77]:pole((x,deck(x)+h,s),(x+1,deck(x+1)+h,s),.065,gray,'Stone')
    elif i==59:
        for j in range(23):box((j-11)*.26,.433,0,.252,.108,1.68,pick(brown))
        for s in (-1,1):
            box(0,.33,s*.628,6,.167,.173,post)
            for x in [-2.84,-1.42,0,1.42,2.84]:
                pole((x,0,s*.789),(x,1.33,s*.789),.072,wood)
                for y in [1.12,1.17,1.22]:hoop(x,s*.789,y,.085,rope)
            pole((-2.96,1.163,s*.789),(2.96,1.163,s*.789),.064,ochre)
            box(s*2.941,.271,0,.63,.104,1.59,wood,rot=-s*.51)
    else:
        house(0,-1.27,5,2.34,2.42,60)
        for s in (-1,1):
            table(s*1.61,-1.27,.44,1.75,.41,.145)
            for z in [.26,1.62,2.74]:
                pole((s*1.31,-.23,z),(s*1.31,.78,z),.103,post)
                for y in [.56,.61,.66]:hoop(s*1.31,z,y,.118,rope)
        for j in range(8):box(0,.101,.21+j*.281,2.63,.151,.273,pick(brown))
        for j in range(3):stone(0,.034-j*.118,2.396+.276*j,2.27,.176,.282)
        lamp(-2.223,2.11,-.097,.84)

def person(i):
    from trades import actor
    # Fit the shared tunic to each working pose before adding the tool.
    arms=[
      [(-.32,1.15,.29,-.21,1.27,.44),(.31,1.07,.24,.055,.87,.56)],
      [(-.26,1.24,.34,-.21,1.15,.63),(.25,1.16,.33,.15,.97,.56)],
      [(-.34,1.26,.24,-.084,1.486,.217),(.45,1.29,.21,.376,1.486,.217)],
      [(-.38,1.12,.24,-.22,.98,.478),(.32,1.31,.28,.189,1.36,.546)],
      [(-.37,1.06,.16,-.32,.81,.26),(.369,1.19,.25,.23,1.302,.48)],
      [(-.331,1.07,.18,-.21,1.06,.442),(.392,1.073,.164,.375,.827,.248)]
    ][i-62]
    dy=['886341','496979','60898a','456362','905034','6c6444'][i-62]
    actor(21 if i in (62,64,65) else 20 if i==63 else 19,(dy,'373c40',.09 if i!=63 else .015,arms))
    if i==62:
        pole((-.312,1.424,.394),(.55,.124,.784),.032,ochre)
        pole((.536,.142,.777),(.55,.084,1.04),.038,steel,'Iron')
        box(.55,.061,1.006,.247,.067,.153,steel,'Iron')
    elif i==63:
        oval(0,1.69,-.132,.119,.122,.098,'292025','鬃')
        for ps,*_ in L.batches.values():
            for p in ps:
                if p[:,1].mean()<.63:continue
                a=np.clip((p[:,1]-.7)*5,0,1)*1.31
                h,z=p[:,1]-.786,p[:,2].copy()
                p[:,1]=.786+h*np.cos(a)-z*np.sin(a)
                p[:,2]=z*np.cos(a)+h*np.sin(a)
        for x,z in [(-.21,.515),(.15,.32)]:
            tuft(x,.174,z,.353,14)
            pole((x,.048,z),(x,.217,z),.023,'b29a4d','Grass')
        for ps,*_ in L.batches.values():
            for p in ps:p*=.936
    elif i==64:
        pole((-.22,1.49,.21),(.611,1.49,.21),.024,ochre)
        for j in range(7):oval(j*.066,1.504,.226,.01,.008,.008,coal)
        for ps,*_ in L.batches.values():
            for p in ps:
                p*=.748
                if p[:,1].mean()>1.1:p[:,[0,2]]*=1.08
    elif i==65:
        cord([(.21,1.357,.543),(-.22,.98,.478),(-.53,.042,.76)],.013)
        for j in range(5):cord([(.17+.16*cos(t*pi/10),1.136+.22*sin(t*pi/10),.557+j*.023) for t in range(21)],.01)
        turn(-.286,-.117,[(.552,.105),(.754,.166),(.87,.094),(.929,.101),(.928,.073),(.83,.062)],ochre)
        for j in range(6):hoop(-.286,-.117,.586+j*.046,.122+min(j,6-j)*.013,wood)
    elif i==66:
        for s in (-1,1):
            z=s*.973
            pole((.222,1.402,0),(.222,1.215,z),.031,ochre)
            for a in [-1,1]:
                for b in [-1,1]:pole((.222,1.214,z),(.222+.199*a,.491,z+.204*b),.011,rope)
            tub(.222,.189,z,.287,.315)
            for j in range(10):
                a=j*2.39
                tuft(.222+.173*cos(a),.455,z+.173*sin(a),.205,6)
    else:
        for j in range(18):
            x=u(-.235,.235);z=u(-.389,-.228)
            pole((x,.58,z),(x+.09,u(1.46,1.838),z+.066),.048,pick(brown),s=.029)
        for y in [.728,1.22]:cord([(.328*sin(j*pi/8),y,-.285+.172*cos(j*pi/8)) for j in range(17)],.02)
        for s in [-1,1]:cord([(s*.18,1,-.289),(s*.197,1.4,.046),(s*.155,1.225,.224),(s*.23,.915,-.19)],.026)
        pole((.36,.91,.208),(.434,.478,.428),.029,wood)
        box(.434,.492,.514,.074,.18,.263,steel,'Iron')
        box(.434,.486,.638,.03,.229,.053,'919293','Iron')

def animal(i):
    if i in (68,72):
        cow=i==68;c,d=('514742','342f2b') if cow else ('b87434','924822')
        def fur(x,y,z,a,b,e,col=c):oval(x,y,z,a,b,e,col,'Fur',13)
        fur(0,1.017,0,.441,.438,.934)
        fur(0,1.067,-.578,.404,.389,.484)
        fur(0,1.083,.579,.41,.416,.479)
        for s in (-1,1):
            for f in [-1,1]:
                z=f*.633+s*.056;x=s*.269
                p=(x,.895,z);q=(x,.484,z-(.117 if f<0 else .03));r=(x,.138,z+.013)
                fur(x,.911,z,.165,.357,.251)
                pole(p,q,.144,c,'Fur',.091,10)
                fur(*q,.099,.108,.107,d)
                pole(q,r,.085,d,'Fur',.061,10)
                if cow:
                    for m in (-1,1):fur(x+.049*m,.072,z+.04,.048,.077,.131,'292423')
                else:fur(x,.094,z+.104,.114,.094,.186,'e4bc81')
        if cow:
            pole((0,1.11,.659),(0,1.021,1.271),.374,c,'Fur',.26)
            fur(0,.934,1.29,.287,.362,.312)
            fur(0,.715,1.498,.231,.158,.244,d)
            fur(0,.719,1.642,.215,.124,.149,'736762')
            for s in [-1,1]:
                horn=[(.2,1.155,1.22),(.444,1.236,1.18),(.629,1.273,1.011),(.732,1.411,.856),(.699,1.565,.762)]
                for j,((x,y,z),(a,b,e)) in enumerate(zip(horn,horn[1:])):
                    pole((s*x,y,z),(s*a,b,e),.112-.024*j,'b6a987' if j<2 else '4b4236','Fur',.103-.025*j)
                fur(s*.344,1.052,1.212,.189,.067,.108,d)
                fur(s*.207,1.049,1.484,.044,.036,.039,'140e09')
                fur(s*.118,.738,1.762,.047,.027,.027,coal)
            cord([(0,1.259,-.906),(.082,.934,-1.095),(.21,.396,-1.122)],.036,d,'Fur')
            fur(.213,.363,-1.121,.064,.159,.059,d)
        else:
            pole((0,1.105,.671),(0,1.674,.93),.401,c,'Fur',.256)
            fur(0,1.683,.998,.368,.374,.39)
            fur(0,1.132,.881,.28,.35,.184,'efd6a4')
            fur(0,1.537,1.328,.227,.162,.291,'efcc97')
            fur(0,1.595,1.584,.13,.083,.086,'271c15')
            for s in [-1,1]:
                pole((s*.223,1.864,.893),(s*.31,2.284,.965),.179,d,'Fur',.018)
                fur(s*.165,1.742,1.326,.048,.053,.041,'1a120c')
            cord([(.117*sin(t),1.558-.381*cos(t),-.949-.355*sin(t)) for t in np.arange(0,4.87,.29)],.109,c,'Fur')
            fur(-.11,1.57,-.61,.12,.13,.127,'f5d69c')
            for ps,*_ in L.batches.values():
                for p in ps:p*=A([.351,.362,.289])
        return
    hen=i==69;goose=i==71
    c,d=[('a35526','254347'),('dccf9f','356353'),('f4ead1','efe1bf')][i-69]
    def plum(x,y,z,a,b,e,col=c):oval(x,y,z,a,b,e,col,'Feather')
    plum(0,.275,0,.156,.159,.293)
    for s in (-1,1):
        plum(.115*s,.289,-.041,.071,.103,.219,'84532e' if hen else 'b4966d' if not goose else 'e4d6be')
        pole((.069*s,.201,0),(.069*s,.025,-.025),.018,ochre)
        for j in range(-1,2):pole((.069*s,.025,-.025),(.069*s+.043*j,.013,.105),.012,ochre)
        if not hen:plum(.069*s,.019,.042,.059,.02,.088,'dc8125')
    for j in range(-2,3):
        cord([(.032*j,.327+t*(.637 if hen else .24)-t*t*(.431 if hen else .057),-.151-t*.271) for t in np.arange(0,1,.125)],.026,d if hen else c,'Feather')
    y=.797 if goose else .528 if hen else .47
    cord([(0,.333,.132),(0,.421,.217),(0,y-.103,.195),(0,y,.263)],.073,d if not hen else c,'Feather')
    plum(0,y,.276,.104,.12,.122,d if not hen else c)
    pole((0,y-.021,.351),(0,y-.043,.499 if not hen else .45),.049,'df8426','Painted',.007 if hen else .028)
    if not hen:plum(0,y-.041,.441,.077,.026,.084,'e89228')
    if goose:plum(0,y+.031,.383,.061,.071,.048,'e89228')
    for s in [-1,1]:plum(s*.088,y+.015,.337,.021,.022,.021,'150e06')
    if hen:
        for j in range(4):plum(0,y+.106,.216+j*.04,.033,.065,.028,'bd2b1d')
        plum(0,y-.104,.362,.039,.061,.033,'b52b1d')
    for ps,*_ in L.batches.values():
        for p in ps:p*=.672 if hen else .746 if not goose else 1

if __name__=='__main__':export()
