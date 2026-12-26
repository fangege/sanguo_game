"""Small props, rural production and roadside buildings. Run from gallery root."""
from country import *
import gzip
names="""驿路茶亭 换马厩 晾布棚 酱园棚 桥头亭 鱼市棚 田头草庐 河埠货棚 谷仓廊 渡口候船亭
长柄锄 铁齿耙 木柄镰 翻土铲 连枷 竹扫帚 双桶扁担 挑菜担 渔叉 木犁
晒豆架 挂网架 稻草垛 堆柴架 酱缸组 萝卜筐 莲蓬篮 瓜摊 茶叶筛 晒鱼架
青石井 竹篱门 拴马桩 路向木牌 驿路灯架 独轮车 平板货车 装粮车 木栈板 系船桩
木榻 茶桌 长凳 货柜 碗架 灶台 折屏 油灯 粮斗 账房柜台""".split()
def build(i):
    j=i-73
    def stick(x,y,z,a,b,d,r=.045,c=wood):
        pole((x,y,z),(a,b,d),r,c,'Wood',n=6)
    def plank(x,y,z,a,b,d,c=wood):box(x,y,z,a,b,d,c)
    def frame(w,d,h):
        for s in [-1,1]:
            for t in [-1,1]:
                plank(w*s/2,h/2,d*t/2,.15,h,.15,post)
                stick(w*s/2,h-.6,d*t/2,(w/2-.62)*s,h,d*t/2,.058)
            plank(0,h,d*s/2,w+.38,.16,.17,wood)
    if j<10:
        w,d,h=[(5,3,2.7),(6,3,3),(4,2,2.5),(5,3,2.8),(3,3,2.9),(5,2,2.4),(3,2,2.1),(5,3,3),(6,3,3.2),(4,3,2.7)][j]
        frame(w,d,h)
        # Two planes of overlapping battens, dark ridge and contrasting trim.
        for s in [-1,1]:
            for k in range(10):
                plank(0,h+.89-k*.088,s*(d+.98)*(.025+.05*k),w+.95,.125,(d+.98)*.056,pick(straw if j in [2,5,6] else ['515355','484b49','5c6061']))
            plank(0,h,s*(d+.98)*.5,w+1,.18,.1,post)
        plank(0,h+1,0,w+1.23,.16,.18,dark)
        if j==0:table(0,0,2,1,.76);lamp(-1.9,h,1.52)
        if j==1:
            for x in [-2,0,2]:plank(x,.68,0,.1,1.36,3)
            plank(0,.82,-1,5.8,.26,.59)
        if j==2:
            for k,c in enumerate([teal,linen,red]):box(k*1.14-1.14,1.57,-.39,1,1.88,.05,c,'Cloth')
        if j==3:
            for x in [-1.4,0,1.4]:urn(x,0,-.55,.47)
        if j in [4,9]:
            for s in [-1,1]:table(s*(w/2-.32),0,.41,d-.2,.45)
            if j==4:lamp(0,h,1.57)
            else:plank(0,1.35,-1.47,w,.22,.11)
        if j==5:table(0,0,4,.83,.68);tub(1,.68,0,.34,.21)
        if j==6:plank(0,1,-1,3,2,.09,ochre)
        if j==7:
            for x in [-1.7,-.9,1.56]:crate(x,0,-.76)
        if j==8:
            for n in range(8):plank(0,.2+n*.37,-1.5,6,.35,.12,brown[n%4])
            for x in [-1,1]:sack(x,0,0)
    elif j<20:
        if j in [16,17]:
            stick(-1.37,1.42,0,1.37,1.42,0,.06,ochre)
            for x in [-1.1,1.1]:
                for s in [-1,1]:stick(x,1.44,0,x,.32,s*.28,.015,rope)
                tub(x,0,0,.3,.43 if j==16 else .28)
                if j==17:
                    for k in range(6):spot((x+.16*sin(k),.31,.16*cos(k)),(.11,.2,.1),greens[k],'Grass',13)
        elif j==19:
            stick(-1.1,1,0,.75,.19,0,.071);stick(.75,.19,0,1.15,1.16,0,.06)
            plank(.67,.14,0,.89,.16,.28,steel);stick(.28,.42,0,.91,.72,0)
        else:
            stick(0,.05,0,0,1.8 if j!=12 else .84,0,.038,ochre)
            if j==10:plank(.17,.067,0,.42,.09,.19,steel)
            if j in [11,18]:
                plank(0,.22,0,.1,.07,.62,steel)
                for k in range(-2,3):stick(0,.22,k*.143,.18 if j==11 else 0,0,k*.143,.016,steel)
            if j==12:
                for k in range(8):stick(.067*k,.26-.005*k*k,0,.067*(k+1),.26-.005*(k+1)**2,0,.043-k*.004,steel)
            if j==13:plank(0,.21,0,.06,.42,.31,steel)
            if j==14:stick(0,1.77,0,.82,1,0,.061);stick(-.18,1.77,0,.12,1.77,0,.055,rope)
            if j==15:
                for k in range(-6,7):stick(0,.58,0,k*.04,0,0,.028,pick(straw))
    elif j<30:
        if j in [20,21,23,29]:
            for s in [-1,1]:plank(s*1.22,1,0,.1,2,.1)
            plank(0,1.88,0,2.78,.11,.11)
            for k in range(9):
                x=-1.05+k*.26
                if j==20:stick(x,1.86,0,x,.78+.19*sin(k),0,.09,pick(straw))
                if j==21:
                    stick(x,1.85,0,x,.41,0,.014,teal);stick(-1.2,.41+k*.155,0,1.2,.41+k*.155,0,.014,teal)
                if j==23:stick(-1.14,.11+k*.17,0,1.14,.11+k*.17,0,.095,pick(brown))
                if j==29:spot((x,1.56,0),(.11,.32,.067),'9a9386','Painted',13)
        elif j==22:
            turn(0,0,[(0,.8),(.65,1.1),(1.4,.74),(2.14,.1)],ochre)
            for k in range(13):stick(sin(k)*.98,.83,cos(k)*.98,0,2.21,0,.086,pick(straw))
        elif j==24:
            for x in [-.93,0,.93]:urn(x,0,0,.38)
        else:
            y=.68 if j==27 else 0
            if y:table(0,0,1.73,1.32,y)
            tub(0,y,0,.54,.11 if j==28 else .27)
            for k in range(11):
                a,b,c,col=[(.085,.24,.08,ivory),(.134,.08,.134,'72743d'),(.16,.17,.16,'577434'),(.13,.05,.13,'57612f')][j-25]
                spot((.36*sin(4*k),y+(.12 if j==28 else .29),.36*cos(4*k)),(a,b,c),col,'Grass',13)
    elif j==30:
        turn(0,0,[(0,.92),(.72,.92),(.77,1),(.89,1),(.89,.73),(.32,.73)],gray,'Stone',14)
        frame(2,.18,2.31);stick(0,2.29,0,0,.82,0,.02,rope);tub(0,.72,0,.23,.32)
    elif j in [31,32,33,34,39]:
        h={31:1.75,32:1.27,33:2.26,34:3,39:.74}[j]
        plank(0,h/2,0,.21,h,.21,post)
        if j==31:
            for k in range(10):plank(.15+k*.14,.72,0,.078,1.44,.09,ochre)
            for y in [.31,1.17]:plank(.75,y,0,1.56,.092,.13)
        if j in [32,39]:stick(0,h-.23,0,0,h-.23,.48,.075);plank(0,h,0,.33,.14,.33,dark)
        if j==33:
            for s in [-1,1]:plank(.26*s,h-.36+s*.19,.14,1.47,.31,.06,ochre)
        if j==34:plank(.29,h,0,1.45,.14,.12);lamp(.81,h,0)
    elif j<39:
        for k in range(9):plank(0,.59,.22*(k-4),1.27,.1,.2,wood)
        if j!=38:
            for s in [-1,1]:stick(.5*s,.51,-1,.5*s,.78,2.45,.061)
            for x in ([0] if j==35 else [-.76,.76]):
                for k in range(12):
                    t=k*pi/6;a=(x,.45+.434*sin(t),.434*cos(t))
                    stick(*a,x,.45+.434*sin(t+pi/6),.434*cos(t+pi/6),.052,dark)
                    stick(*a,x,.45,0,.025)
            if j==37:
                for z in [-.6,.02,.58]:sack(0,.64,z,.86)
    else:
        if j==40:table(0,0,2.13,1.24,.44);plank(0,.53,0,2,.15,1.19,linen);plank(-.79,.65,0,.38,.14,.8,ivory)
        if j==41:table(0,0,1.29,.81,.76);urn(0,.76,0,.13)
        if j==42:table(0,0,1.63,.37,.45)
        if j in [43,44]:
            for s in [-1,1]:plank(s*.89,1,0,.09,2,.52)
            for k in range(4):
                plank(0,.16+k*.53,0,1.8,.08,.52)
                for x in [-.57,0,.57]:
                    if j==43:plank(x,.38+k*.53,0,.47,.35,.4,brown[k])
                    else:turn(x,0,[(.2+k*.53,.08),(.39+k*.53,.21),(.39+k*.53,.18),(.25+k*.53,.066)],ivory,'Painted',7)
        if j==45:box(0,.41,0,1.58,.82,.86,gray,'Stone');plank(0,.28,.435,.44,.47,.07,coal);tub(0,.82,0,.33,.19,steel)
        if j==46:
            for x in [-.72,0,.72]:
                plank(x,.98,0,.72,1.96,.1,post);plank(x,1.04,.061,.59,1.58,.03,paper)
        if j==47:turn(0,0,[(0,.19),(.07,.19),(.11,.06),(.28,.06),(.36,.22)],gold);spot((0,.43,0),(.04,.11,.04),'ffbc46')
        if j==48:turn(0,0,[(0,.32),(.62,.54),(.62,.49),(.55,.48)],wood);turn(0,0,[(.53,.47),(.7,.12)],ochre,'Grain')
        if j==49:plank(0,.45,0,2.28,.9,.71);plank(0,.93,0,2.43,.11,.84,dark);plank(.55,1.03,0,.54,.08,.34,paper)
