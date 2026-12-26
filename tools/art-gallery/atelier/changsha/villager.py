"""Blender 4.3, background mode. CS-123, a market gardener from Chenjiadu.
Run inside tools/art-gallery. Only generated GLB and .blend are private.
"""
from pathlib import Path
from math import sin, cos, pi, tau, radians, exp, sqrt
from mathutils import Vector as V, Euler, Quaternion
import bpy
import bmesh

bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=24
sc.unit_settings.system='METRIC'
Path('assets').mkdir(exist_ok=True)
Path('out').mkdir(exist_ok=True)
spec={
 '肤色':'be7951','面颊':'af6144','唇色':'843f34','发眉':'302529','瞳仁':'221d21','眼白':'f6dec0',
 '靛青短褂':'245673','暗纹滚边':'18384b','亚麻里衬':'d2c19a','织带':'7eaca6','麻布裤':'45404a','补丁':'6d6260',
 '腰封':'993d27','绳结':'e2b363','草鞋':'6a4328','鞋底':'352d2b','竹篾':'b47535','斗笠':'dcaa59',
 '篓骨':'815229','萝卜':'ffedc5','菜叶':'50813b','叶脉':'9fbf4d','红缨':'c95735'}
mats={}
for k,c in spec.items():
    m=bpy.data.materials.new(k)
    m.diffuse_color=tuple(((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4])+(1,)
    m.roughness=.39 if k=='瞳仁' else .83
    mats[k]=m
# A five-and-a-half head silhouette. Foot origin, Z up, face towards -Y.
bones={'Root':((0,0,0),None),'Hip':((0,0,.81),'Root'),'Chest':((0,0,.93),'Hip'),'Head':((0,-.045,1.34),'Chest')}
for s in [-1,1]:
    def B(k):return k+str(s)
    bones.update({B('Thigh'):((s*.106,0,.81),'Hip'),B('Calf'):((s*.119,-.018,.445),B('Thigh')),
                  B('Foot'):((s*.12,0,.109),B('Calf')),B('Arm'):((s*.193,-.02,1.241),'Chest'),
                  B('Forearm'):((s*.265,-.035,.967),B('Arm')),B('Palm'):((s*.269,-.111,.773),B('Forearm'))})
rig=bpy.data.armatures.new('Chenjiadu')
arm=bpy.data.objects.new('Villager',rig)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for name,(p,parent) in bones.items():
    e=rig.edit_bones.new(name);e.head=p;e.tail=V(p)+V((0,.085,0))
    if parent:e.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for b in arm.pose.bones:b.rotation_mode='XYZ'

chunks={}
def group(name,joint):
    global bucket,bone
    bucket=chunks.setdefault(name,([],[],[],[]))
    bone=joint
def shape(verts,faces,c,weights=None):
    v,f,m,w=bucket
    n=len(v);v.extend(verts);f.extend([tuple(n+i for i in face) for face in faces])
    m.extend([c]*len(faces))
    w.extend(weights if weights else [bone]*len(verts))
def skin(rows,c,closed=True,weights=None):
    n=len(rows[0]);f=[]
    for j in range(len(rows)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n
            f.append((a,b,b+n,a+n))
    if closed:f.extend([tuple(reversed(range(n))),tuple(range((len(rows)-1)*n,len(rows)*n))])
    shape(sum(rows,[]),f,c,[w for w in weights for _ in range(n)] if weights else None)
def loft(profile,c,x=0,y=0,n=16,flute=0,weights=None,warp=None):
    rows=[]
    for j,row in enumerate(profile):
        z,rx,ry,*offset=row;pts=[]
        for i in range(n):
            a=tau*i/n;d=1+flute*(sin(7*a+j*.24)+.42*cos(4*a-j*.32))
            v=V((x+(offset[0] if offset else 0)+rx*sin(a)*d,y+(offset[1] if offset else 0)-ry*cos(a)*d,z))
            pts.append(warp(v,a,j) if warp else v)
        rows.append(pts)
    skin(rows,c,weights=weights)
def oval(p,r,c,n=10,k=6,rot=(0,0,0)):
    rows=[];mat=Euler(rot).to_matrix()
    for j in range(k):
        a=(j/(k-1)-.5)*2.89
        rows.append([V(p)+mat@V((r[0]*sin(tau*i/n)*cos(a),-r[1]*cos(tau*i/n)*cos(a),r[2]*sin(a))) for i in range(n)])
    skin(rows,c)
def line(pts,r,c,n=6):
    pts=list(map(V,pts));rows=[];u=None
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        if u is None:u=d.orthogonal().normalized()
        u=(u-d*u.dot(d)).normalized();v=d.cross(u)
        radius=r[i] if isinstance(r,list) else r
        rows.append([p+radius*(u*cos(tau*j/n)+v*sin(tau*j/n)) for j in range(n)])
    skin(rows,c)
def rim(p,rx,ry,r,c,n=20,tilt=0):
    line([(p[0]+rx*sin(tau*j/n),p[1]-ry*cos(tau*j/n),p[2]+tilt*cos(tau*j/n)) for j in range(n+1)],r,c,5)
def blend(a,b,t):return {a:1-t,b:t}
# Garment volume over shoulders, gathered waist, frog closures and a slanted lapel.
group('Coat','Chest')
loft([(.727,.23,.175),(.74,.236,.175),(.795,.219,.164),(.916,.178,.128),(.942,.176,.124),(.97,.201,.147),
 (1.006,.214,.151),(1.044,.201,.143),(1.161,.213,.155),(1.232,.211,.144),(1.272,.197,.125),(1.312,.113,.1),(1.32,.078,.073)],
 '靛青短褂',0,-.018,32,.027,['Hip']*3+[blend('Hip','Chest',.6)]*2+['Chest']*8)
group('Hem','Hip')
rim((0,-.018,.74),.235,.176,.008,'暗纹滚边',28)
rim((0,-.018,.755),.23,.175,.003,'织带',28)
group('Collar','Chest')
loft([(1.28,.074,.072),(1.39,.075,.069),(1.43,.088,.078)],'肤色',0,-.046)
loft([(1.298,.098,.094),(1.333,.092,.084),(1.365,.086,.081)],'亚麻里衬',0,-.04,22)
loft([(1.29,.116,.107),(1.311,.116,.105),(1.357,.096,.092)],'暗纹滚边',0,-.038,24)
rim((0,-.038,1.355),.096,.092,.005,'织带',26)
seam=[(-.061,-.113,1.35),(-.012,-.149,1.296),(.061,-.158,1.254),(.119,-.148,1.213),(.134,-.14,1.143),(.131,-.136,1.057),(.13,-.13,1.005)]
line(seam,.013,'暗纹滚边',8)
line([(x,y-.012,z) for x,y,z in seam],.0035,'织带')
for x,y,z in [(-.002,-.154,1.302),(.108,-.153,1.222),(.129,-.143,1.145),(.129,-.136,1.063)]:
    line([(x-.026,y-.016,z),(x,y-.015,z+.003),(x+.025,y+.009,z)],.005,'绳结')
    oval((x,y-.018,z),(.009,.009,.009),'篓骨',8,4)
group('Sash','Hip')
loft([(.862,.193,.145),(.876,.201,.151),(.905,.194,.145),(.927,.195,.144),(.948,.19,.139)],'腰封',0,-.018,28,.014)
for z in [.878,.927]:rim((0,-.018,z),.195,.145,.004,'红缨',26,.006)
oval((-.117,-.147,.9),(.048,.032,.039),'腰封',12)
for i in [-1,1]:
    line([(-.119,-.16,.895),(-.119+.023*i,-.189,.836),(-.096+.045*i,-.202,.76+.022*i)],[.017,.022,.018],'腰封',7)
for s in [-1,1]:
    group('Trousers',B('Thigh'))
    loft([(.279,.063,.071,0,.007),(.318,.073,.076),(.335,.089,.092),(.358,.093,.1),(.381,.081,.088),(.427,.09,.104,0,-.009),
          (.46,.089,.102,0,-.014),(.503,.095,.102),(.63,.105,.119),(.756,.108,.122,-s*.014,0),(.816,.088,.097,-s*.023,0)],
         '麻布裤',s*.118,0,22,.046,[B('Calf')]*5+[blend(B('Thigh'),B('Calf'),.7),blend(B('Thigh'),B('Calf'),.32)]+[B('Thigh')]*4)
    if s==1:
        oval((.14,-.107,.507),(.051,.012,.066),'补丁',10,5,(.08,.22,0))
        for i in range(5):line([(.117+i*.012,-.119,.557-i*.002),(.118+i*.012,-.121,.549-i*.002)],.0019,'亚麻里衬',4)
    group('Wraps',B('Calf'))
    loft([(.077,.046,.048),(.142,.048,.053),(.221,.059,.067),(.297,.072,.077),(.333,.071,.074)],'亚麻里衬',s*.12,0,15,.021)
    for i in range(4):
        rim((s*.12,0,.14+.05*i),.05+.007*i,.056+.007*i,.0055,'补丁',16,.015*(-1)**i)
    group('Shoes',B('Foot'))
    loft([(.004,.064,.125),(.014,.073,.136),(.035,.073,.135),(.041,.069,.131)],'鞋底',s*.12,-.058)
    loft([(.03,.07,.131),(.055,.072,.134),(.076,.064,.122),(.111,.056,.076,0,.046),(.124,.047,.061,0,.058)],'草鞋',s*.12,-.058)
    rim((s*.12,-.058,.039),.072,.134,.006,'竹篾')
    for i in range(3):
        y=-.131+i*.032
        line([(s*.12-.065,y,.059),(s*.12-.045,y+.01,.081+i*.006),(s*.12,y+.013,.094+i*.011),(s*.12+.045,y,.08+i*.007),(s*.12+.063,y-.01,.06)],.008,'绳结')
    group('Sleeves',B('Arm'))
    loft([(.995,.069,.076), (1.035,.092,.091),(1.066,.093,.1),(1.116,.078,.089,-s*.013,0),
          (1.184,.086,.101,-s*.032,0),(1.246,.087,.095,-s*.052,0),(1.284,.06,.062,-s*.068,0),(1.298,.027,.039,-s*.077,0)],
         '靛青短褂',s*.26,-.026,20,.038)
    loft([(.973,.076,.08),(.985,.092,.093),(1.012,.094,.096),(1.027,.087,.093),(1.046,.089,.09)],'亚麻里衬',s*.26,-.033,16,.037)
    rim((s*.26,-.033,1.01),.093,.096,.005,'织带')
    group('Hands',B('Forearm'))
    loft([(.754,.037,.036,0,-.08),(.804,.043,.039,0,-.068),(.899,.055,.059,0,-.019),(.962,.056,.054),(.987,.054,.053),(1.04,.05,.05)],
         '肤色',s*.265,-.036,14,0,[B('Forearm')]*3+[blend(B('Forearm'),B('Arm'),.34),blend(B('Forearm'),B('Arm'),.75),B('Arm')])
    rim((s*.267,-.105,.782),.041,.039,.006,'腰封',13)
    group('Hands',B('Palm'))
    oval((s*.268,-.122,.731),(.043,.051,.067),'肤色',12,7)
    for j in range(4):
        y=-.155+.023*j
        line([(s*.275,y,.717),(s*.27,y-.008,.675),(s*.266,y-.009+.005*(j-1),.638+.009*abs(j-1))],[.015,.014,.011],'肤色',7)
    line([(s*.26,-.146,.75),(s*.236,-.173,.727),(s*.234,-.175,.698)],[.021,.018,.012],'肤色',8)

# Face: wider cheeks, recessed orbits, warm smile.
group('Face','Head')
def features(v,a,j):
    x=abs(v.x);z=v.z
    v.y+=cos(a)**4*(.008*exp(-((x-.055)/.037)**2-((z-1.534)/.023)**2)-.009*exp(-((x-.07)/.04)**2-((z-1.497)/.028)**2)) if cos(a)>0 else 0
    return v
loft([(1.36,.041,.046,0,-.039),(1.376,.071,.085,0,-.029),(1.408,.102,.107,0,-.019),
 (1.45,.124,.126,0,-.008),(1.49,.136,.136),(1.51,.138,.136),(1.53,.137,.134),
 (1.55,.137,.134),(1.575,.136,.138),(1.62,.13,.133),(1.661,.109,.106),(1.69,.062,.065)],
 '肤色',0,-.052,36,warp=features)
loft([(1.463,.013,.012,0,-.006),(1.474,.025,.02,0,-.011),(1.485,.023,.023,0,-.01),(1.519,.014,.017),(1.56,.014,.012)],'肤色',0,-.18,14)
for s in [-1,1]:
    oval((s*.139,-.043,1.488),(.034,.026,.049),'肤色',12,7,(.17,s*.19,0))
    oval((s*.15,-.063,1.49),(.017,.01,.03),'面颊')
    oval((s*.02,-.194,1.476),(.013,.012,.011),'肤色')
    oval((s*.017,-.202,1.469),(.005,.004,.003),'唇色',8,4)
    oval((s*.054,-.171,1.528),(.032,.009,.014),'眼白',14,7,(0,-s*.05,s*.37))
    oval((s*.05,-.18,1.529),(.012,.006,.013),'瞳仁',12,7,(0,0,s*.37))
    oval((s*.05-.004,-.185,1.534),(.0038,.003,.0038),'萝卜',7,4)
    line([(s*x,y,z) for x,y,z in [(.023,-.185,1.526),(.036,-.184,1.538),(.055,-.18,1.542),(.071,-.173,1.54),(.09,-.158,1.531)]],[.001,.0035,.004,.004,.001],'发眉')
    line([(s*x,y,z) for x,y,z in [(.019,-.19,1.569),(.047,-.185,1.576),(.069,-.177,1.573),(.099,-.152,1.556)]],[.006,.011,.009,.002],'发眉',8)
    line([(s*.003,-.193,1.454),(s*.019,-.191,1.455),(s*.043,-.184,1.449),(s*.062,-.173,1.429)],[.005,.009,.008,.001],'发眉',8)
    line([(s*.106,-.129,1.61),(s*.119,-.119,1.573),(s*.129,-.097,1.503)],[.022,.02,.005],'发眉')
line([(x,-.193+.012*(x/.047)**2,1.422+.018*(x/.047)**2) for x in [i*.01175 for i in range(-4,5)]],[.001,.003,.003,.003,.0035,.003,.003,.003,.001],'唇色')
oval((0,-.179,1.396),(.029,.006,.012),'发眉')
oval((0,.011,1.548),(.14,.103,.155),'发眉',22,10)
loft([(1.59,.143,.151),(1.617,.15,.155),(1.662,.132,.148),(1.69,.09,.121)],'暗纹滚边',0,-.048,24)
group('Hat','Head')
def tilt(v,a,j):
    v.z-=(v.y+.055)*.275
    return v
loft([(1.605,.317,.302),(1.627,.328,.31),(1.69,.201,.19),(1.792,.05,.05),(1.808,.026,.024)],'斗笠',0,-.055,48,warp=tilt)
rim((0,-.055,1.621),.327,.308,.011,'篓骨',48,.085)
for r,z in [(.313,1.637),(.28,1.653),(.257,1.664),(.176,1.71),(.124,1.744),(.071,1.78)]:
    rim((0,-.055,z),r,r*.948,.0035,'竹篾',40,r*.26)
for j in range(24):
    a=j*tau/24
    line([(r*sin(a),-.055-r*.948*cos(a),z+.261*r*cos(a)) for r,z in [(.323,1.63),(.202,1.692),(.05,1.794)]],.003,'绳结',4)
loft([(1.771,.077,.076),(1.791,.059,.058),(1.818,.036,.035),(1.826,.02,.02)],'腰封',0,-.055,16,warp=tilt)
oval((0,-.055,1.825),(.023,.024,.021),'红缨')
# Bamboo pack. Alternating weave, staves and double-bound rim.
group('Basket','Chest')
loft([(.812,.154,.117),(.83,.166,.128),(1.024,.193,.139),(1.24,.225,.168),(1.262,.225,.166),(1.262,.207,.147),(1.19,.202,.143)],'竹篾',0,.268,30)
for j in range(17):
    t=j/16
    rim((0,.268,.831+.424*t),.167+.058*t,.129+.039*t,.006 if j%4 else .01,'篓骨' if j%4==0 else '斗笠',28)
for j in range(22):
    a=tau*j/22
    line([((.17+.058*t)*sin(a),.268-(.131+.04*t)*cos(a),.834+.415*t) for t in (0,.5,1)],.007,'篓骨',5)
for s in [-1,1]:
    strap=[(.162,.162,.918),(.208,.049,.958),(.205,-.089,1.013),(.158,-.145,1.114),(.141,-.15,1.224),(.144,-.102,1.285),(.15,-.024,1.321),(.16,.06,1.295),(.164,.16,1.213)]
    for d in [-1,1]:line([(s*(x+d*.008),y,z) for x,y,z in strap],.012,'篓骨' if d==1 else '斗笠',7)
group('Harvest','Chest')
for j,(x,y,z,lean) in enumerate([(-.146,.274,1.316,-.49),(.142,.323,1.309,.46),(-.036,.365,1.318,-.18),(.05,.218,1.314,.16)]):
    oval((x,y,z-.087),(.066,.066,.136),'萝卜',12,7,(0,lean,0))
    x+=.091*sin(lean)
    oval((x,y,z+.004),(.048,.048,.045),'红缨')
    for k in range(6):
        a=k*tau/6+j*1.9;h=.091+.031*sin(k*7+j);d=V((sin(a),cos(a),0));w=V((cos(a),-sin(a),0))
        start=V((x,y,z-.009));rows=[];vein=[]
        for t,r in [(0,.004),(.3,.015),(.57,.043),(.78,.04),(1,.004)]:
            v=start+d*(.135*t**1.5)+V((lean*.117*t,.025*t,h*(1.9*t-.9*t*t)))
            vein.append(v+V((0,0,.005)))
            rows.append([v+w*r,v+V((0,0,.009)),v-w*r,v-V((0,0,.005))])
        skin(rows,'菜叶' if k%3 else '叶脉')
        line(vein,[.005,.004,.003,.002,.001],'叶脉',4)

if __name__=='__main__':
    for name,(verts,faces,colors,weights) in chunks.items():
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(verts,[],faces)
        slots=list(dict.fromkeys(colors))
        for c in slots:mesh.materials.append(mats[c])
        for p,c in zip(mesh.polygons,colors):
            p.material_index=slots.index(c);p.use_smooth=len(p.vertices)<=4
        bm=bmesh.new();bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
        mesh.update()
        assert not mesh.validate(),name
        ob=bpy.data.objects.new(name,mesh);sc.collection.objects.link(ob)
        ob.parent=arm
        mod=ob.modifiers.new('Skin','ARMATURE');mod.object=arm
        for i,w in enumerate(weights):
            for key,value in ({w:1} if isinstance(w,str) else w).items():
                vg=ob.vertex_groups.get(key) or ob.vertex_groups.new(name=key)
                vg.add([i],value,'REPLACE')
    print('TRIS',sum(len(p.vertices)-2 for m in bpy.data.meshes for p in m.polygons))
    def pose(b,x=0,y=0,z=0):
        p=arm.pose.bones[b]
        p.rotation_euler=tuple(map(radians,(x,y,z)))
        p.keyframe_insert('rotation_euler',frame=f,group=b)
    anim=arm.animation_data_create()
    sc.frame_start=0;sc.frame_end=72
    for clip,length in [('待机',72),('赶集',28),('招呼',60)]:
        act=bpy.data.actions.new(clip);act.use_fake_user=True
        anim.action=act
        for f in range(0,length+1,2):
            a=tau*f/length;walk=clip=='赶集'
            wave=sin(a/2)**2 if clip=='招呼' else 0
            wave=min(1,wave*1.6)
            step=sin(a) if walk else 0
            hip=arm.pose.bones['Hip']
            hip.location=(.017*cos(a),0,-.031*step**2-.002) if walk else (0,0,-.004)
            hip.keyframe_insert('location',frame=f,group='Hip')
            pose('Hip',0,0,-4*step)
            pose('Chest',5+sin(a)*1.3 if not walk else 8+1.3*cos(2*a),-3*wave,7*step)
            pose('Head',-6+1.8*cos(2*a)+5*wave,-4*wave,(-3*step if walk else 6*sin(a))+19*wave)
            for s in [-1,1]:
                bend=max(0,s*cos(a))**2 if walk else 0
                lift=wave if s==1 else 0
                pose(B('Thigh'),-17*s*step-16*bend,0,s*2)
                pose(B('Calf'),34*bend)
                pose(B('Foot'),17*s*step-17*bend,0,4*s)
                pose(B('Arm'),-4+15*s*step-22*lift,-s*(3+1.5*sin(a)+56*lift),0)
                # Rotate forearm in shoulder space, palm facing out at the top of the greeting.
                p=arm.pose.bones[B('Forearm')]
                p.rotation_mode='QUATERNION'
                base=Quaternion((1,0,0),radians(-6-4*sin(a)))
                up=Quaternion((0,1,0),radians(18+16*sin(3*a))) @ Quaternion((1,0,0),.24)
                up=up @ Quaternion((0,0,1),pi/2) @ Quaternion((1,0,0),radians(-172))
                local=arm.pose.bones[B('Arm')].rotation_euler.to_quaternion().inverted() @ up
                p.rotation_quaternion=base.slerp(local,lift)
                p.keyframe_insert('rotation_quaternion',frame=f,group=p.name)
                pose(B('Palm'),12*sin(3*a)*lift,0,0)
        sc.frame_set(0)
    anim.action=bpy.data.actions['待机']
    sc.frame_set(0)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(Path('out/CS-123.blend').resolve()),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(Path('assets/CS-123.glb').resolve()),export_animation_mode='ACTIONS',
     export_force_sampling=True,export_yup=True,export_skins=True,export_animations=True,export_def_bones=True,
     export_format='GLB',export_cameras=False,export_lights=False)
