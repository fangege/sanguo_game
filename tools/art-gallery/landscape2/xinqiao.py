"""Apply the V1.93.1 backdrop correction to a V1.93.0 script or offline build."""
from pathlib import Path
import sys,json
edits=[
("c=mix(lvSky,mix(c,lvSky,clamp(mist+.015,.12,.97)),lvRange);","""// Only distant fragments can contribute. Fade their opacity, not their colour.
   if(fogD<2.45)discard;
   c=mix(c,lvSky,clamp(mist+.015,.12,.97));
   alpha=lvRange*smoothstep(2.45,3.55,fogD);"""),
("const m=new e5(g,paints.get(flags));m.name=label;", """const m=new e5(g,paints.get(flags));m.name=label;
   if(m.material.defines.RANGE){
    m.material.transparent=true
    m.material.forceSinglePass=true
    m.material.depthWrite=false
    m.renderOrder=m.material.defines.LEAF?-3:-4
    m.frustumCulled=false
   }"""),
("for(let k=0;k<4;k++){ridge(k,0);ridge(k,1)}","for(let layer=1;layer>=0;--layer)for(let k=0;k<4;k++)ridge(k,layer)"),
("for(const [m] of units)if(m.material.defines.RANGE)m.visible=U.lvRange.value>.001","""for(const [m] of units)if(m.material.defines.RANGE){
   m.visible=U.lvRange.value>.001
   // Root is in survey units. Keep the horizon centred on the actual camera.
   m.position.set(U.lvEye.value.x,0,U.lvEye.value.z)
  }""")
]
def apply(src):
    for before,after in edits:
        assert src.count(before)==1, before
        src=src.replace(before,after)
    assert src.count("V1.93.0")==3
    return src.replace("V1.93.0","V1.93.1")
if __name__=="__main__":
    Path(sys.argv[2]).write_text(apply(Path(sys.argv[1]).read_text()))
    if len(sys.argv)>3:
        Path(sys.argv[3]).write_text(json.dumps(edits))
