shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform float flow;
uniform bool moat=false;
uniform bool boundary=false;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 float z=p.y;
 float center=.775-2.075*cos(z*.314159)+sin(z*.314159)*(.77*cos(z*.142)+.22*sin(z*.83));
 float radius=3.22+.36*sin(z*.271)+.17*cos(z*.737);
 if(moat){center=.775;radius=3.74;}
 if(boundary){
  center=62.8+1.65*sin(z*.16)+.74*cos(z*.31);
  radius=1.98+.37*sin(z*.36);
 }
 float x=p.x-center;
 vec2 a=texture(detail,vec2(x*.044,(z-flow*.43)*.014)).rg;
 vec2 b=texture(detail,vec2(x*.192,(z-flow*1.15)*.565)+a*.084).gb;
 float edge=abs(x)/radius;
 float sand=smoothstep(.25,1.04,edge+.16*(a.x-.5));
 vec3 blue=mix(vec3(.046,.278,.383),vec3(.29,.516,.465),sand);
 if(moat){blue=mix(vec3(.065,.244,.262),vec3(.153,.40,.37),sand);}
 float foam=smoothstep(.85,1.08,edge+.1*b.x)*smoothstep(.35,.76,a.y);
 float line=sin((z-flow*.69)*13.+a.x*13.+b.y*3.5+x*.74);
 float ripple=smoothstep(.81,1.,line)*smoothstep(.46,.67,b.y*.68+a.y*.32);
 ALBEDO=mix(blue*(.845+.29*a.x+.095*b.y),vec3(.775,.865,.731),foam*.76+ripple*.53);
 NORMAL=normalize(NORMAL+vec3(b.x-.5,b.y-.5,a.x-.5)*.1);
 if(boundary)ALBEDO=mix(ALBEDO,vec3(.49,.445,.299),smoothstep(.97,1.14,edge+.045*b.y));
 EMISSION=vec3(.009,.021,.038); ROUGHNESS=.66;
}
