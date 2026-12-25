"""Qingxi valley. Y is up, south is +Z. One batch per surface family."""
import json, random, struct, gzip, math
from math import sin, cos, pi, sqrt, hypot
from pathlib import Path
from functools import lru_cache
import numpy as np
from scipy.spatial import ConvexHull
A=np.array
up=A([0.,1.,0.])
rng=random.Random(921421)
r=rng.uniform
pick=rng.choice
tau=pi*2
def ring(a):return A([cos(a),0,sin(a)])
def sat(x):return min(1.,max(0.,x))
def sm(a,b,x):
    u=sat((x-a)/(b-a))
    return u*u*(3-2*u)
@lru_cache(None)
def c(s):return A(list(bytes.fromhex(s)),float)
def mix(a,b,x):return a+(b-a)*x
def norm(p):
    return p/np.maximum(np.linalg.norm(p,axis=-1,keepdims=True),1.e-10)
batches={}
dye={'Loam':'83ae46','Karst':'8d9496','Canopy':'479445','Meadow':'87b641','Brook':'3ca5b2','Grain':'ddbd51','Mud':'b59159','Wood':'82523a','Roof':'364957','Bloom':'fb9cb2','Bamboo':'6eac3b'}
def add(name,p,f,col,uv=None):
    v=A(p,dtype=float).reshape(-1,3)
    b=batches.setdefault(name,[[],[],[],[],0])
    b[0].append(v)
    b[1].append(np.asarray(f).reshape(-1,3)+b[4])
    b[2].append(np.broadcast_to(col,v.shape))
    if uv is not None:b[3].append(A(uv).reshape(-1,2))
    b[4]+=len(v)
@lru_cache(None)
def faces(n,m,close=True):
    a=np.arange((n-1)*m).reshape(-1,m)
    b=np.roll(a,-1,axis=1)
    if not close:a,b=a[:,:-1],b[:,:-1]
    return np.stack([a,a+m,b,b,a+m,b+m],axis=-1).reshape(-1,3)
def wrap(name,t,colors,close=True):
    p=A(t)
    add(name,p,faces(*p.shape[:2],close),A(colors).reshape(-1,3))
def stick(a,b,w,v,col,name='Wood',n=5):
    axis=norm(b-a)
    u=norm(np.cross(axis,[1,0,0] if abs(axis[0])<.9 else [0,0,1]))
    z=np.cross(u,axis)
    t=np.arange(n)[:,None]*tau/n
    disk=u*np.cos(t)+z*np.sin(t)
    wrap(name,[a+w*disk,b+v*disk],col)
def poly(n):
    j=np.arange(n)
    v=(j+.5)*2/n-1
    d=np.sqrt(1-v*v)
    p=np.stack([np.cos(j*2.39996)*d,v,np.sin(j*2.39996)*d],axis=-1)
    f=ConvexHull(p).simplices.copy()
    a,b,e=p[f].transpose(1,0,2)
    flip=(a*np.cross(b-a,e-a)).sum(axis=1)<0
    f[flip]=f[flip,::-1]
    return p,f
templates={n:poly(n) for n in (9,13,20,30)}
def clump(o,radii,col,name='Canopy',n=13):
    p,f=templates[n]
    d=p*np.asarray([r(.88,1.14) for i in range(n)])[:,None]
    t=r(0,tau)
    v=d@A([[cos(t),0,sin(t)],[0,1,0],[-sin(t),0,cos(t)]])
    if name=='Karst':v[:,1]=np.sign(v[:,1])*abs(v[:,1])**.51
    shade=(.865+.28*v[:,1]+.067*v[:,0]) if name=='Canopy' else (.83+.22*v[:,1])
    add(name,o+radii*v,f,col*shade[:,None])

# The river, shore ribbons, terraces, road and bridge all use this same centerline.
def bend(z):return 3.75*sin(.229*z+1.57)+1.57*sin(.108*z+.07)+.27*sin(z*.49+.45)
def half(z):return 1.21+.28*cos(z*.31)+.17*sin(z*.68)+.17*cos(z*.15)
def edge(z,s):return bend(z)+s*(half(z)+.052*sin(z*1.72+s)+.04*sin(3.21*z+s))
def gap(x,z):return abs(x-bend(z))-half(z)
def wave(x,z):
    return .46*sin(x*.335+sin(.62*z))+.26*cos(z*.42-x*.29)+.17*sin(1.47*z+x*.75)+.11*sin(z*2.13-x*1.81)