def export_pack():
    cat=Path('catalog.json');bb=Path('src/stream-bounds.json')
    rows=[r for r in json.loads(cat.read_text()) if r['folder']!='长沙乡村库'];bounds=json.loads(bb.read_text())
    for i,name in enumerate(names,73):
        key='CS-%03d'%i
        rnd.seed(i+25000);L.rng.seed(i*777);L.batches.clear();build(i)
        L.export(key)
        p=np.round(np.concatenate([a for ps,*_ in L.batches.values() for a in ps])*512)/512
        bounds[key]=[*p.min(0).tolist(),*p.max(0).tolist()]
        src=key+'.glb';Path('out/'+src+'.gz').write_bytes(gzip.compress(Path('assets/'+src).read_bytes(),mtime=0))
        group=['乡间棚亭','田间农具','物产与晾晒','驿路与运输','室内陈设'][(i-73)//10]
        rows.append(dict(id=key,name=name,version=1,folder='长沙乡村库',desc=group+' · '+name,check='近看陈设比例与轮廓，远处由共享简模替换。',themes=['classic'],usage=[dict(theme='classic',context='长沙府 · '+group,source=src)],references=[],previewDirection=[.51,.46,1],paletteLabels={}))
    cat.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
    bb.write_text(json.dumps(bounds,indent=1)+'\n')
if __name__=='__main__':export_pack()
