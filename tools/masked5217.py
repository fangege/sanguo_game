"""Offline assembler for the private V1.10 medium roster (not a runtime overlay).
Usage: python tools/masked5217.py V110_GLBS DESTINATION
"""
import argparse
from pathlib import Path
from math import pi, sin, cos
import numpy as np
from scipy.spatial.transform import Rotation
import figurines5216 as rig


def hood(k, side):
    g = rig.Geo()
    fabric = rig.rgb({43:'af7451',44:'70535a',45:'966e52',46:'ca9062',
                      49:'aa6e46' if side < 0 else '976950'}[k])
    # Open shell wound from the right cheek around the nape to the left.
    # Levels in mm: height, breadth, aperture, peak depth, nape, shading
    profile = [
        (-157,126,0,146,-105,.51),(-122,157,72,153,-126,.75),
        (-87,181,137,166,-142,.94),(-58,184,151,180,-150,.98),
        (-24,178,141,194,-154,.96),(14,162,112,206,-156,1),
        (57,149,68,214,-153,1.01),(94,135,26,218,-142,1.04),
        (110,128,0,219,-134,1.01),(152,105,0,153,-105,1.06),
        (185,70,0,96,-68,1.04),(203,33,0,55,-33,.98),(210,0,0,16,16,.86)]
    rim, rows = [], []
    g.tag = 'ce8859'
    for y,w,o,z,back,b in profile:
        quarter = [(o,z,.69),(.74*o+.26*w,z*.94,1.05),
                   (.35*o+.65*w,z*.72,1.),(.14*o+.86*w,z*.53,.89),
                   (w,45 if w else z,.97),(.982*w,back*.22,.88),
                   (.85*w,back*.60,1),(.57*w,back*.895,.92),
                   (.29*w,back*.97,.98),(0,back,1)]
        rows.append([g.pt(x,y,t,fabric*b*a) for x,t,a in
                     quarter+[(-x,t,a) for x,t,a in quarter[-2::-1]]])
        if len(rows)<=9:
            rim.append((o,y,z))
    g.grid(rows)
    # Black fabric inside the opening. The slit accents use four triangles.
    rows=[]
    for j in range(4):
        g.tag = ['211921','141522','141522','211921'][j]
        rows.append([g.pt(x*(1-j*.066),y*.96**j,z+(79-z)*j/3,
                          ['503021','22171a','100e16','0e0a10'][j])
                     for x,y,z in rim+[(-x,y,z) for x,y,z in rim[-2:0:-1]]])
    g.grid(rows,back=True,loop=True)
    center=g.pt(0,0,74,'100b14')
    for i,v in enumerate(rows[-1]):
        g.f.append([center,rows[-1][i-1],v])
    g.tag='fixed'
    for s in (-1,1):
        pts=[g.pt(x*s,y,108,col) for x,y,col in
             [(22,6,'b17442'),(55,19,'ffe8ba'),(77,21,'e7a665'),(53,3,'ffda9a')]]
        if s>0: pts.reverse()
        g.f.extend([[pts[0],pts[1],pts[2]],[pts[2],pts[3],pts[0]]])
    # Folds run diagonally around the lower half of the opening.
    g.tag='914a37'
    rows=[]
    for y,w,d,drop,val in [(-145,45,138,-20,.37),(-110,97,148,-33,.72),
                           (-94,115,150,-28,1),(-86,117,142,-27,.55),
                           (-59,125,156,-18,1.03),(-47,125,148,-13,.66),
                           (-22,119,158,3,1.16),(-6,112,152,20,.87),
                           (-4,111,140,20,.52)]:
        rows.append([g.pt(w*t,y-drop*abs(t),d-(d-88)*abs(t)**1.62,
                          rig.rgb('a12835')*val*(1-.69*abs(t))*(1-.13*sin(9*t)))
                     for t in np.linspace(-1,1,11)])
    g.grid(rows)
    # Rolled stitched edge, shaded center seam and folded mantle.
    g.tag={43:'412a29',44:'ba061d',45:'242b3d',46:'e8f1fa',49:'e8f1fa'}[k]
    line=rim+[(-x,y,z) for x,y,z in rim[-2::-1]]
    rig.tube(g,[(x,y,z,5) for x,y,z in line],{44:'d6ad64',45:'d39155'}.get(k,'e4ae76'),6)
    g.tag={44:'eb2639',49:'b8cbe4'}.get(k,'211921')
    rig.tube(g,[(0,y,z,2.3) for y,_,_,z,_,_ in profile[8:]],'69402b',5,axis=(1,0,0))
    seam=len(g.v)
    g.tag='ce8859'
    rows=[]
    for y,w,d,tip,b in [(-203,268,217,102,.68),(-196,265,219,100,1.1),
                         (-172,241,203,72,.97),(-148,219,195,52,.62),
                         (-150,201,211,37,1.16),(-129,193,203,33,.82),
                         (-121,174,189,28,.51),(-110,178,190,23,1.06),
                         (-98,152,171,24,.84),(-111,119,137,24,.48)]:
        rows.append([g.pt(w*sin(t),y-tip*max(cos(t),0)**6+5*sin(t*3),
                          14+d*cos(t),fabric*b*(.93+.07*cos(7*t))) for t in np.arange(24)*pi/12])
    g.grid(rows,loop=True)
    return g,seam