def field(x,z):
    return sm(-11,-9,x)*sm(.4,-1,x)*sm(-5,-3,z)*sm(11,8,z)
def hill(x,z):
    return (3.4*sm(7,24,abs(x))*(.9+.43*cos(z*.22)+.38*sin(x*.47+.23*z))+
        1.46*sm(8,18,z)*(.84+.76*cos(x*.27+.44))+
        .64*sm(3,10,abs(x))*sin(z*.33+1.1)**2)
def land(x,z):
    g=gap(x,z)
    t=wave(x,z)
    a=.34+.17*t+.1*sin(.36*x+.25*z)+hill(x,z)
    a=mix(a,.36+.025*t,field(x,z))
    return -.122+.235*sm(-.33,.16,g)+sm(.06,1.46,g)*max(.04,a-.12)
def loc(x,z,dy=0):return A([x,land(x,z)+dy,z])
def ground():
    zz=np.r_[-123,-92,-74,-61,-52,-44,-38,-34,-31,np.arange(-29,32,.32),33,36,43,53,70,95,120]
    line=np.r_[0,.12,.27,.46,.74,1.09,np.arange(1.5,15,.47),np.arange(15,26,.86),29,33,40,52,68,95,130]
    rows=[];colors=[];water=[];wc=[];uv=[]
    for z in zz:
        a,b=edge(z,-1),edge(z,1)
        row=[];cc=[]
        for x in np.r_[a-line[::-1],bend(z),b+line]:
            y=land(x,z)
            t=wave(x,z);g=gap(x,z)
            grass=mix(c('51923f'),c('a6c85b'),sat(.45+.46*t+.21*cos(.55*x-.35*z)))
            grass=mix(grass,c('2f793d'),.35*sm(.2,3,y))
            soil=mix(c('9d865a'),c('d5bd85'),.56+t*.36)
            bank=mix(soil,c('f8e6bf'),.58*sm(.24,-.02,g))
            color=mix(bank,grass,sm(.08,.38,g+.23*t+.084*sin(z*3.1+x*1.8)))
            row.append([x,y,z]);cc.append(color)
        rows.append(row);colors.append(cc)
        wr=[];cr=[]
        for f in [0,.064,.16,.31,.52,.7,.87,.94,1]:
            x=mix(a-.4,b+.4,f)
            wr.append([x,0,z]);uv.append([f,z*.11])
            cr.append(mix(c('84ceb7'),c('0b7292'),sm(.1,.45,min(f,1-f)))*(.955+.086*wave(x,z)))
        water.append(wr);wc.append(cr)
    wrap('Loam',rows,colors,False)
    add('Brook',water,faces(len(zz),9,False),A(wc).reshape(-1,3),uv)

