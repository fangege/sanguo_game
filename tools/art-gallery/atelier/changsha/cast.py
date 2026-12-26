"""Private modular Blender bake for Changsha. Run from tools/art-gallery.
Near actors share CS-123's sculpt. Smaller tiers use separate contours, never
a decimated face. One indexed, vertex-coloured skin per visible actor.
"""
import json,sys,math
from pathlib import Path
from math import sin,cos,pi,tau
import bpy,bmesh
from mathutils import Vector as V
sys.path.insert(0,str(Path(__file__).resolve().parent))
import villager as v
from villager import group,loft,oval,line,rim,shape,skin,blend

# Preserve the reference artisan as a separate gallery model.
parts={};palette=dict(v.spec)
palette.update({
 'hair':'29242a','beard':'493632','white':'eeddb7','black':'252331',
 'jade':'5bada0','red':'bd482c','coal':'424455','iron':'6d8190','brass':'d79b45',
 'cloth':'5b7581','edge':'243d49','paper':'ffe8b5','belt':'743929','boot':'3c2b2a',
 'wood':'85502d','leather':'663b26','straw':'d4a557','tea':'496339','tomato':'dc5229',
 'fur':'a75c27','tan':'d99243','cream':'ffe2ae','nose':'34262b','buff':'514c54','slate':'6c6261',
 'horn':'b9aa89','hoof':'2c262a','feather':'eeeade','wing':'c0b59b','bill':'da8023',
 'bronze':'964931','chestnut':'b86229','malachite':'176259','plume':'233c43','carmine':'c72e29'})
collection=bpy.data.collections.new('COL_Changsha')
v.sc.collection.children.link(collection)
def publish():
    for name,(verts,faces,colors,weights) in v.chunks.items():
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(verts,[],faces)
        assert not mesh.validate(),name
        bm=bmesh.new();bm.from_mesh(mesh)
        assert not any(not e.is_manifold for e in bm.edges),name
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh);bm.free()
        mesh.update()
        mesh.calc_loop_triangles()
        obj=bpy.data.objects.new(name,mesh);collection.objects.link(obj)
        codes=[None]*len(verts)
        for f,c in zip(faces,colors):
            for i in f:codes[i]=c
        data=[];joints=[]
        for i,(p,c,w) in enumerate(zip(verts,codes,weights)):
            w={w:1} if isinstance(w,str) else w
            assert len(w)<=2 and abs(sum(w.values())-1)<.00001
            for b,t in w.items():
                if b not in joints:joints.append(b)
                vg=obj.vertex_groups.get(b) or obj.vertex_groups.new(name=b)
                vg.add([i],t,'REPLACE')
            a,b=list(w)[0],list(w)[-1]
            data.extend([round(p[0]*5000),round(p[2]*5000),round(-p[1]*5000),
                         list(palette).index(c),joints.index(a),joints.index(b),round(255*w[a])])
        col=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
        for i,c in enumerate(codes):
            color=palette[c]
            col.data[i].color_srgb=tuple(int(color[j:j+2],16)/255 for j in (0,2,4))+(1,)
        for p in mesh.polygons:p.use_smooth=True
        parts[name]=[joints,data,[i for tri in mesh.loop_triangles for i in tri.vertices]]
    v.chunks.clear()

# Keep original clothing seams, forehead, eyes and layered folds close up.
for name in list(v.chunks):
    if name not in ['Face','Coat','Collar','Sash','Hem','Sleeves','Trousers','Wraps','Shoes','Hands']:del v.chunks[name]
verts,faces,cols,weights=v.chunks['Face']
# Split the original short moustache and goatee from the common adult face.
for name,want in [('Whiskers',True),('Face',False)]:
    group(name,'Head')
    new=([],[],[],[])
    mapping={}
    for f,c in zip(faces,cols):
        center=sum((V(verts[i]) for i in f),V((0,0,0)))/len(f)
        beard=c=='发眉' and center.z<1.468 and center.y<-.134
        if beard!=want:continue
        for i in f:
            if i not in mapping:
                mapping[i]=len(new[0]);new[0].append(verts[i]);new[3].append(weights[i])
        new[1].append(tuple(mapping[i] for i in f));new[2].append(c)
    v.chunks[name]=new
