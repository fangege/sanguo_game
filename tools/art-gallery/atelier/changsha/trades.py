"""Street trades and river traffic. Origins under the actor or at the waterline.
Run after houses.py, or independently against its existing twelve cards."""
from houses import (L,A,box,turn,pole,slab,face,sign,roof,lamp,crate,urn,steps,
                    dark,wood,tint,post,ochre,terra,paper,gray,gold,red,coal,
                    ivory,rnd,pick,pi,cos,sin,Path,json)
steel='44484a'; teal='266562'; linen='dfcaa0'; rope='c29755'; charcoal='302920'
L.dye.update(Iron='494d51',Silk='2b7167')
def oval(x,y,z,w,h,d,c,k='Painted',n=10):
    t=[]
    for j in range(7):
        a=(j/6-.5)*pi
        t.append([(x+w*cos(a)*sin(i*2*pi/n),y+h*sin(a),z+d*cos(a)*cos(i*2*pi/n)) for i in range(n)])
    # Circumferential then upward tangent.
    L.add(k,t,L.faces(7,n)[:,::-1],tint(c,1))
def cord(points,r=.016,c=rope,k='Wood'):
    for a,b in zip(points,points[1:]):pole(a,b,r,c,k,n=6)
def sack(x,y,z,s=1):
    oval(x,y+.205*s,z,.48*s,.242*s,.31*s,pick(['c3a265','d8b777','ceb077']),'Cloth')
    for t in [-.24,.24]:
        cord([(x+t*s,y+(.21+.22*sin(j*pi/8))*s,z+.284*cos(j*pi/8)*s) for j in range(9)],.012*s,'826338')
    pole((x+.38*s,y+.21*s,z),(x+.516*s,y+.29*s,z),.044*s,'af884a','Cloth',.09*s)
def table(x,z,w,d,h,y=0):
    for i in (-1,1):
        for j in (-1,1):box(x+i*(w/2-.09),y+h/2,z+j*(d/2-.07),.077,h,.077,post)
        box(x,y+h-.12,z+i*(d/2-.076),w,.127,.068,wood)
    for j in range(3):box(x,y+h-.035,z+(j-1)*d/3,w,.08,d/3-.009,['965637','a4603a','915032'][j])
def bowl(x,y,z,r=.14):
    turn(x,z,[(y,.51*r),(y+.15*r,.64*r),(y+.73*r,r),(y+.75*r,.86*r),(y+.22*r,.53*r),(y+.22*r,0)],'c7ddd4','Painted')
    turn(x,z,[(y+.54*r,.89*r),(y+.63*r,.96*r)],'415e6c','Painted')
def steam(x,y,z,n):
    for j in range(n):
        t=y+.193*j
        turn(x,z,[(t,.34),(t+.19,.34),(t+.19,.30),(t+.125,.30),(t+.125,0)],'ce9651')
        for h in [.024,.147]:turn(x,z,[(t+h,.345),(t+h+.022,.345)],'94613b')
    for j in range(7):
        a=j*pi/3;r=.199 if j else 0
        oval(x+r*cos(a),t+.18,z+r*sin(a),.091,.077,.093,'fff0c8',n=7)
