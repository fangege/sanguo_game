shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ground_types : filter_linear_mipmap,repeat_disable;
uniform int style_id=0;
uniform sampler2D ground_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec3 terrain;
void vertex(){terrain=VERTEX;terrain.y=UV2.y;}
void fragment(){
 vec2 p=terrain.xz;
 vec3 c=texture(ground_map,UV).rgb;
 vec3 m=texture(detail_map,p*.046).rgb;
 float grain=texture(detail_map,p*.43).r;
 float rock=smoothstep(3.,10.,terrain.y+.16*UV2.x);
 float track=smoothstep(.04,.19,c.r-c.g);
 float furrow=smoothstep(.45,.55,sin((p.x+.41*p.y+m.g)*4.7));
 vec3 base=c*mix(vec3(.82,.98,.80),vec3(1.05,.97,.85),track);
 base*=.87+.28*m.g+.31*(grain-.5);
 base+=vec3(.052,.031,.009)*smoothstep(.59,.87,m.b)*(1.-track);
 vec3 stone=c*vec3(.96,.97,1.04)*(.72+.48*m.b+.13*furrow);
 float bank=1.-smoothstep(.02,.62,terrain.y);
 ALBEDO=mix(mix(base,stone,rock),vec3(.45,.35,.21)*(.83+.29*m.g),bank*.59);
 if(style_id==1){
  float ridge=smoothstep(.41,.64,grain*.5+m.g*.5);
  ALBEDO=mix(vec3(.78,.73,.58),vec3(.145,.21,.185),clamp(.06+.53*rock+.19*ridge+bank*.21,0.,1.));
  ALBEDO*=1.-.24*track;
 }else if(style_id==2){
  ALBEDO=mix(ALBEDO*vec3(.86,.59,.64),vec3(.18,.12,.105),.27);
 }else if(style_id==3){
  ALBEDO=floor(ALBEDO*14.+.5)/14.;
 }
 vec3 gt=texture(ground_types,UV+(m.rg-.5)*.0013).rgb;
 float hill=smoothstep(.2,.7,gt.r);
 float mountain=smoothstep(.2,.7,gt.g);
 float marsh=smoothstep(.3,.72,gt.b);
 float puddle=marsh*smoothstep(.46,.72,m.g*.8+m.r*.2);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.84,.90,.78),hill*.46);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.89,.87,.83)+vec3(.10,.10,.09),mountain*.42);
 ALBEDO=mix(ALBEDO,mix(vec3(.19,.245,.135),vec3(.095,.23,.22),puddle),marsh*.8);
 NORMAL=normalize(NORMAL+vec3(m.r-.5,grain-.5,m.g-.5)*(.13+.47*rock));
 ROUGHNESS=.91;
 ROUGHNESS=mix(ROUGHNESS,.29,puddle);
 float fringe=1.-smoothstep(.18,.85,texture(ground_types,UV).a);
 ALBEDO=mix(ALBEDO,vec3(.61,.68,.72)*dot(ALBEDO,vec3(.28,.59,.13)),fringe*.81);
}