# Limestone spires. Continuous fluted walls, smaller buttresses and exposed ledges.
peaks=[(-13.1,-8.6,6.35,5.6,16.3,-1.13),(12.52,-2.5,5.65,5.1,12.7,-.46),(3.8,-23.9,6.74,5.14,16.55,1.35)]
def mountain(x,z,rx,rz,H,lean,seed,back=False):
    n=21 if back else 54
    k=9 if back else 25
    a0=seed*1.745
    def surf(a,t):
        groove=sin(7*a+a0+.82*t)+.64*cos(13*a-.22+1.67*t)+.37*sin(21*a-t*1.95+a0)
        spine=.11*sin(3*a+a0+t*.92)+.056*cos(4*a-1.6*t)
        r0=np.interp(t,[0,.09,.18,.35,.55,.72,.84,.945,1],[1.13,1.055,.964,.882,.83,.76,.675,.518,.03])
        ledge=.036*sin(18*t+sin(2*a)*1.7+a0)*sin(2.2*a+t+a0)
        radius=r0*(1+spine+.062*groove+ledge)
        jag=(.038*sin(3*a+a0+t*5)+.015*sin(9*a+seed))*sin(pi*t)
        y=H*(t+jag)-.7
        return A([x+lean*t+radius*rx*cos(a),y,z+radius*rz*sin(a)+t*t*.29]),groove
    rows=[];colors=[]
    for j in range(k):
        t=j/(k-1)
        ps=[];cols=[]
        for i in range(n):
            a=i*tau/n
            p,groove=surf(a,t)
            value=.59+.19*groove+.13*sin(21*t+.91*groove)+r(-.07,.07)
            col=mix(c('455466'),c('bbb7a7'),sat(value))
            moss=sm(.62,.95,t+.13*sin(3*a+seed)+.062*groove)
            col=mix(col,c('48663c'),moss)
            col*=.67+.34*sm(0,.35,t)
            if back:col=mix(col,c('286560'),.51+.43*sm(.36,.79,t+.08*sin(4*a)))
            ps.append(p);cols.append(col)
        rows.append(ps);colors.append(cols)
    wrap('Karst',rows,colors)
    # Cover the summit. Separate radial bands break the regular silhouette.
    for j in range(0 if back else 94):
        a=j*2.4
        t=r(.73,.995)
        p,_=surf(a,t)
        size=r(.11,.246)*rx
        foliage(p,size,shade=.93+.21*(t-.8),detail=not back)
    if back:return
    for j in range(60):
        a=r(0,tau)
        t=r(.285,.78)
        p,v=surf(a,t)
        if v>-.39 or sin(a*4+seed+t*3)<-.2 or t<.61:continue
        for i in range(4):
            q,_=surf(a+r(-.06,.06),t+r(-.061,.061))
            foliage(q,r(.32,.76),.89)
    # Tapering hanging foliage follows actual rock samples, not flat ledges.
    for j in range(14):
        az=j*tau/14+.124
        span=.12+.31*(.5+.5*sin(j*4.52+seed))
        for k in range(10):
            t=.818-span*.1*k
            a=az+.036*sin(k*.76+seed)+.025*k
            q,_=surf(a,t)
            foliage(q,rx*.126*(1-k*.082),.92,False)
    for j in range(6):
        a=j*1.044+seed
        p,g=surf(a,.28)
        small=rx*r(.215,.38)
        h=H*r(.23,.59)
        block=A([p[0],h*.45,p[2]])
        clump(block,[small,h*.59,small*.84],c('90928c'),"Karst",20)
        for t in range(6):
            foliage(block+up*h*.43+ring(t)*small*.51,small*r(.33,.56),.86)
    for j in range(45):
        p,v=surf(j*2.4,r(0,.16))
        q=loc(p[0],p[2])
        if gap(q[0],q[2])<.28:continue
        if j%2:rock(q,r(.44,1.35))
        else:tree(q,r(1.23,3.8))

greens=['28794b','277143','2e8142','3d8b42','519738','539f3e','6eaa3a','388142','447f32']
def foliage(o,size,shade=1,detail=True,color=None):
    col=(c(pick(greens)) if color is None else color)*shade
    clump(o,[size,size*r(.78,1.09),size*r(.82,1.1)],col,n=20 if detail else 9)
    if detail:
        for i in range(3):
            s=size*r(.41,.69)
            clump(o+ring(2.4*i+o[2])*(size*.7)+up*size*r(-.34,.5),[s,s*.96,s],
                col*r(.86,1.16),n=9)
def rock(o,s):
    clump(o+up*s*.19,[s,.77*s,s*r(.64,1.04)],c(pick(['888f8c','989988','666f72','a0a092'])),'Karst',13)
def tree(o,h):
    t=ring(r(0,6))*h*r(.033,.13)
    b=o+up*.59*h+t
    stick(o-.15*up,b,.041*h,.021*h,c('584437'))
    ac=c(pick(greens))*r(.87,1.11)
    for j in range(3):
        q=b+ring(j*2.4+b[1])*h*r(.152,.246)+up*h*r(-.1,.13)
        stick(o+.32*h*up+t*.47,q,.022*h,.008*h,c('6e5041'),n=4)
        foliage(q,h*r(.153,.242),.87,False,ac)
    foliage(b+up*h*.234,h*r(.235,.368),1.1,h>1.82,ac)

def panel(name,o,u,v,col):
    add(name,[o,o+u,o+u+v,o+v],[[0,1,2],[0,2,3]],col)
