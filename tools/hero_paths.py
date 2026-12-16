"""Generate the hero ground mask in the heightfield's coordinates. No change to pathfinding."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
world=json.loads(Path("data/world.json").read_text())
def point(p):
    return (36+48*p[0]+24*(p[1]%2),36+41.56922*p[1])
road=Image.new("L",(3888,2112))
pen=ImageDraw.Draw(road)
for path in world["roads"]:
    pen.line([point(p) for p in path],255,9,joint="curve")
for site in world["sites"]:
    x,y=point(site["at"])
    r=15 if site["type"]=="city" else 10
    pen.ellipse((x-r,y-r,x+r,y+r),255)
road.filter(ImageFilter.GaussianBlur(2.1)).save("art/hero_paths.png")
