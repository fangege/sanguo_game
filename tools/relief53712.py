"""Bake the campaign's regional elevation, in game units. Run from repo root.
Uses the actual odd-row map, not a geographical projection. numpy + scipy.
The old local relief stays separate so shore masks and passes keep their shape.
"""
from pathlib import Path
import json
import numpy as np
from scipy.interpolate import RectBivariateSpline
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

world = json.loads(Path("data/world.json").read_text())
dy = np.sqrt(.75)
row, col = np.indices((352, 648))
x, y = (col - 6) / 8., (row - 6) / (8 * dy)
coords = np.stack((x, y*dy), axis=-1)
local = np.fromfile("data/height30.bin", "<f4").reshape(x.shape)

def point(p):
    u,v = p
    return np.array([u + .5*(v%2), v*dy])

def ramp(t):
    t = np.clip(t,0,1)
    return t*t*(3-2*t)

def blend(a,b,t):
    return a+(b-a)*t

def sample(field, p):
    return map_coordinates(field, [p[:,1]*8+6,p[:,0]*8+6],order=1)

# Cross-sections in grid columns, north to south. Basin floors and mountain
# fronts are deliberately wider than the real ones to accommodate formations.
cols = [0,10,16,20,24,28,32,36,40,44,48,52,56,60,65,72,81]
rows = [0,5,8,11,14,17,19,21,24,26,28,31,34,37,41,46,51]
heights = [
 [17,16,16,16,15,14,14,15,15,14,11,6,5,3,2,3,5],
 [18,15,15,16,15,13,13,14,13,11,8,2,1,1,1,1,2],
 [21,18,14,15,14,14,11,10,10,9,3,1,.6,0,0,0,0],
 [29,24,21,16,14,15,12,11,10,9,1,.6,.3,0,0,0,0],
 [34,34,29,21,15,13,10,9,7,6,1,.5,.3,.5,0,0,0],
 [37,36,31,24,15,10,6,4,3,1.8,.7,.4,.2,.1,0,0,0],
 [38,37,32,23,17,11,9,8,4,2,.8,.5,.3,0,0,0,0],
 [38,37,34,25,16,11,6,5,2,1,.7,.5,.3,.2,0,0,0],
 [37,38,33,20,6,5,5,4,1,.6,.45,.3,.15,.1,0,0,0],
 [36,36,31,17,4.4,4,3,3,1,.6,.5,.3,.2,.1,0,0,0],
 [34,32,28,17,5,4,3,5,2,.8,.5,.4,.6,.2,0,0,0],
 [29,25,20,17,14,12,11,8,4,2,2,1,1,.3,0,0,0],
 [23,21,17,16,15,14,12,6,4,4,4,2,1,0,0,0,0],
 [18,18,15,13,12,10,6,3,1,1,.2,0,0,0,0,0,0],
 [14,12,12,11,8,5,2,.3,0,0,0,0,0,0,0,0,0],
 [12,10,9,8,6,4,1,0,0,0,0,0,0,0,0,0,0],
 [10,8,8,6,5,3,1,0,0,0,0,0,0,0,0,0,0],
]
base = RectBivariateSpline(rows,cols,heights)(y[:,0],x[0])
def range_line(amplitude,width,line):
    pts = np.array(line)*[1,dy]
    distance = np.full_like(x, 100.)
    for a,b in zip(pts,pts[1:]):
        u,v = b-a
        t = np.clip(((x-a[0])*u+(y*dy-a[1])*v)/(u*u+v*v),0,1)
        distance = np.minimum(distance,np.hypot(x-a[0]-t*u,y*dy-a[1]-t*v))
    fold = .84+.12*np.sin(1.7*x+.6*y)+.11*np.sin(2.2*y-.9*x)
    return amplitude*fold*np.exp(-.5*(distance/width)**2)

