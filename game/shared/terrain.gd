extends RefCounted
# Four ground types; water and impassable peaks are separate traversal constraints.
const NAMES=["平地","丘陵","山地","沼泽","水域","绝壁"]
const PACE=[60.,60.,60.,60.,100.,90.,40.]
const FACTORS=[
 [1.,1.25,1.8,1.6],[1.,1.25,1.8,1.6],[1.,1.25,1.8,1.6],[1.,1.25,1.8,1.6],
 [1.,1.6,2.8,2.5],[1.,1.5,2.6,2.3],[1.,1.8,3.,3.2]]
const OFFICER_PACE=120
const WATER=180.
const ROAD=.68
static func classify(s,p):
 var t=s.cells[p]
 if t=="~":return 4
 if t in ["m","F"] and p not in s.cities:return 5
 if t=="m":return 2
 if t=="h":
  return 2 if s.links[p].any(func(n):return s.cells[n]=="m") else 1
 if t=="s":return 1
 # Wetlands follow the middle/lower Yangtze and southern inland lakes.
 var x=p%s.w
 var y=int(p/s.w)
 if t in [".","g","f"] and p not in s.cities and x>=28 and x<=58 and y>=17 and y<=35:
  var wet=s.links[p].filter(func(n):return s.cells[n]=="~").size()
  if wet>0 and (wet>=2 or (x*13+y*17)%5<2):return 3
 return 0
static func score(mix,t):
 t=clampi(t,0,3)
 var v=INF
 for k in mini(mix.size(),7):
  if mix[k]>0:v=minf(v,PACE[k]/FACTORS[k][t])
 if v<INF:return v
 # Seven empty slots represent an officer party. An unspecified route
 # (no roster at all) still uses the ordinary terrain costs.
 var base=OFFICER_PACE if mix.size()==PACE.size() else PACE[0]
 return base/FACTORS[0][t]
static func tactical(k,t):
 if t in ["平地","平原","桥梁","浅河","主城","碉堡"]:return 1
 if t=="山峰":return 999
 if t in ["丘陵","树林"]:return 3 if k in [4,5,7] else 2
 if t in ["山地","沼泽"]:return 5 if k in [4,7] else 4 if k==5 else 2
 return 1
static func texture(s):
 # UVs follow the original (unwarped) campaign coordinates.
 var img=Image.create(324,176,false,Image.FORMAT_RGBA8)
 for y in img.get_height():
  for x in img.get_width():
   var p=s.nearest(Vector2((x+.5)*4.5-13.5,(y+.5)*4.5-13.5))
   var t=s.terrain_at(p)
   img.set_pixel(x,y,Color(float(t==1),float(t==2 or t==5),float(t==3),float(p not in s.frontier)))
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)
