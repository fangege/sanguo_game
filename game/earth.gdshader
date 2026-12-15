shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ground_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec3 terrain;
void vertex(){terrain=VERTEX;}
void fragment(){
 vec2 p=terrain.xz;
 vec3 c=texture(ground_map,UV).rgb;
 vec3 m=texture(detail_map,p*.046).rgb;
 float grain=texture(detail_map,p*.43).r;
 float rock=smoothstep(3.,10.,terrain.y);
 float track=smoothstep(.04,.19,c.r-c.g);
 float furrow=smoothstep(.45,.55,sin((p.x+.41*p.y+m.g)*4.7));
 vec3 base=c*mix(vec3(.82,.98,.80),vec3(1.05,.97,.85),track);
 base*=.87+.28*m.g+.31*(grain-.5);
 base+=vec3(.052,.031,.009)*smoothstep(.59,.87,m.b)*(1.-track);
 vec3 stone=c*vec3(.96,.97,1.04)*(.72+.48*m.b+.13*furrow);
 float bank=1.-smoothstep(.02,.62,terrain.y);
 ALBEDO=mix(mix(base,stone,rock),vec3(.45,.35,.21)*(.83+.29*m.g),bank*.59);
 NORMAL=normalize(NORMAL+vec3(m.r-.5,grain-.5,m.g-.5)*(.13+.47*rock));
 ROUGHNESS=.91;
}