def house(x,z,a,s):
    o=loc(x,z)
    u=ring(a)*s;v=ring(a+pi/2)*s
    def at(i,j,k):return o+i*u+j*v+up*k*s
    for side in (-1,1):
        panel('Lime',at(-1,side*.67,-.18),2*u,1.26*s*up,c('f5e4bd'))
        panel('Lime',at(side,-.67,-.18),v*1.34,1.26*s*up,c('dfcfb3'))
        for i in [-.96,-.3,.3,.96]:
            stick(at(i,side*.70,-.06),at(i,side*.70,1.05),.046*s,.046*s,c('723a21'))
        for i in [-.79,.48]:
            panel('Wood',at(i,side*.69,.36),u*.31,up*.43*s,c('603728'))
            for t in range(3):
                panel('Lime',at(i+.043+t*.086,side*.70,.39),u*.052,up*.36*s,c('bd8552'))
        panel('Wood',at(-.25,side*.69,.02),u*.5,up*s*.84,c('763a23'))
        for j in [-.86,.86]:
            stick(at(j,side*.86,.03),at(j,side*.86,1.035),.029,.026,c('73402b'))
        # Swept eaves and hip roof with warm timber beneath the ridge.
        prev=None
        for t in np.linspace(0,1,6):
            now=[at(i*(1.28-.39*t),side*(1-t)*.935,1.02+.61*t**1.55+.102*i**4*(1-t)) for i in np.linspace(-1,1,9)]
            if prev is not None:wrap('Roof',[prev,now] if side==1 else [now,prev],c('3b5360')*r(.88,1.08),False)
            for k in (0,-1):
                if prev is not None:stick(prev[k],now[k],.046*s,.046*s,c('374053'),'Roof')
            prev=now
        add('Roof',[at(side*1.28,-.935,1.13),at(side*1.28,.935,1.13),at(side*.89,0,1.63)],[[0,1,2]],c('35434c'))
        stick(at(-1.27,side*.931,1.03),at(1.27,side*.931,1.03),.047*s,.047*s,c('8d4526'))
    stick(at(-1.05,0,1.65),at(1.05,0,1.65),.058*s,.058*s,c('273c4c'),'Roof',7)

def path(points,width):
    from scipy.interpolate import CubicSpline
    p=CubicSpline(np.arange(len(points)),points)(np.linspace(0,len(points)-1,45))
    rows=[]
    for (x,z),(dx,dz) in zip(p,np.gradient(p,axis=0)):
        a,b=norm(A([-dz,dx]))*width*r(.88,1.1)
        rows.append([loc(x+t*a,z+t*b,.038) for t in (-1,0,1)])
    wrap('Mud',rows,c('cba56d'),False)

def homestead():
    for args in [(-5.9,-1.34,-.16,.83),(-3.87,-2.62,.09,.63),(-2.87,-.94,.18,.51),(-1.1,-1.62,-.48,.61)]:
        house(*args)
    path([(-9,-1),(-7,.16),(-4,.34),(-1.1,.42),(1.,1.16),(1.86,1.28)],.258)
    path([(5.8,1.28),(7.,1.64),(8.2,4.4),(7.7,8.4),(6.,11.5),(7.8,15.2),(10,22)],.24)
    path([(-7,.05),(-8.6,2.),(-8.26,5.),(-8.9,8.88),(-7.3,11.6),(-6.8,17.)],.18)
    plots=[[-8,-5.64,1,3.54],[-5.48,-2.76,1,3.54],[-2.58,.24,1.28,3.54],
           [-8,-4.78,3.72,5.86],[-4.59,-1.72,3.72,5.86],[-1.53,.39,3.72,5.35],
           [-8,-6.11,6,8.42],[-5.9,-3.94,6,8.42],[-3.73,-2.19,6,7.44]]
    for i,(l,h,b,e) in enumerate(plots):
        albedo=c(['88ad46','d4c54b','acb932','ebc85c','719e38','d6a440','9aaf43','e2c056','74954b'][i])
        for j,(extra,name) in enumerate([(.078,'Mud'),(0,'Grain')]):
            rows=[];colors=[]
            for z in np.linspace(b-extra,e+extra,26):
                row=[]
                for x in np.linspace(l-extra,h+extra,10):
                    row.append(loc(x,z,.043+.029*j))
                    colors.append((albedo*(1+.07*sin(8*x)+r(-.045,.045)) if j else c('906937')))
                rows.append(row)
            wrap(name,rows,colors,False)
        for z in np.arange(b+.086,e-.05,.138):
            for x in np.arange(l+.046,h-.038,.14):
                q=loc(x,z,.063);s=r(.06,.13)
                add('Grain',[q-.046*ring(0),q+s*up+.047*ring(0),q+.054*ring(0)],[[0,1,2]],albedo*r(.79,1.26))
    # Mortised footbridge. Each rail follows the same arch as the deck.
    def at(t,s):return A([3.8+2.17*t,.414+.59*(1-t*t),1.28+.58*s])
    for j in range(26):
        t=-1+2*j/26
        a,b=at(t,-1),at(t+.075,-1)
        panel('Wood',a,b-a,A([0,0,1.16]),c('af7246')*r(.88,1.14))
    for sign in (-1,1):
        for j in range(9):
            t=j/4-1
            q=at(t,sign)
            stick(q+up*.02,q+up*.52,.048,.045,c('93442c'))
            clump(q+up*.549,[.07,.062,.07],c('dfab56'),'Wood',9)
            if j<8:
                for h in [-.056,.201,.431]:
                    stick(q+up*h,at(t+.25,sign)+up*h,.074 if h<0 else .03,.07 if h<0 else .03,c('843d27'))
            if j in (1,7,2,6):stick(q-up*1.2,q,.08,.066,c('563431'))

