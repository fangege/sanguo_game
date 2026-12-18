shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform float flow;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 a=texture(detail,p*vec2(.085,.18)-vec2(.0,flow*.107)).rg;
 vec2 b=texture(detail,p*vec2(.27,.58)-vec2(.05,flow*.34)+.14*a).gb;
 float d=abs(p.x-(.775-2.075*cos(p.y*.314159)));
 float foam=smoothstep(2.1,2.88,d+.32*a.x)*smoothstep(.38,.84,b.y);
 vec3 tide=mix(vec3(.034,.191,.258),vec3(.115,.405,.392),smoothstep(1.1,3.7,d)+.47*(a.y-.4));
 ALBEDO=tide;
 EMISSION=vec3(.65,.84,.83)*(.75*foam+smoothstep(.68,.81,b.x*.48+a.x*.52));
 NORMAL=normalize(NORMAL+vec3(b.x-.5,b.y-.5,a.x-.5)*.24);
 ROUGHNESS=.29;
}
