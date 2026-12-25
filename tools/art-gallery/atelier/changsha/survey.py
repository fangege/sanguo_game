"""Changsha relief inputs: run in tools/art-gallery with CS_DATA pointing to the GeoTIFFs."""
import numpy as np, rasterio, scipy.ndimage as nd, os, hashlib
from pathlib import Path
from rasterio.merge import merge
from rasterio.windows import from_bounds
from scipy.interpolate import splprep, splev
from PIL import Image,ImageDraw
D=Path(os.environ['CS_DATA'])
B=(112.81,28.07,113.13,28.34)
# Work on a 2304 x 2160 canvas. Handpicked control points use half resolution, NW origin.
def raster(name,shape):
    with rasterio.open(D/name) as ds:
        return ds.read(1,window=from_bounds(*B,ds.transform),out_shape=shape,resampling=rasterio.enums.Resampling.mode)
ds=[rasterio.open(D/f'{i}.tif') for i in [112,113]]
h=merge(ds,bounds=B)[0][0]
for f in ds:f.close()
land=raster('cover.tif',(2160,2304))
past=raster('history.tif',(1080,1152))==1
w=land==80
yy,xx=np.ogrid[:2160,:2304];X=xx*.5;Z=yy*.5
# close gaps across bridges; retain main stems and islands, discard lake impoundments.
w=nd.binary_closing(w,iterations=5,border_value=0)
w[:6]=w[6];w[-6:]=w[-7];w[:,:6]=w[:,6:7];w[:,-6:]=w[:,-7:-6]
labs,n=nd.label(w)
w=np.isin(labs,[labs[2*y,2*x] for x,y in [(553,388),(752,388),(934,777),(902,196),(443,126),(458,954),(1054,977),(380,805),(1067,680)] if labs[y*2,x*2]>0])
w[(X>990)&(Z>239)&(Z> -1.03*(X-1011)+238)&(Z<349)&(X>1020-0.64*(Z-240))]=False
w[(X>763)&(X<830)&(Z>364)&(Z<424)]=False
w[(X>551)&(X<605)&(Z>232)&(Z<265)&(X>557+(Z-245)*.61)]=False
# Downstream Laodao paleochannel. Reference historic extent and pre-cut southern bend.
im=Image.fromarray(w.astype('uint8')); pen=ImageDraw.Draw(im)
def trace(width,pts):
    path=splev(np.linspace(0,1,700),splprep(np.asarray(pts).T,s=0,k=min(3,len(pts)-1))[0])
    pen.line(list(map(tuple,np.rint(np.array(path).T*2).astype(int))),fill=1,width=round(2*width))
old=[(612,248),(606,246),(595,251),(585,258),(582,271),(587,291),(587,307),(584,316),(574,323)]
print('Old reach sampled against GSW:',[(p,bool(past[p[1],p[0]])) for p in old])
trace(6.6,old)
# Bridge and shallows corrections. Narrow tributaries generalized along classified water traces.
trace(4.5,[(770,307),(778,267),(806,208),(838,188),(874,179),(910,191),(930,210),(965,218),(1007,232),(1036,211),(1057,201),(1078,131),(1105,113),(1153,108)])
trace(4.1,[(1050,618),(1069,640),(1077,663),(1055,678),(1015,663),(980,672),(947,702),(931,741),(934,796),(970,849),(987,902),(1026,943),(1083,987),(1155,981)])
trace(3.2,[(501,813),(465,809),(450,816),(430,803),(413,809),(391,802),(363,816),(344,834),(333,867),(339,915),(316,932),(282,963),(235,1017),(195,1044),(159,1083)])
trace(2.6,[(525,516),(492,511),(473,501),(446,504),(425,520),(394,546),(360,553),(307,556),(281,578),(248,591),(235,618),(224,645),(185,638),(152,633),(112,638),(78,628)])
trace(2.2,[(845,588),(824,608),(821,627),(810,641)])
w=np.array(im)>0
w=nd.gaussian_filter(w.astype('f'),2.1)>.31
w=nd.binary_dilation(w,iterations=2)
lab,n=nd.label(w); w=np.bincount(lab.ravel())[lab]>1200;w&=lab>0
print('river components',sorted(np.bincount(nd.label(w)[0].ravel()))[-10:])
# Reduce modern surface clutter, limit erosion of continuous wooded ridges.
urban=nd.gaussian_filter((land==50).astype('f'),14)
urban=nd.zoom(urban,(972/2160,.5),order=1)
level=nd.percentile_filter(h,20,size=9)
base=nd.grey_opening(level,size=13)
built=nd.gaussian_filter(base,4.6)
relief=nd.gaussian_filter(nd.median_filter(h,3),1.25)
blend=np.clip(urban*1.6,0,1)*np.clip((135-relief)/65,0,1)
a=relief*(1-blend)+built*blend
a=np.maximum(a,28.7)
# Cartesian grid, north at top, located in the original field, no invented peaks.
z,x=np.mgrid[0:1080:1081j,0:1152:1153j]
e=nd.map_coordinates(a,[z*.9-.5,x-.5],order=1,mode='nearest')
dist=(nd.distance_transform_edt(~w)-nd.distance_transform_edt(w))*.5
dist=nd.map_coordinates(nd.gaussian_filter(dist,1.3),[2*z-.5,2*x-.5],order=1,mode='nearest')
# Ground elevation at the water plane is a display datum, not a reconstruction of river stage.
delta=e-27
delta=np.minimum(delta,1.5+np.maximum(0,dist)*2.65+np.maximum(0,dist-9)**2*.18)
delta=np.where(dist>=0,delta*np.minimum(1,dist*.36),np.maximum(-4,dist*1.55))
np.savez_compressed(D/'model.npz',delta=delta,dist=dist)
from skimage.measure import find_contours
im=Image.fromarray(np.where((dist<=0)[:,:,None],[38,146,197],np.clip(delta[:,:,None]*[.63,.43,.6]+[95,139,79],0,255)).astype('uint8'))
pen=ImageDraw.Draw(im)
for el in range(40,361,20):
    for line in find_contours(delta,el-27):
        pen.line([(x,y) for y,x in line],fill=(27,66,45),width=1)
im.save(D/'survey.png')