def thicket(x,z,h):
    for j in range(8):
        o=loc(x+r(-.53,.53),z+r(-.53,.53))
        t=ring(j*2.4)*r(.14,.66)+up*h*r(.62,1.14)
        stick(o-up*.06,o+t,.022,.009,c('76903a'),'Bamboo',4)
        for i in range(7):
            a=ring(i*2.4+j)
            q=o+t*(.45+.08*i)
            b=q+a*h*r(.07,.17)+up*r(.09,.29)
            stick(q,b,.013,.003,c('577830'),'Bamboo',3)
            for k in range(4):
                d=ring(i*2.4+j+r(-1.13,1.13))
                center=mix(q,b,.34+k*.21)
                add('Bamboo',[center,center+d*.26+up*.142,center+d*.5-up*.083,center+d*.22+up*.046],
                    [[0,1,2],[2,3,0]],c(pick(['63972a','80ac32','57902d','a2c83f'])))

def garden():
    for x,z,h in [(-10,6,3.8),(-9.68,6.6,4.18),(-6.9,-3.85,3.85),(6.22,7.24,2.7),(7.4,6.33,3.6),(-8.4,13.3,4.19),(-9.47,12.5,3.56),(2.18,-4.9,2.99)]:
        thicket(x,z,h)
    for x,z in [(-9,3),(-7,-3.65),(.53,-2.54),(-5,10),(-11,11),(5.5,10),(10.3,6.12),(14,12),(-7.7,-16),(-9.44,-17),(6,-12),(-15,19),(11,19),(-2,26),(14,26)]:
        for j in range(8):
            a=x+r(-2,2);b=z+r(-1.7,1.7)
            if gap(a,b)<.3 or (-8<a<.5 and .1<b<8.6):continue
            q=loc(a,b)
            if j<4:tree(q,r(1.32,3.16))
            else:foliage(q+up*.37,r(.28,.92),.94,True)
    for j in range(13):
        t=-4.1+j*.31
        if j<5 or j>9:stick(loc(t,.778),loc(t,.778,.283),.027,.023,c('aa7048'))
    for start,end in [(-4.1,-2.86),(-1,-.38)]:
        for dy in [.095,.225]:stick(loc(start,.778,dy),loc(end,.778,dy),.017,.017,c('8d522c'))
    for i in range(212):
        x,z=r(-34,34),r(-40,38)
        if abs(x)<14 and -17<z<20 or gap(x,z)<.7:continue
        tree(loc(x,z),r(1.5,4.16))
    for j in range(117):
        z=r(-20,25)
        s=pick([-1,1])
        q=loc(edge(z,s)+r(.13,.74)*s,z)
        if abs(z-1.28)<1.02:continue
        if j%4==0:rock(q,r(.067,.38))
        if j%10==0:foliage(q+.17*up,r(.16,.42))
    for j in range(14):
        z=r(3,19)
        s=pick([-1,1])
        for k in range(19):
            v=z+r(-.55,.55)
            x=edge(v,s)-s*r(.35,.68)
            q=A([x,.014,v])
            clump(q,[.11,.013,.089],c(pick(['639e40','40783a','88b149'])),'Meadow',9)
            if k%8==0:clump(q+up*.058,[.062,.066,.059],c('ff91bd'),'Bloom',9)
    for i in range(8):
        x,z=pick([(-5,12),(3.8,12),(7.7,14),(-8,8.75),(6.7,3.8)])
        for k in range(20):
            q=loc(x+r(-1,1),z+r(-.52,.52))
            stick(q,q+up*.18,.015,.013,c('81ae45'),'Meadow',3)
            clump(q+up*.185,[.078,.092,.078],c('ffa2c7' if i%2 else 'fff2b0'),'Bloom',9)
    for j in range(590):
        x=r(-15,16);z=r(-10,25)
        if gap(x,z)<.37 or (-8.9<x<1 and -3.1<z<8.5) or abs(x-7.5)<.44:continue
        for t in range(5):
            p=loc(x+r(-.39,.39),z+r(-.38,.38))
            a=ring(r(0,6))
            col=c(pick(['639832','b2cc4c','799c37','8ab536']))
            add('Meadow',[p-.055*a,p+.048*a,p+.11*a+up*r(.078,.209)],[[0,1,2]],col*VGRASS)
            if j%8==0:
                q=p+up*r(.08,.27)
                clump(q,[.052,.049,.048],c('ffa1ab' if j%3 else 'ffe687'),'Bloom',9)
    for x,z in [(-12,10),(-5.7,13),(10.35,9.3),(-10.2,-4),(5,13),(10.89,6.04),(-5.21,17)]:
        for j in range(6):rock(loc(x+r(-1.,1.),z+r(-1.,1.)),r(.13,.86))