# Qilian, Hengduan, Qinling, Daba, Taihang, Wu, Nanling and Wuyi.
for ridge in [
 (6,1.12,[(9,9),(15,11),(20,13),(23,16)]),
 (6,.91,[(18,20),(17,26),(18,29),(16,32)]),
 (6,.71,[(26,19),(31,19),(36,19),(39,19.5),(42,20)]),
 (5,.74,[(25,21),(29,22),(32,23),(35,23),(37,24)]),
 (4,.78,[(49,5),(46,9),(45,12),(44,15)]),
 (5,.83,[(38,23),(37,25),(37,28),(39,31)]),
 (4,.78,[(39,34),(44,34),(47,34.4),(50,35)]),
 (3,.79,[(52,33),(55,31),(58,29)])]:
    base += range_line(*ridge)
base = np.maximum(0,base)
# The plateau has subdued, broad undulations instead of a perfectly flat lid.
base += ramp((base-16)/15)*(1.3*np.sin(.85*x+.57*y)+.8*np.sin(1.41*y-.9*x))

# River profiles, indexed in the order of world.rivers. Keep common nodes
# identical at the Han/Yangtze confluence. Lower reaches meet the sea at zero.
profiles = [
 [(0,18),(3,12),(7,8),(10,5.4),(14,3.8),(19,2.95),(23,2.6),(26,1.6),(30,.77),(33,.61),(36,.48),(37,.45),(43,.28),(49,.15),(55,0)],
 [(0,20),(5,14),(10,11.8),(16,10.5),(23,9),(27,8.2),(31,6.6),(33,4.3),(35,2.6),(38,1.4),(44,.73),(50,.27),(53,0)],
 [(0,5.6),(4,4.4),(9,1.8),(12,1.1),(17,.48),(18,.45)],
 [(0,5),(4,2.3),(10,.86),(14,.2),(16,0)],
 [(0,.87),(7,.5),(12,.23),(16,0)]]
points,level = [],[]
for path,profile in zip(world["rivers"],profiles,strict=True):
    knots,values = np.array(profile).T
    assert knots[-1]==len(path)-1
    for i,(a,b) in enumerate(zip(path,path[1:])):
        for t in np.linspace(0,1,17):
            points.append(blend(point(a),point(b),t))
            level.append(np.interp(i+t,knots,values))
channel = cKDTree(points)
dist,nearest = channel.query(coords)
line = gaussian_filter(np.array(level)[nearest],1.28)
# Sea and estuary. Taper gently to zero on the inland side of coastal tiles.
sea = [point([i,j]) for j,row_text in enumerate(world["grid"]["rows"]) for i,c in enumerate(row_text)
       if c=="~" and (i>=55 or j>=39 or (j>=36 and i>=49))
       and channel.query(point([i,j]))[0]>.75]
coast = cKDTree(sea).query(coords)[0]
base *= ramp((coast-.68)/1.8)
base = blend(line,base,ramp((dist-.52)/1.45))
# Two delicate lake basins are painted on the land surface.
for u,v,lev in [(42.4,27.1,.60),(51.7,28.2,.35)]:
    base = blend(base,lev,ramp((1.95-np.hypot(x-u,y-v))/.92)*ramp((dist-.62)/.6))
# Hold foundations level, easing into the surrounding contour. Don't carry
# the terrace out into a navigable river or change an existing water mask.
for city in world['sites']:
    p = point(city['at'])
    h = sample(base,p[None])[0]
    width,depth = (.60,.46) if city['type']=='city' else (.34,.30)
    d = np.maximum(abs(x-p[0])-width,abs(y*dy-p[1])-depth)
    weight = (1-ramp(d/.82))*ramp((dist-.36)/.3)*ramp((local+.15)/.48)
    base = blend(base,h,weight)
# Restore a constant cross-section near the thalweg, including curved bends.
base = blend(line,base,ramp((dist-.30)/.26))
base = gaussian_filter(base,.68)
base = np.maximum(0,base)
if __name__=="__main__":
    # IEEE 754 binary16, little endian. Do not quantize river falls to whole units.
    base.astype('<f2').tofile('data/relief.bin')
    for path in world["rivers"]:
        data = sample(base,np.array([point(p) for p in path]))
        print('reach',data[0],data[-1],'largest rise',np.diff(data).max())
    for site in world['sites']:
        if site['type']=='city':
            print(site['name'],round(float(sample(base,point(site['at'])[None])[0])+.72,2),end='  ')
    print()
