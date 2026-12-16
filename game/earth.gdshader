shader_type spatial;
render_mode cull_disabled;
uniform int style_id=0;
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
 if(style_id==4){
  float loam=smoothstep(.026,.116,c.r-c.g+.032*(grain-.5));
  float brush=smoothstep(.27,.73,.6*m.g+.4*m.b+.14*(grain-.5));
  vec3 grass=mix(vec3(.052,.196,.035),vec3(.34,.51,.065),brush);
  grass+=vec3(.046,.052,.008)*smoothstep(.52,.71,grain);
  vec3 road=mix(vec3(.32,.148,.046),vec3(.68,.403,.142),m.r);
  vec3 ledge=mix(vec3(.12,.105,.115),vec3(.46,.36,.23),smoothstep(.21,.72,m.g));
  ledge*=.71+.29*smoothstep(.04,.25,fract(terrain.y*.79+m.r*.32));
  vec3 land=mix(grass,road,loam);
  land=mix(land,ledge,smoothstep(2.1,8.4,terrain.y+1.5*(m.b-.5)));
  ALBEDO=mix(land,vec3(.74,.51,.237),bank*.7)*(.83+.37*grain);
 }else if(style_id==1){
  float ridge=smoothstep(.41,.64,grain*.5+m.g*.5);
  ALBEDO=mix(vec3(.78,.73,.58),vec3(.145,.21,.185),clamp(.06+.53*rock+.19*ridge+bank*.21,0.,1.));
  ALBEDO*=1.-.24*track;
 }else if(style_id==2){
  ALBEDO=mix(ALBEDO*vec3(.86,.59,.64),vec3(.18,.12,.105),.27);
 }else if(style_id==3){
  ALBEDO=floor(ALBEDO*14.+.5)/14.;
 }
 NORMAL=normalize(NORMAL+vec3(m.r-.5,grain-.5,m.g-.5)*(.13+.47*rock));
 ROUGHNESS=.91;
}