VGRASS=A([[.57],[.82],[1.19]])

def export(asset_id="SCENE-001",credit=None):
    data=bytearray()
    g=dict(asset=dict(version='2.0',generator='Qingxi valley'),scene=0,
        scenes=[dict(nodes=[])],nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[])
    def put(v,kind,typ,**kw):
        idx=len(g['accessors'])
        g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=v.nbytes))
        g['accessors'].append(dict(bufferView=idx,componentType=typ,count=len(v),type=kind,**kw))
        data.extend(v.tobytes());data.extend(bytes(-len(data)%4))
        return idx
    if credit:g["asset"]["copyright"]=credit
    total=0
    for i,(name,(ps,fs,cs,uv,n)) in enumerate(batches.items()):
        p=(np.round(np.concatenate(ps)*512)/512).astype('<f4')
        f=np.concatenate(fs)
        a,b,d=p[f].transpose(1,0,2)
        fn=np.cross(b-a,d-a)
        valid=np.linalg.norm(fn,axis=1)>1.e-9
        f,fn=f[valid],fn[valid]
        normals=np.zeros_like(p)
        for k in range(3):np.add.at(normals,f[:,k],fn)
        normals[np.linalg.norm(normals,axis=1)<1e-10]=up
        normals=np.round(norm(normals)*2048)/2048
        color=(np.clip(np.concatenate(cs)/255,0,1)+.055)/1.055
        rgba=np.column_stack([np.rint(color**2.4*255),np.full(n,255)]).astype('u1')
        base=((c(dye[name])/255+.055)/1.055)**2.4 if name in dye else [-1]*3
        attrs=dict(POSITION=put(p,'VEC3',5126,min=p.min(0).tolist(),max=p.max(0).tolist()),
            NORMAL=put(normals.astype('<f4'),'VEC3',5126),
            COLOR_0=put(rgba,'VEC4',5121,normalized=True),
            _DYE=put(np.broadcast_to(base,p.shape).astype('<f4'),'VEC3',5126))
        if uv:attrs['TEXCOORD_0']=put(np.concatenate(uv).astype('<f4'),'VEC2',5126)
        indices=put(f.ravel().astype('<u2' if n<65535 else '<u4'),'SCALAR',5123 if n<65535 else 5125)
        g['scenes'][0]['nodes'].append(i)
        g['nodes'].append(dict(name=name,mesh=i))
        g['meshes'].append(dict(primitives=[dict(attributes=attrs,indices=indices,material=i)]))
        g['materials'].append(dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(
            metallicFactor=0,roughnessFactor=.48 if name=='Brook' else .96)))
        total+=len(f)
        print(name,n,len(f))
    g['buffers']=[dict(byteLength=len(data))]
    js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
    raw=struct.pack('<4s3I4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
    Path('assets').mkdir(exist_ok=True)
    Path("assets/"+asset_id+".glb").write_bytes(raw)
    print(total,'triangles',len(raw),'bytes',len(gzip.compress(raw)),'gzip')

if __name__=='__main__':
    ground()
    for i,p in enumerate(peaks):mountain(*p,i)
    for i in range(24):
        x,z=ring(tau*i/24)[[0,2]]*r(44,68)
        mountain(x,z,r(6,13),r(7,15),r(8,17),r(-3,3),i,True)
    rng.seed(86227)
    homestead()
    garden()
    export()