def select(m,k,mi,helmet=False):
    keep=np.ones(len(m['POSITION']),bool)
    for ix in rig.groups(m):
        x,y,z=m['POSITION'][ix].mean(0)*1000
        if k==49:
            remove=abs(x)>1000 and y>1340
        elif k==48:
            remove=helmet and abs(x)<190 and y>2480 and z<350
        elif k==47:
            remove=abs(x)<172 and y>(2440 if mi==2 else 2390) and z<320
        else:
            remove=abs(x)<200 and y>{43:1395,44:1480,45:1470,46:1470}[k] and z<350
        keep[ix]=remove if helmet else not remove
    f=m['f']
    a={key:arr[keep] for key,arr in m.items() if key!='f'}
    a['f']=(np.cumsum(keep)-1)[f[keep[f].all(axis=1)]]
    a['_DYE']=a['COLOR_0'].copy()
    return a


def join(m,a):
    a['f']+=len(m['POSITION'])
    return {key:np.concatenate([m[key],a[key]]) for key in m}


def helm_transform(v,k):
    return (v-[0,2606,41])*.94+[0,2554,69] if k==47 else v


def build(k,source,helm):
    doc,data,ms=rig.read(k,source)
    for mi in range(3):
        m=select(ms[mi],k,mi)
        if k==47:
            a=select(helm[mi],48,mi,True)
            a['POSITION']=helm_transform(a['POSITION']*1000,k)/1000
            a['JOINTS_0'][:]=[2,0,0,0]
            a['WEIGHTS_0'][:]=[1,0,0,0]
            m=join(m,a)
        if mi==(1 if k<47 else 0):
            for side in ([-1,1] if k==49 else [0]):
                if k in (47,48):
                    # Old skin and lip preset IDs now address the leather hinge tabs.
                    g=rig.Geo()
                    for s in (-1,1):
                        g.tag='914a37'
                        rig.roundform(g,(145*s,2544,94),(19,46,19),'874128',8,4)
                        g.tag='ce8859'
                        rig.roundform(g,(163*s,2549,94),(5,11,11),'dda260',8,4)
                    seam=len(g.v)
                else:
                    g,seam=hood(k,side)
                v,n,c,f=g.geo()
                if side:
                    rot=Rotation.from_euler('y',-side*1.039)
                    v=rot.apply((v-[0,-6,37.5])*[.936,.925,.927])+[1254*side,1488,17-320*side]
                    n=rot.apply(n)
                elif k in (47,48):
                    v=helm_transform(v,k)
                else:
                    v+=[0,1604,0]
                j=2 if not side else 4 if side<0 else 8
                joint=np.tile([j,0,0,0],(len(v),1))
                if not side:
                    joint[seam:,0]=1
                dye=np.array([rig.linear(t) if t!='fixed' else [-1]*3 for t in g.tags])
                m=join(m,dict(POSITION=v/1000,NORMAL=n,COLOR_0=c,f=f,
                              JOINTS_0=joint,WEIGHTS_0=np.tile([1,0,0,0],(len(v),1)),_DYE=dye))
        assert len(m['POSITION'])<65536 and m['f'].max()<len(m['POSITION'])
        rig.save(doc,data,m,mi,k)
        doc,data,ms=rig.read(k,rig.out)
    print(k,sum(len(m['f']) for m in ms))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('dest',type=Path)
    args=parser.parse_args()
    rig.out=args.dest
    assert rig.out.resolve()!=args.source.resolve()
    rig.out.mkdir(parents=True,exist_ok=True)
    helm=rig.read(48,args.source)[2]
    assert sum(len(m['f']) for m in helm)==24693
    for k in range(43,50):
        build(k,args.source,helm)