# The ankle and knee silhouette stays visible below a robe. Remove all
# upper cloth, patch and seam vertices that would break through a long panel.
group('UnderRobe','Hip')
for side in [-1,1]:
    shin='Calf'+str(side);thigh='Thigh'+str(side)
    loft([(.286,.066,.073),(.344,.096,.095),(.454,.089,.092),(.564,.086,.093),(.7,.083,.086)],
         '麻布裤',side*.119,0,14,.034,[shin,shin,blend(shin,thigh,.5),thigh,thigh])
publish()
def plank(p,d,c):
    x,y,z=p;a,b,h=[k*.5 for k in d]
    skin([[(x+i*a,y+j*b,z+t*h) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for t in [-1,1]],c)
def strand(name,c,path,width,n=6):
    group(name,'Chest');line(path,width,c,n)
def band(z,rx,ry,r,c,y=-.018):
    rim((0,y,z),rx,ry,r,c,16)
# Portrait variations and social silhouettes.
group('Topknot','Head')
oval((0,.038,1.687),(.079,.086,.084),'hair',14,7)
band(1.659,.08,.08,.011,'brass',.04)
group('Scarf','Head')
loft([(1.598,.145,.154),(1.634,.152,.165),(1.66,.135,.15),(1.694,.075,.09)],'cloth',0,-.045,18,.022)
band(1.608,.145,.156,.008,'edge',-.045)
for s in (-1,1):line([(0,.093,1.63),(.084*s,.151,1.57),(.099*s,.15,1.48)],[.034,.022,.004],'cloth')
group('Bonnet','Head')
loft([(1.599,.149,.153),(1.622,.154,.16),(1.691,.133,.151),(1.734,.098,.107),(1.751,.041,.046)],'hair',0,-.052,18)
band(1.617,.151,.16,.01,'edge',-.052)
oval((0,-.213,1.623),(.02,.012,.018),'brass')
group('Pins','Head')
oval((0,.074,1.621),(.124,.109,.13),'hair',14,8)
line([(-.163,.057,1.622),(.156,.063,1.709)],.008,'brass')
for s in [-1,1]:
    oval((s*.115,-.112,1.626),(.048,.048,.077),'hair')
    oval((s*.15,-.065,1.438),(.011,.011,.016),'jade',7,5)
for a in range(5):oval((.149+.021*sin(a*1.257),.048,1.7+.021*cos(a*1.257)),(.015,.016,.018),'red',6,4)
oval((.148,.035,1.7),(.012,.012,.011),'paper',6,4)
group('Elder','Head')
loft([(1.209,.011,.01,0,-.055),(1.294,.037,.039,0,-.036),(1.366,.07,.057),(1.407,.091,.057)],'beard',0,-.131,13,.08)
group('Straw','Head')
def tilted(p,a,j):
    p.z-=(p.y+.05)*.26
    return p
loft([(1.606,.316,.311),(1.626,.329,.32),(1.69,.211,.203),(1.787,.05,.05),(1.797,.032,.032)],'straw',0,-.05,24,warp=tilted)
rim((0,-.05,1.62),.325,.319,.009,'wood',24,.082)
for i in range(12):
    a=tau*i/12
    line([(r*sin(a),-.05-r*.97*cos(a),z+.25*r*cos(a)) for r,z in [(.325,1.628),(.21,1.692),(.05,1.787)]],.004,'竹篾',4)
oval((0,-.05,1.797),(.038,.038,.024),'red',9,4)
group('Square','Head')
loft([(1.599,.145,.155),(1.637,.153,.164),(1.681,.147,.152),(1.786,.118,.123),(1.808,.102,.11)],'edge',0,-.05,10)
for z,r in [(1.631,.152),(1.773,.121)]:band(z,r,r+.011,.008,'织带',-.05)
plank((0,-.21,1.648),(.038,.015,.05),'brass')
oval((0,-.222,1.651),(.014,.009,.019),'jade')
for s in [-1,1]:line([(s*.076,.058,1.71),(s*.11,.134,1.575),(s*.108,.157,1.407)],[.034,.032,.018],'edge')
group('Plumed','Head')
loft([(1.586,.172,.181),(1.624,.172,.184),(1.702,.139,.149),(1.748,.068,.074),(1.758,.05,.055)],'coal',0,-.05,16)
band(1.603,.172,.185,.012,'brass',-.05)
for s in [-1,1]:
    oval((s*.145,-.024,1.506),(.029,.092,.127),'iron')
    line([(s*.135,-.15,1.614),(s*.081,-.151,1.698),(0,-.062,1.76)],.009,'brass')
line([(0,-.05,1.747),(0,-.035,1.831),(0,.104,1.864),(0,.222,1.786)],[.027,.058,.05,.003],'red',10)
oval((0,-.054,1.749),(.053,.054,.04),'brass')
group('Cuirass','Chest')
loft([(.95,.205,.157),(1.055,.223,.171),(1.223,.232,.17),(1.282,.187,.136)],'coal',0,-.018,16)
for j in range(4):band(.978+.072*j,.214+.005*j,.168,.009,'iron')
oval((0,-.192,1.176),(.085,.021,.085),'brass',12,6)
oval((0,-.207,1.176),(.065,.016,.065),'iron')
for s in [-1,1]:
    group('Cuirass','Arm'+str(s))
    for j in range(3):oval((s*(.226-.014*j),-.021,1.189+.041*j),(.119,.138,.059),'brass' if j==0 else 'coal',10,5)
group('Skirt','Hip')
loft([(.407,.307,.297),(.439,.306,.292),(.668,.25,.205),(.853,.213,.16)],'靛青短褂',0,-.014,22,.031)
for z in [.422,.451]:band(z,.309,.294,.006,'织带')
group('WrapTop','Chest')
loft([(.949,.199,.158),(1.034,.222,.153),(1.151,.227,.162),(1.231,.219,.156),(1.289,.178,.117)],'cloth',0,-.021,22)
for side in [-1,1]:
    line([(side*.102,-.106,1.311),(side*.067,-.181,1.218),(-side*.108,-.181,1.126)],[.017,.015,.013],'paper' if side==1 else 'red')
    line([(side*.134,-.143,1.153),(side*.157,-.121,1.221),(side*.128,-.06,1.303)],.011,'织带')
band(.971,.209,.161,.008,'paper')
group('LongSleeve','Chest')
for side in [-1,1]:
    fg='Forearm'+str(side)
    group('LongSleeve',fg)
    loft([(.764,.081,.082,0,-.079),(.802,.085,.081,0,-.069),(.919,.086,.089,0,-.007),(.996,.081,.086)],'cloth',side*.268,-.035,13,.022)
    rim((side*.268,-.114,.786),.086,.084,.013,'织带',15)
group('Apron','Hip')
loft([(.511,.286,.248),(.536,.285,.246),(.887,.212,.159)],'leather',0,-.012,18)
band(.535,.287,.25,.008,'straw')
group('Apron','Chest')
plank((0,-.171,1.075),(.246,.031,.298),'leather')
for s in (-1,1):line([(s*.107,-.187,1.18),(s*.13,-.114,1.283),(s*.13,.02,1.317),(s*.13,.108,1.23)],.017,'leather')
publish()
# Carried objects use the owner's joint, including each prop's handle.
for name in ['Books','Pack','Firewood','Sack','Medic']:
    group(name,'Chest')
    for s in [-1,1]:
        line([(s*.137,.22,.935),(s*.204,.048,1.016),(s*.147,-.147,1.185),
              (s*.137,-.09,1.299),(s*.13,.012,1.314),(s*.128,.168,1.207)],.018,'竹篾')
    if name in ['Books','Medic']:
        plank((0,.229,1.095),(.384,.19,.433),'wood')
        for s in [-1,1]:
            plank((s*.179,.322,1.12),(.027,.03,.485),'leather')
            for z in [.922,1.29]:oval((s*.175,.341,z),(.011,.009,.011),'brass',6,4)
        for j in range(3):
            plank((0,.231,1.331+j*.052),(.36,.187,.047),'paper')
            plank((0,.235,1.316+j*.052),(.38,.203,.016),'cloth')
        for x in [-.116,.116]:plank((x,.233,1.408),(.025,.219,.189),'leather')
        if name=='Books':
            line([(-.237,.255,1.529),(.237,.255,1.529)],.038,'paper',10)
            for x in [-.15,.15]:line([(x-.014,.255,1.529),(x+.014,.255,1.529)],.042,'red',8)
        else:
            plank((0,.329,1.119),(.16,.015,.15),'red')
            oval((0,.341,1.12),(.05,.009,.051),'brass')
    elif name=='Pack':
        loft([(.827,.147,.107),(1.016,.179,.127),(1.235,.219,.162)],'竹篾',0,.266,16)
        for i in range(6):band(.84+.079*i,.155+.013*i,.114+.01*i,.009,'straw' if i%2 else 'wood',.266)
        for j in range(12):
            a=tau*j/12
            line([(.146*sin(a),.266-.109*cos(a),.83),(.225*sin(a),.266-.169*cos(a),1.237)],.007,'wood',4)
        for j,(x,y) in enumerate([(-.139,.277),(-.035,.345),(.044,.211),(.138,.301)]):
            oval((x,y,1.24),(.065,.065,.112),'萝卜')
            oval((x,y,1.32),(.051,.051,.041),'红缨',8,5)
            for k in range(4):
                a=tau*k/4+j
                line([(x,y,1.329),(x+.074*sin(a),y+.061*cos(a),1.399),(x+.121*sin(a),y+.108*cos(a),1.424+.03*sin(a))],[.008,.034,.002],'菜叶' if k%2 else '叶脉',5)
    elif name=='Sack':
        loft([(.776,.094,.084),(.81,.184,.161),(1.05,.235,.205),(1.299,.187,.156),(1.375,.057,.062),(1.421,.11,.094)],'straw',0,.293,13,.057)
        band(1.37,.078,.073,.015,'wood',.293)
    else:
        for i in range(9):line([((i%3-1)*.083,.192+i//3*.073,.689),((i%3-1)*.132,.193+i//3*.084,1.56+.109*sin(i))],.044,'wood' if i%2 else 'leather',7)
        for z in [1.01,1.29]:band(z,.165,.135,.014,'straw',.26)
for name in ['Pike','Oar','Hoe','Hammer','Paddle','Reed','Knife','Bucket','Fan','Tray']:
    group(name,'Palm1');x=.271;y=-.146
    if name in ['Pike','Oar','Hoe','Hammer','Paddle','Reed','Knife']:
        low,high={'Pike':(.04,2.035),'Oar':(-.54,2.351),'Hoe':(.091,1.308),'Hammer':(.62,.974),'Paddle':(.51,1.11),'Reed':(.51,1.34),'Knife':(.63,.809)}[name]
        line([(x,y,low),(x,y,high)],.022 if name!='Reed' else .013,'wood',7)
        if name=='Pike':
            loft([(2.005,.023,.02),(2.103,.067,.038),(2.33,.004,.004)],'iron',x,y,6)
            loft([(1.865,.066,.059),(1.981,.032,.029),(2.026,.026,.023)],'red',x,y,8)
            rim((x,y,2.022),.025,.023,.012,'brass',8)
        if name=='Hoe':plank((x,y-.087,.095),(.18,.217,.039),'iron')
        if name=='Hammer':plank((x,y,.964),(.118,.263,.115),'iron')
        if name=='Paddle':oval((x,y,1.156),(.069,.034,.125),'wood')
        if name=='Knife':plank((x,y-.056,.91),(.021,.116,.24),'iron')
        if name=='Reed':
            for j in range(6):oval((x,y-.013,.919+.051*j),(.006,.004,.008),'black',6,3)
    elif name=='Bucket':
        loft([(.29,.103,.096),(.545,.131,.127)],'wood',x+.066,y,12)
        for h in [.32,.519]:rim((x+.066,y,h),.125,.121,.011,'iron',12)
        line([(x+.066,y+.12,.54),(x,y,.72),(x+.066,y-.12,.54)],.011,'wood')
    elif name=='Fan':
        line([(x,y,.65),(x,y,1.04)],.012,'wood')
        oval((x,y,.988),(.124,.016,.147),'paper',12,6)
        for j in range(4):line([(x,y-.019,.867),(x+.073*sin(j*2.08),y-.02,1.07)],.004,'straw',4)
    else:
        plank((x,y,.779),(.357,.265,.022),'leather')
        for j in [-1,1]:
            loft([(.79,.032,.032),(.857,.058,.058),(.87,.051,.051)],'white',x+.084*j,y,10)
            oval((x+.084*j,y,.866),(.046,.046,.006),'tea')
publish()
# Reduced silhouettes for mid/far ranges.
for tier,n in [('Mid',9),('Far',6)]:
    mid=tier=='Mid'
    group(tier,'Hip')
    loft([(.67,.237,.184),(.885,.19,.146),(1.011,.209,.161),(1.236,.222,.153),(1.324,.114,.103)],'靛青短褂',0,-.015,n,weights=['Hip','Hip','Chest','Chest','Chest'])
    loft([(.858,.213,.17),(.942,.206,.164)],'腰封',0,-.016,n)
    group(tier,'Head')
    oval((0,-.043,1.509),(.147,.154,.179),'肤色',n,5)
    oval((0,-.002,1.624),(.148,.164,.13),'hair',n,4)
    for s in [-1,1]:
        if mid:
            oval((s*.053,-.185,1.53),(.02,.012,.01),'hair',6,4)
            line([(s*.102,-.135,1.29),(-s*.035,-.18,1.208)],.011,'亚麻里衬',4)
        leg='Thigh'+str(s);calf='Calf'+str(s)
        group(tier,leg)
        loft([(.067,.058,.069),(.321,.083,.086),(.454,.087,.11),(.744,.109,.127)],'麻布裤',s*.115,0,n,weights=[calf,calf,blend(leg,calf,.5),leg])
        group(tier,'Foot'+str(s))
        loft([(.002,.065,.126),(.069,.074,.134),(.114,.056,.073,0,.048)],'boot',s*.12,-.059,7)
        group(tier,'Arm'+str(s))
        line([(s*.191,-.017,1.247),(s*.249,-.015,1.177),(s*.268,-.035,.964)],[.071,.102,.079],'靛青短褂',n)
        group(tier,'Forearm'+str(s))
        line([(s*.262,-.035,1.016),(s*.264,-.043,.931),(s*.273,-.13,.669)],[.047,.062,.041],'肤色',n)
        if mid:
            group(tier,'Arm'+str(s))
            loft([(.961,.084,.085),(1.028,.09,.094)],'亚麻里衬',s*.265,-.03,n)
    if mid:
        group('MidRobe','Hip')
        loft([(.416,.31,.294),(.66,.252,.199),(.831,.214,.157)],'靛青短褂',0,-.013,n)
    group(tier+'Hat','Head')
    loft([(1.626,.329,.32),(1.78,.05,.05)],'straw',0,-.05,n+2,warp=tilted)
    group(tier+'Cap','Head')
    loft([(1.6,.15,.166),(1.765,.11,.111)],'edge',0,-.045,n)
    group(tier+'Bag','Chest')
    loft([(.878,.161,.102),(1.32,.205,.152)],'竹篾',0,.25,n)
    group(tier+'Helm','Head')
    oval((0,-.042,1.627),(.177,.199,.131),'iron',n,4)
    line([(0,-.04,1.709),(0,-.04,1.854),(0,.14,1.827)],[.035,.068,.017],'red',5)
    group(tier+'Knot','Head')
    oval((0,.058,1.679),(.097,.096,.112),'hair',6,4)
publish()
# Animals use the same metre grid. +Y is the rump. The spine cross-sections
# describe chest, flanks and pelvis; head, wings, tail and each leg articulate.
rigs={'human':v.bones}
def back(profile,c,n=12):
    skin([[(rx*cos(j*tau/n),y,z+rz*sin(j*tau/n)) for j in range(n)] for y,z,rx,rz in profile],c)
def eye(x,y,z,r):
    for s in [-1,1]:
        oval((s*x,y,z),(r,r,r),'nose',9,5)
        oval((s*x,y-r*.88,z+r*.39),(r*.32,r*.3,r*.31),'white',6,4)
def animal(kind,chest,head,tail):
    rigs[kind]={'Root':((0,0,0),None),'Chest':(chest,'Root'),'Head':(head,'Chest'),'Tail':(tail,'Chest')}
def joint(name,p):
    rigs[kind][name]=(p,'Chest')
    group(kind,name)
def lower(b,p):
    child='K'+b
    rigs[kind][child]=(p,b)
    return child
def foot(b,p):
    end='Toe'+b
    rigs[kind][end]=(p,'K'+b)
    group(kind,end)
kind='Buffalo'
animal(kind,(0,0,1.04),(0,-.637,1.174),(0,.826,1.231))
group(kind,'Chest')
back([(-.869,1.124,.197,.235),(-.661,1.04,.347,.409),(-.384,1.02,.413,.48),(-.028,.989,.434,.455),
      (.321,1.004,.422,.424),(.59,1.034,.385,.421),(.799,1.028,.326,.391),(.887,1.087,.229,.237)],'buff',18)
group(kind,'Head')
back([(-1.301,.879,.142,.107),(-1.154,1,.194,.22),(-1.008,1.13,.238,.257),(-.838,1.168,.24,.246),(-.588,1.113,.278,.27)],'buff',16)
oval((0,-1.288,.865),(.177,.159,.119),'slate',14,7)
eye(.189,-1.16,1.164,.036)
for s in [-1,1]:
    oval((s*.083,-1.423,.898),(.034,.024,.022),'nose')
    line([(s*.18,-1,1.314),(s*.342,-.942,1.342),(s*.529,-.816,1.365),(s*.668,-.637,1.444),(s*.695,-.497,1.622),(s*.65,-.417,1.731)],[.092,.084,.069,.049,.027,.003],'horn',10)
    oval((s*.293,-.956,1.161),(.148,.06,.076),'slate',10,5,(.16,s*.38,0))
    line([(s*.111,-1.284,.805),(s*.213,-1.105,1.036),(s*.225,-.961,1.232)],.016,'leather')
line([(.057*sin(a*tau/16),-1.433,.816+.057*cos(a*tau/16)) for a in range(17)],.011,'brass',5)
# Hang a bronze bell under the neck.
group(kind,'Chest')
line([(.341*sin(a*tau/18),-.69,1.057+.366*cos(a*tau/18)) for a in range(19)],.026,'red',6)
loft([(.548,.089,.092),(.59,.077,.081),(.701,.051,.056),(.738,.024,.033)],'brass',0,-.704,10)
group(kind,'Tail')
line([(0,.791,1.276),(.047,.952,1.097),(.059,.997,.699),(.073,1.04,.499)],[.043,.038,.023,.02],'buff')
oval((.071,1.045,.427),(.05,.063,.149),'nose')
for s in [-1,1]:
    for j in [-1,1]:
        front=j<0;x=s*.248;y=-.544 if front else .564
        joint(('F' if front else 'B')+str(s),(x,y,1.015))
        b=v.bone;shin=lower(b,(x,y+(.029 if front else .093),.498))
        loft([(.095,.064,.083),(.185,.067,.067),(.316,.053,.064),(.498,.087,.085,0,.029 if front else .093),
              (.613,.084,.092,0,.016 if front else .022),(.771,.137,.161,0,-.04),(1.053,.147,.194),(1.253,.107,.099)],'buff',x,y,12,weights=[shin,shin,shin,blend(b,shin,.6),b,b,b,b])
        foot(b,(x,y,.11))
        for k in [-1,1]:
            loft([(.002,.047,.107),(.064,.046,.103),(.131,.035,.073,0,.042)],'hoof',x+k*.041,y-.04,8)
kind='Dog'
animal(kind,(0,0,.42),(0,-.205,.509),(0,.279,.474))
group(kind,'Chest')
back([(-.317,.453,.078,.099),(-.22,.418,.14,.181),(-.066,.409,.143,.152),(.112,.448,.112,.104),(.213,.426,.129,.143),(.297,.429,.083,.103)],'tan')
oval((0,-.263,.421),(.096,.081,.144),'cream')
group(kind,'Head')
loft([(.43,.079,.102),(.517,.129,.115),(.639,.121,.113),(.714,.094,.084)],'tan',0,-.265,12)
oval((0,-.326,.647),(.138,.136,.145),'tan',14,8)
oval((0,-.403,.607),(.108,.083,.085),'cream')
oval((0,-.463,.609),(.074,.073,.051),'cream')
oval((0,-.524,.642),(.039,.025,.023),'nose')
eye(.062,-.439,.674,.02)
for s in [-1,1]:
    loft([(.678,.064,.067),(.751,.066,.049),(.858,.011,.013,s*.034,.026)],'fur',s*.095,-.272,10)
    loft([(.729,.041,.013),(.826,.006,.008,s*.026,.035)],'leather',s*.099,-.318,8)
    oval((s*.062,-.435,.715),(.024,.009,.012),'cream',7,4)
line([(-.051,-.487,.592),(0,-.514,.582),(.051,-.487,.592)],.005,'nose')
rim((0,-.26,.517),.126,.138,.016,'red')
oval((0,-.397,.482),(.024,.011,.03),'brass')
group(kind,'Tail')
line([(0,.226,.474),(0,.369,.538),(0,.412,.67),(.01,.343,.747),(.025,.219,.747)],[.035,.051,.06,.057,.044],'tan',8)
line([(.025,.219,.747),(.045,.15,.687),(.052,.13,.636)],[.045,.039,.004],'cream')
for s in [-1,1]:
    for j in [-1,1]:
        x=s*.085;y=-.192 if j==-1 else .199
        joint(('F' if j<0 else 'B')+str(s),(x,y,.421))
        b=v.bone;shin=lower(b,(x,y,.243))
        loft([(.042,.027,.03),(.167,.028,.034,0,.026),(.243,.042,.044,0,-.032 if j>0 else 0),(.38,.063,.076),(.475,.047,.042)],'tan',x,y,9,weights=[shin,shin,blend(b,shin,.47),b,b])
        group(kind,shin)
        loft([(.021,.034,.04),(.127,.029,.035,0,.016)],'cream',x,y,9)
        foot(b,(x,y,.051))
        oval((x,y-.025,.037),(.045,.061,.036),'cream',8,5)
for kind in ['Rooster','Duck','Goose']:
    hen=kind=='Rooster';goose=kind=='Goose'
    body='chestnut' if hen else 'feather' if goose else 'wing'
    neck='bronze' if hen else 'feather' if goose else 'malachite'
    y,z=(-.161,.408) if hen else (-.313,.825) if goose else (-.215,.361)
    tall=.343 if goose else .216
    animal(kind,(0,0,tall),(0,y*.66,tall+.048),(0,.194,tall))
    group(kind,'Chest')
    L=.29 if goose else .202
    back([(-L,tall,.061,.069),(-L*.61,tall,.117,.124),(-.015,tall,.131,.138),(L*.59,tall+.009,.103,.096),(L*1.14,tall+.061,.012,.014)],body)
    if not hen:oval((0,-.12,tall-.015),(.121,.12,.111),'feather' if goose else 'bronze')
    group(kind,'Head')
    line([(0,y*.53,tall),(0,y*.71,tall+.08),(0,y*.84,z-.046),(0,y,z)],[.105,.075,.05,.058],neck,11)
    oval((0,y,z),(.076,.087,.078),neck,12,7)
    eye(.064,y-.041,z+.011,.012)
    if hen:
        for i in range(4):oval((0,y-.045+i*.031,z+.075),(.018,.021,.033+.009*sin(i)),'carmine',8,4)
        line([(0,y-.061,z-.009),(0,y-.151,z-.033)],[.031,.003],'bill',7)
        oval((0,y-.071,z-.063),(.024,.029,.041),'carmine',8,5)
        group(kind,'Tail')
        for s in range(-2,3):line([(0,.111,.271),(.024*s,.224,.364),(.031*s,.333,.418-.014*s*s),(.033*s,.378,.348-.018*s*s)],[.036,.032,.024,.002],'plume' if s%2==0 else 'malachite')
    else:
        oval((0,y-.117,z-.012),(.053,.081,.019),'bill',10,4)
        if goose:oval((0,y-.078,z+.012),(.038,.031,.042),'bill')
        else:rim((0,y+.031,z-.072),.057,.059,.009,'feather',11)
    for s in [-1,1]:
        joint('Wing'+str(s),(s*.093,-.061,tall))
        oval((s*.107,.036,tall+.019),(.048,L*.81,.086),'bronze' if hen else 'feather',10,6,(.187,0,0))
        for j in range(3):oval((s*.143,.088+j*.018,tall-.014+j*.03),(.014,L*.54,.021),'plume' if hen else 'wing' if goose else 'malachite',8,4,(.21,0,0))
        joint('F'+str(s),(s*.055,0,tall-.045))
        b=v.bone;shin=lower(b,(s*.055,.029,tall*.34))
        line([(s*.055,0,tall-.016),(s*.055,.029,tall*.34)],.016,'bill',7)
        group(kind,shin)
        line([(s*.055,.029,tall*.34),(s*.055,0,.019)],.015,'bill',7)
        foot(b,(s*.055,0,.019))
        if not hen:oval((s*.055,-.032,.016),(.049,.073,.016),'bill',7,4)
        else:
            for k in [-1,0,1]:line([(s*.055,0,.011),(s*.055+k*.029,-.069,.008)],.008,'bill',5)
publish()
# Pivot coordinates are converted from Blender Z-up to Y-up once at bake time.
data={'colors':palette,'rigs':{k:{b:[x,z,-y,parent] for b,((x,y,z),parent) in m.items()} for k,m in rigs.items()},'parts':parts}
Path('out/cast.json').write_text(json.dumps(data,separators=(',',':'),ensure_ascii=False))
print('CAST',len(parts),'parts',sum(len(p[2])//3 for p in parts.values()),'unique triangles')
bpy.ops.wm.save_as_mainfile(filepath=str(Path('out/Changsha-Cast.blend').resolve()),compress=True)