def shop(kind):
    w=8.2
    slab(0,-.18,w,5.46,.18)
    steps(0,2.50,.18,2.26,1)
    # Open hall, rear wall and deep shelving instead of a painted facade.
    box(0,1.78,-2.72,w,3.3,.16,'ac937b','Plaster')
    for s in [-1,1]:
        box(s*3.96,1.74,-.87,.17,3.22,3.94,paper,'Plaster')
        face([(s*3.96,3.23,-3.22),(s*3.96,4.82,-.67),(s*3.96,3.23,1.88)],paper,'Plaster')
        for z in [-2.7,-.72,1.05,1.98]:
            pole((s*3.93,.19,z),(s*3.93,3.38,z),.119,post)
        for h in [.43,2.75,3.17]:box(s*3.985,h,-.5,.19,.15,4.74,wood)
        for j in range(7):box(s*4.072,1.63,-1.62+j*.285,.042,1.32,.248,'734d37')
        for j in [-1.12,-.84,-.56]:box(s*4.102,1.65,j,.047,.92,.19,'362925')
    for x in [-2.64,0,2.64]:
        for j in range(10):box(x+(j-4.5)*.257,1.52,-2.62,.243,2.72,.062,pick(['563624','653e28','593624']))
        for h in [.269,1.35,2.79]:box(x,h,-2.561,2.57,.097,.083,post)
    for x in [-3.88,-1.32,1.32,3.88]:
        for z in [-2.68,1.96]:
            box(x,.34,z,.37,.31,.37,gray,'Stone')
            pole((x,.4,z),(x,3.25,z),.123,post,n=10)
            for j in range(3):box(x,2.88+j*.14,z,.32+.24*j,.135,.35+.21*j,terra if j==1 else wood)
        box(x,3.18,-.58,.17,.23,6.12,wood)
    for z in [-2.73,1.95]:
        for y in (2.86,3.16):box(0,y,z,w,.16,.17,wood)
    roof(0,3.28,-.63,8.85,6.39,1.45,kind!=14)
    sign({13:'湘味飯莊',14:'釘鐵鋪',15:'濟生藥堂'}[kind],0,2.87,2.35,.49)
    for x in [-3.46,3.46]:
        if kind!=14:lamp(x,2.96,2.32,1.02)
    if kind==13:
        for x in [-2.55,2.55]:
            for z in [.84,-1.28]:
                table(x,z,1.68,.78,.79,.18)
                for s in [-1,1]:
                    table(x,z+s*.687,1.37,.277,.392,.18)
                    bowl(x+s*.424,.98,z+s*.12)
                    pole((x+s*.22,1,z-.18),(x+s*.27,1,z+.13),.017,ochre)
                urn(x,.983,z,.108,'63746b')
        for s in [-1,1]:
            for j in range(3):urn(s*.69,.18,-2.08+j*.77,.32,'693729')
        # Red side drapes and projecting rice pennant.
        for j in range(8):
            x=(j-3.5)*.98
            if abs(x)<1.42:continue
            box(x,2.63,2.17,.943,.551,.045,'9c291c','Cloth')
            box(x,2.408,2.20,.95,.044,.023,gold,'Gold')
        box(-3.92,2.75,2.64,.077,.096,2.02,post)
        sign('飯',-3.92,2.03,3.46,.91,True)
        steam(3.19,.18,2.06,5)
    if kind==14:
        # Blackened clay hood through the roof, ember bed, bellows and tool rail.
        for y,w,d,h,c in [( .58,2,1.62,.8,'615655'),(1.05,2.14,1.72,.17,'393234'),(2.07,1.93,1.55,.29,'4a3e34'),(2.34,1.54,1.25,.29,'65584a'),(2.61,1.27,1.08,.27,'736257'),(4.09,.91,.86,2.85,'766356'),(5.52,1.1,1,.21,'544b46')]:
            box(-2.51,y,-.04,w,h,d,c,'Stone')
        for y in [4.53,4.83,5.14,5.36]:box(-2.51,y,-.04,.92,.031,.87,'514537','Stone')
        for s in (-1,1):box(-2.51+s*.871,1.54,-.27,.23,.95,1.31,'6a5142','Stone')
        box(-2.51,1.5,-.68,1.76,.85,.16,'281e19','Stone')
        for i in range(52):
            x=-2.51+rnd.uniform(-.645,.645);z=rnd.uniform(-.23,.67)
            L.clump(A([x,1.152,z]),A([.14,.129,.15]),L.c(pick(['ff7221','feae35','cf421b','432f24'])),'Painted')
            if i%4==0:pole((x,1.2,z),(x+.081,rnd.uniform(1.36,1.77),z),.095,'ffb122' if i%3 else 'ff6915','Painted',.006)
        for j in range(7):
            x=1.62+.31*j
            pole((x,.225,-.36),(x+.113,2.16,-.81),.04,ochre)
            box(x+.11,2.07,-.77,.25,.34,.087,'656665','Iron',.12)
        for z in [-.7,-.49]:box(2.58,1.12,z,2.17,.13,.076,wood)
        table(2.63,1.06,2.18,.85,.77,.18)
        for j in range(4):
            box(1.92+j*.48,1.04,1.1,.426,.16,.57,dark)
            for i in range(6):box(1.78+j*.48+i*.056,1.13,1.1,.034,.04,.45,'ada9a0','Iron')
        for j in range(5):box(-2.50,.277+j*.142,.765,1.92,.124,.084,'725446' if j%2 else '644a41','Stone')
        for j in range(6):box(-2.72+j*.094,.3,1.49,.074,.13,1.13,steel,'Iron')
        urn(3.12,.18,2.04,.419,'534639')
        sign('鐵',3.76,2.11,2.18,.84,True)
    if kind==15:
        for x in [-2.43,2.43]:
            box(x,1.52,-.64,2.82,2.71,.96,dark)
            for i in range(6):
                for j in range(7):
                    a=x+(i-2.5)*.453;b=.43+.373*j
                    box(a,b,-.124,.427,.346,.13,pick([wood,'905336',terra]))
                    box(a,b+.067,-.051,.193,.094,.022,ivory,'Painted')
                    box(a,b-.058,-.017,.087,.074,.07,gold,'Gold')
            table(x,1.09,2.52,.79,.94,.18)
            for j in range(5):urn(x+(j-2)*.423,1.126,1.08,.166,'abbeb0' if j%2 else '644030')
            for j in range(3):box(x,2.61,1.71+j*.186,2.31,.064,.174,teal,'Silk')
        turn(3.67,2.12,[(1.28,.062),(1.36,.18),(1.55,.217),(1.69,.105),(1.8,.162),(1.97,.146),(2.09,.049),(2.13,.052)],'daa245','Gold')
        pole((3.67,2.13,2.12),(3.67,2.94,2.12),.018,red)
        sign('藥',-3.83,1.76,2.19,.794,True)
