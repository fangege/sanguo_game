shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform float flow;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 a=texture(detail,p*vec2(.10,.064)-vec2(.0,flow*.05)).rg;
 vec2 b=texture(detail,p*vec2(.48,.15)-vec2(.0,flow*.17)+.23*a).gb;
 float d=abs(p.x-(.775-2.075*cos(p.y*.314159)));
 vec3 blue=mix(vec3(.035,.32,.54),vec3(.13,.66,.67),smoothstep(.1,3.2,d+.66*a.y));
 float wave=smoothstep(.64,.70,b.y*.62+a.y*.38);
 float foam=smoothstep(1.6,2.8,d+.27*a.x)*smoothstep(.36,.7,b.y);
 ALBEDO=mix(blue*(.81+.35*a.x),vec3(.88,.98,1.),min(1.,wave*.45+foam*.6));
 EMISSION=vec3(.018,.037,.062)+vec3(.12,.19,.2)*foam;
 NORMAL=normalize(NORMAL+vec3(b.x-.5,b.y-.5,a.x-.5)*.14);
 ROUGHNESS=.48;
}
