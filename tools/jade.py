"""Bake the Jade landscape in logical world coordinates before the campaign warp."""
import json, random, math, struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
import sys
data=Path(sys.argv[1]) if len(sys.argv)>1 else Path('data')
out=Path('game/themes/jade')
world=json.loads((data/'world.json').read_text())
height=np.fromfile(data/'height30.bin',dtype='<f').reshape(352,648)
S=8/3
W,H=3888,2112
def pt(q):return (36+48*q[0]+24*(q[1]%2),36+41.56922*q[1])
def sheet():return Image.new('L',(W,H))
rng=random.Random(1375)
rand,un,pick=rng.random,rng.uniform,rng.choice
roads=sheet()
pen=ImageDraw.Draw(roads)
for path in world['roads']:pen.line([pt(q) for q in path],255,11,joint='curve')
for site in world['sites']:
    x,y=pt(site['at'])
    pen.rectangle((x-34,y-25,x+34,y+25),255)
def scalar(q):
    return nd.map_coordinates(q,np.asarray(np.meshgrid(np.arange(H,dtype='f')/6,np.arange(W,dtype='f')/6,indexing='ij')),order=1,mode='nearest')
z=scalar(height)
lanes=np.asarray(roads)
fields=sheet()
furrows=sheet()
field,furrow=map(ImageDraw.Draw,[fields,furrows])
shade=sheet()
brush=ImageDraw.Draw(shade)
records=[]
def emit(x,y,kind,size=1,angle=None):
    if angle is None:angle=un(0,math.tau)
    records.append(struct.pack('<HHBBB',round(x*8),round(y*8),kind,round(size*85),round(angle%math.tau*40)))
    r=[3,3,3,3,3,2,2,2,2,1.8,4,4,4,4,4,4,4,4][kind]*size
    if kind not in [7,8]:
        brush.ellipse((x-r,y-r,x+r*1.25,y+r*1.12),151 if kind<7 else 114)
def flat(x,y,r):
    a,b,c=int(x),int(y),int(r)
    if a-c<2 or b-c<2 or a+c>=W or b+c>=H:return False
    h=z[b-c:b+c+1:2,a-c:a+c+1:2]
    return not lanes[b-c:b+c+1,a-c:a+c+1].any() and h.min()>.44 and h.max()-h.min()<.82 and fields.getpixel((a,b))==0
plots=0
# A different local orientation for each agricultural basin. Reserve the actual road network.
for site in world['sites']:
    if site['type']!='city':continue
    x,y=pt(site['at'])
    south=y>1090
    dry=x<1190 and y<660
    snow=x>2910 and y<365
    angle=un(-.65,.65)
    a,b=math.cos(angle),math.sin(angle)
    step=pick([16,18,19])
    population=0
    # Residential streets outside the north and south wall, leaving deployment lanes open.
    for sign in [-1,1]:
        for dx in [-26,-14,-2,10,22]:
            px,py=x+dx,y+sign*32
            if flat(px,py,5) and rand()<.88:
                emit(px,py,pick([10,11,12]),un(.84,1.04),pick([0,math.pi]))
                population+=1
                pen.rectangle((px-5,py-5,px+5,py+5),255)
    lanes=np.asarray(roads)
    for ring in range(2,7):
        for i in range(-ring,ring+1):
            for j in range(-ring,ring+1):
                if max(abs(i),abs(j))!=ring:continue
                xx=x+(i*a-j*b)*step
                yy=y+(i*b+j*a)*step*.87
                if not flat(xx,yy,7):continue
                if ring<4 and population<9 and rand()<.42:
                    emit(xx,yy,10+int(rand()*3),un(.84,1.18),angle+pick([0,math.pi*.5]))
                    population+=1
                elif rand()<(0.06 if snow else .13 if dry else .88 if ring<5 else .32):
                    w=step*.47
                    h=step*.398
                    crop=pick([1,1,2,3,4,5] if not south else [2,3,3,4,5,5])
                    def coord(u,v):return (xx+u*a-v*b,yy+(u*b+v*a)*.87)
                    poly=[coord(u,v) for u,v in [(-w,-h),(w,-h),(w,h),(-w,h)]]
                    # Subpixel coverage preserves straight fine rows across diagonals.
                    left,top=round(xx)-14,round(yy)-14
                    def corners(poly):return [((u-left)*4,(v-top)*4) for u,v in poly]
                    stamp=Image.new("L",(112,112))
                    draw=ImageDraw.Draw(stamp)
                    draw.polygon(corners(poly),fill=255)
                    area=stamp.resize((28,28),Image.Resampling.BOX)
                    fields.paste(crop*42,(left,top,left+28,top+28),area)
                    draw.polygon(corners(poly),fill=45,outline=149,width=3)
                    for k in range(1,7):
                        u=w*(k/3.5-1.)
                        draw.line(corners([coord(u,-h+1),coord(u,h-1)]),fill=245,width=4)
                    furrows.paste(stamp.resize((28,28),Image.Resampling.BOX),(left,top),area)
                    plots+=1
                elif ring<=4 and rand()<.045:emit(xx,yy,13 if dry or rand()<.37 else 14,un(.82,1.1),angle)
    brush.ellipse((x-19,y-17,x+19,y+17),118)
# Grade fields away from cliffs, slopes and navigable water.
mask=np.asarray(fields).copy()
mask[(z<.38)|(lanes>0)]=0
rows=world["grid"]["rows"]
for iy,row in enumerate(rows):
    for ix,t in enumerate(row):
        if t=='~':continue
        x,y=pt((ix,iy))
        snow=x>2900 and y<380
        dry=x<1230 and y<670
        palm=x>1510 and y>1470
        timber=t in 'fF'
        count=(52 if timber else 18 if t in 'hm' else 7)
        phase=un(0,6.28)
        for k in range(count):
            u,v=((k%7+rand())/7-.5, (k//7+rand())/8-.5) if timber else (un(-.48,.48),un(-.48,.48))
            xx,yy=round(x+u*47),round(y+v*42)
            if not (12<xx<W-12 and 12<yy<H-12) or lanes[yy,xx] or mask[yy,xx]:continue
            if t not in 'mfF' and u*u+v*v<.081:continue
            ht=z[yy,xx]
            if ht<.06:continue
            size=un(.62,1.23)
            if ht<.46:
                if rand()<.4:emit(xx,yy,8,size)
                continue
            if ht>8.6 or dry:
                if rand()<.47:emit(xx,yy,6,size*(2.18 if ht>8 else .57))
                if dry and rand()<.09:emit(xx,yy,7,size)
                continue
            if timber and math.sin(phase+u*6)+math.cos(phase*.5+v*5)<-1.28:continue
            if not timber and ht<4. and rand()<.40:
                emit(xx,yy,7,size)
                continue
            kind=3 if snow else 5 if palm and rand()<.65 else 4 if ht>4 or rand()<.31 else pick([0,0,1,1,2])
            emit(xx,yy,kind,size*(.77 if not timber and ht<4 else 1))
            if kind in [0,1,2] and rand()<.15:emit(xx+2,yy-2,9,size*.65)
# Three texture channels for contact occlusion, crop zoning and individual crop rows.
soft=shade.filter(ImageFilter.GaussianBlur(2.4))
furrows=Image.fromarray(np.where(mask>0,np.asarray(furrows),0).astype('uint8'))
layers=Image.merge('RGB',(soft,Image.fromarray(mask),furrows))
layers.save(out/'districts.bin',format='PNG',compress_level=8)
(out/'sites.bin').write_bytes(b''.join(records))
print(plots,"plots",len(records),"instances")