def streetfood(drink):
    table(0,0,2.25,1.02,.918)
    for j in range(11):box((j-5)*.191,.5,.477,.18,.72,.041,wood if j%2 else terra)
    if drink:
        pole((-.41,0,-.44),(-.41,2.89,-.44),.045)
        def pt(j,r,h):return (-.41+r*sin(j*pi/12),h,-.44+r*cos(j*pi/12))
        for j in range(24):
            for r,h,a,b in [(.008,2.76,.66,2.61),(.66,2.61,1.532,2.14),(1.532,2.14,1.547,2.03)]:
                face([pt(j,r,h),pt(j,a,b),pt(j+1,a,b),pt(j+1,r,h)],'388477' if j%4<2 else 'e4d4a3','Silk')
            pole(pt(j,0,2.71),pt(j,1.55,2.14),.014,ochre)
        for j in range(3):urn(-.849+j*.41,.93,-.09,.191,['bfc9be','997045','879996'][j])
        for j in range(6):bowl(.342+(j%3)*.255,.923,(j//3)*.318-.088,.108)
        sign('香飲子',0,1.968,1.067,.32)
    else:
        for j in [-1,0,1]:steam(j*.726,.924,.025,2 if j==0 else 4)
        pole((-.99,0,-.41),(-.99,2.58,-.41),.043)
        box(-.694,2.554,-.41,.84,.062,.07,post)
        sign('蒸餅',-.645,2.094,-.391,.386,True)

def actor(i,fit=None):
    # Shoulders, elbows and wrists are fitted to each implement. +Z is forward.
    skin='bd8159';hair='30261e'
    dye=['633d2c','386471','9e603f','557070','967145'][i-18]
    leg=['343535','3d4046','474744','574840','403a3c'][i-18]
    lean=[.08,.026,.173,.10,.043][i-18]
    arms=[
      [(-.39,1.31,.1,-.38,1.59,.316),(.37,1.012,.195,.22,1.014,.496)],
      [(-.31,1.042,.105,-.258,1.24,.45),(.32,1.038,.17,.242,1.24,.45)],
      [(-.332,1.54,.166,-.31,1.68,.04),(.292,1.42,.022,.13,1.69,-.12)],
      [(-.15,1.14,.323,.064,1.16,.464),(.414,1.495,.214,.22,1.655,.42)],
      [(-.384,1.09,.124,-.507,1.368,.057),(.321,1.03,.099,.272,.847,.263)]
    ][i-18]
    if fit: dye,leg,lean,arms=fit
    for j,s in enumerate([-1,1]):
        step=s*(.159 if i not in (18,21) else .079)
        a=(s*.113,.823,0);b=(s*.146,.472,.09+step*.67);c=(s*(.237 if i in (18,21) else .146),.112,step)
        pole(a,b,.12,leg,'Cloth',.107,10)
        pole(b,c,.109,leg,'Cloth',.064,10)
        for t in [.14,.18,.22,.26]:
            v=A(c)+(A(b)-A(c))*((t-.112)/.36)
            pole(v,v+[0,.037,0],.083,'b19a77','Cloth')
        oval(c[0],.074,step+.045,.093,.076,.166,'352d29')
        oval(c[0],.029,step+.048,.094,.026,.17,'967e61')
    def part(y,w,d):return [(w*cos(a*pi/7),y,d*sin(a*pi/7)+(y-.83)*lean*1.6) for a in range(14)]
    body=[(.63,.258,.169),(.758,.236,.149),(.968,.185,.126),(1.205,.242,.153),(1.34,.235,.127),(1.404,.11,.102)]
    L.add('Cloth',[part(*q) for q in body],L.faces(len(body),14),L.c(dye))
    L.add('Silk',[part(.914,.212,.149),part(.99,.201,.143)],L.faces(2,14),L.c('392821'))
    for s in [-1,1]:
        cord([(s*.092,1.397,lean+.054),(0,1.242,lean+.153),(-s*.085,1.13,lean+.126)],.017,linen,'Cloth')
    pole((0,1.35,lean),(0,1.5,lean),.078,skin,'肤色')
    oval(0,1.566,lean,.134,.172,.137,skin,'肤色',14)
    oval(0,1.642,lean-.032,.144,.123,.14,hair,'鬃',12)
    for s in [-1,1]:
        oval(.135*s,1.56,lean,.023,.042,.026,skin,'肤色')
        oval(.053*s,1.581,lean+.126,.019,.008,.007,hair)
        pole((.031*s,1.602,lean+.128),(.083*s,1.61,lean+.113),.007,hair)
    oval(0,1.545,lean+.138,.019,.025,.023,skin,'肤色')
    oval(0,1.493,lean+.124,.031,.006,.008,'743b2c')
    if i in [21,22]:
        turn(0,lean,[(1.686,.32),(1.701,.326),(1.81,.156),(1.889,.039),(1.894,0)],'c29148','Wood',20)
        for j in range(16):
            a=pi*j/8
            pole((0,1.887,lean),(.326*cos(a),1.697,lean+.326*sin(a)),.006,'e1bc74')
    else:
        turn(0,lean,[(1.615,.139),(1.688,.15),(1.74,.117),(1.756,0)],teal if i==19 else '433c35','Silk')
        oval(0,1.752,lean-.063,.064,.053,.063,hair,'鬃')
    for s,(a,b,c,x,y,z) in zip([-1,1],arms):
        e=A([a,b,c]);w=A([x,y,z])
        pole((s*.19,1.301,lean*.8),e,.11,dye,'Cloth',.087,10)
        oval(a,b,c,.09,.092,.088,dye,'Cloth')
        stop=e+(w-e)*(.28 if i in (18,20,21) else .81)
        pole(e,stop,.088,dye,'Cloth',.091,9)
        pole(stop,stop+(w-e)*.06,.091,linen,'Cloth',.085)
        pole(stop,w,.062,skin,'肤色',.043,9)
        oval(x,y,z,.062,.07,.058,skin,'肤色')
    if fit:return
    if i==18:
        box(0,.866,.213,.376,.627,.044,'4e3025')
        pole((-.38,1.439,.254),(-.38,1.947,.464),.028,ochre)
        box(-.38,1.916,.457,.156,.143,.326,steel,'Iron')
        box(-.38,1.916,.613,.161,.141,.032,'878889','Iron')
        for s in [-1,1]:pole((.22+s*.049,1.05,.406),(s*.014,.875,.867),.016,steel,'Iron')
        box(0,.861,.873,.257,.034,.064,'ff7924','Painted')
        turn(0,.815,[(0,.207),(.487,.168),(.501,0)],wood)
        box(0,.533,.815,.45,.123,.255,steel,'Iron')
        box(0,.663,.815,.273,.184,.174,steel,'Iron')
        box(0,.781,.815,.59,.117,.235,'64696c','Iron')
        pole((-.257,.786,.815),(-.496,.795,.815),.074,steel,'Iron',.009)
    elif i==19:
        box(0,1.312,.447,.742,.047,.406,post)
        for s in [-1,1]:
            bowl(s*.165,1.342,.414,.134)
            oval(s*.165,1.439,.414,.109,.032,.109,'f5dd9f')
        face([(-.18,.957,.164),(-.187,.57,.292),(.187,.57,.292),(.18,.957,.164)],linen,'Cloth')
    elif i==20:
        oval(-.086,1.494,-.19,.363,.373,.253,'caac70','Cloth',13)
        for y in [1.328,1.598]:
            cord([(-.086+.34*cos(t*pi/8),y,-.19+.238*sin(t*pi/8)) for t in range(17)],.014,'83613e')
        pole((-.218,1.76,-.117),(-.34,1.874,-.03),.077,rope,'Cloth',.112)
    elif i==21:
        pole((-.364,-.208,.588),(.532,2.656,.324),.025,ochre)
    else:
        for s in (-1,1):
            x=s*.86
            pole((0,1.414,0),(x,1.32,.006),.028,ochre)
            for a in (-1,1):
                for b in (-1,1):pole((x,1.327,0),(x+a*.157,.57,b*.167),.009,rope)
            turn(x,0,[(.239,.186),(.572,.259),(.59,.232),(.51,.227),(.51,0)],'b88849','Wood')
            for j in range(6):
                h=.26+j*.056;r=.196+.012*j
                turn(x,0,[(h,r),(h+.013,r)],wood)
            for j in range(7):
                t=j*pi/3;r=.147 if j else 0
                oval(x+r*cos(t),.586,r*sin(t),.073,.076,.072,'ed9934' if s>0 else '87a045',n=7)

def hull(kind):
    f=kind==24
    l=3.82 if f else 5.57
    def rim(t,h):
        return (t*l,.65+.493*abs(t)**3+h, (1.34-.997*abs(t)**3)*(.75 if f else 1))
    for j in range(24):
        t=j/12-1;u=(j+1)/12-1
        x,y,w=rim(t,0);a,b,v=rim(u,0)
        face([(x,y,w),(a,b,v),(a,b,-v),(x,y,-w)],pick(['a16a42','a86e40','8f5431']))
        for s in (-1,1):
            def at(x,y,w,k):return (x,y+.14-.232*k,s*w*(1-.021*k*k))
            for k in range(5):
                face([at(x,y,w,k),at(x,y,w,k+1),at(a,b,v,k+1),at(a,b,v,k)],['603822','8a4c26','683b24','522f23','34261f'][k])
            pole(at(x,y,w,0),at(a,b,v,0),.049,ochre)
            pole(at(x,y,w,2),at(a,b,v,2),.027,'c68c51')
        face([at(x,y,w,5),at(a,b,v,5),at(a,b,-v,5),at(x,y,-w,5)],dark)
    for s in (-1,1):
        box(l*s,.699,0,.114,1.187,.57,post)
        for v in [-1,1]:pole((s*l*.795,.88,.492*v),(s*l*.795,1.278,.492*v),.065,wood)
    if f:
        for x in [-1.6,0,1.6]:
            for z in [-.84,.84]:pole((x,.68,z),(x,2.31,z),.055,wood)
            box(x,1,0,.359,.12,1.756,'99603a')
            for z in [-.59,.59]:box(x,.856,z,.125,.36,.106,wood)
        for s in [-1,1]:
            for j in range(10):
                a=j*.36-1.8
                face([(a,2.15,1.069*s),(a+.36,2.15,1.069*s),(a+.36,2.541,0),(a,2.541,0)],teal if j%2 else linen,'Silk')
                box(a+.18,2.071,1.069*s,.359,.169,.026,teal if j%2 else linen,'Silk')
        for x in [-1.6,1.6]:lamp(x,2.25,.84,.547)
        pole((-3.42,1.22,-.382),(-2.63,-.31,-1.69),.04,wood)
        return
    if kind==23:
        for j in range(3):
            for i in range(-2+j,4-j):
                for k in range(-1,2):
                    sack(i*.885,.676+j*.378+abs(i*.153)**3*.567,k*.653,.971)
        for k in [-1,1]:crate(-3.64,.8,k*.42,.86)
    else:
        mast=-.43
        pole((mast,.62,0),(mast,7.53,0),.131,post,s=.062,n=10)
        for s in [-1,1]:
            pole((mast,7.182,0),(s*4.44,1.16,0),.023,rope)
            pole((mast,6.534,0),(0,.816,1.284*s),.024,rope)
        def sail(a,b):
            return (-2.32+a*(5.2-b*.96)+.08*b,2.098+b*(4.61+.57*a),.137+.84*sin(a*pi)*sin(.28+b*2.52)+.77*a)
        for j in range(8):
            b=j/8
            for i in range(12):
                a=i/12
                face([sail(a,b),sail(a+1/12,b),sail(a+1/12,b+.125),sail(a,b+.125)],tint('dcc08c',.94+.08*sin(i+j)),'Cloth')
                pole(sail(a,b),sail(a+1/12,b),.027,wood)
        cord([sail(i/12,1) for i in range(13)],.042,post)
        face([(mast,7.49,0),(mast,7.034,0),(-2.037,7.174,.23)],red,'Cloth')
        for i in range(3):crate(1.34+i*.925,.77,-.286,.89)
    # Low bamboo stern cabin
    for j in range(8):
        def panel(a,b):return (-3.86+a*2.09,.837+.904*sin(pi*b/8),1.018*cos(pi*b/8))
        for a in range(4):
            face([panel(a/4,j),panel(a/4,j+1),panel((a+1)/4,j+1),panel((a+1)/4,j)],'967747' if j%2 else 'b28b55','Wood')
            pole(panel(a/4,j),panel(a/4,j+1),.033,dark)
def bridge():
    for s in [-1,1]:
        box(0,.682,s*.635,6,.22,.17,post)
        for j in [-2.7,-.93,.93,2.7]:
            turn(j,s*.868,[(-.86,.119),(1.337,.103),(1.347,0)],wood)
            for t in range(5):turn(j,s*.868,[(.938+t*.039,.118),(.974+t*.039,.118)],rope)
    for j in range(24):box(j*.25-2.875,.82,0,.24,.122,1.872,pick(['744531','ac774c','8d5838']))
    for s in [-1,1]:pole((s*2.7,.76,-.785),(s*.93,-.169,-.785),.069)
def wagon():
    for s in [-1,1]:
        x=s*.748
        for j in range(24):
            def rim(t,r):return (x,.58+r*sin(t*pi/12),r*cos(t*pi/12))
            pole(rim(j,.535),rim(j+1,.535),.057,wood)
            pole(rim(j,.578),rim(j+1,.578),.023,steel,'Iron')
            if j%2==0:pole(rim(j,.035),rim(j,.53),.027,ochre)
        pole((s*.46,.607,-1.161),(s*.46,1.056,2.292),.055,wood)
        for z in [-.91,.094,.938]:box(s*.6,.992,z,.071,.73,.079,wood)
        for h in [1.019,1.238]:box(s*.6,h,0,.065,.09,2.083,ochre)
    pole((-.906,.58,0),(.906,.58,0),.091,dark)
    for j in range(9):box(0,.774,-.906+.224*j,1.153,.103,.207,terra)
    for j in range(3):sack(0,.855,(j-1)*.605)
    sack(0,1.253,.134)
    box(0,.35,-.951,.119,.698,.12,post)

entries=[
 ('临街饭庄','桌凳、瓷碗、蒸笼、朱帘和挑牌',lambda:shop(13)),
 ('钉铁铺','炉膛、烟囱、铁钉样盘、农具与淬水缸',lambda:shop(14)),
 ('百眼药堂','两壁药斗、青瓷药罐、门前葫芦',lambda:shop(15)),
 ('青伞香饮摊','分色伞盖、挂牌、凉饮罐与瓷碗',lambda:streetfood(True)),
 ('蒸饼担','叠放竹蒸笼与开笼面点',lambda:streetfood(False)),
 ('执锤铁匠','左手侧扬锤、持钳夹住砧上热铁',lambda:actor(18)),
 ('托盘跑堂','双手托盘，端两碗热食',lambda:actor(19)),
 ('负粮脚夫','屈膝前倾，肩扛扎绳粮包',lambda:actor(20)),
 ('撑篙船工','斗笠、双手斜握长篙，篙端伸入水下',lambda:actor(21)),
 ('挑担货郎','竹笠、肩挑扁担与两筐时果',lambda:actor(22)),
 ('敞舱粮船','木板船身、扎绳粮包、竹篾尾舱',lambda:hull(23)),
 ('青篷客渡','遮阳篷、横排座板、尾桨与船灯',lambda:hull(24)),
 ('湘江帆船','带弧度的篾帆、横桁、桅索、尾舱与货箱',lambda:hull(25)),
 ('系缆木栈桥','木桩、横撑与缆绳，桩脚在水面以下',bridge),
 ('双轮粮车','木辐铁轮、车辕、边栏与粮包',wagon)]
def build():
    cat=Path('catalog.json')
    rows=[m for m in json.loads(cat.read_text()) if not(m['id'].startswith('CS-') and 13<=int(m['id'][3:])<=27)]
    assert sum(m['id'].startswith('CS-') and int(m['id'][3:])<=12 for m in rows)==12
    for i,(name,desc,fn) in enumerate(entries,13):
        rnd.seed(12400+i);L.rng.seed(12400+i)
        id='CS-%03d'%i
        L.batches.clear();fn();L.export(id)
        labels={'#80482c':'木构','#605d59':'瓦面','#ded1b5':'墙灰','#938977':'石基','#b34228':'织物','#e1b45f':'彩饰','#494d51':'铁器','#2b7167':'幌幔'}
        rows.append(dict(id=id,name=name,version=1,folder='长沙模型库',desc=desc+'。长沙府 · 明清街市配套馆藏。',
          check='原创建模，清代长沙市井意象。'+('人物按工作姿态静态展示。' if 18<=i<=22 else '旋转查看细节，前往 SCENE-002 访古查看组合。'),
          themes=['classic'],usage=[dict(theme='classic',context='长沙府 · 明清街市 / SCENE-002',source=id+'.glb')],references=[],
          previewDirection=[.36,.19 if i<23 else .44,1],paletteLabels={k:v for k,v in labels.items() if k[1:] in [L.dye.get(n) for n in L.batches]}))
    cat.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
if __name__=='__main__':build()
