shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform bool campaign=false;
varying vec3 site;
varying float fringe;
varying float part;
void vertex(){
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 part=COLOR.a;
 fringe=step(.02,length(UV));
 if(part>.4){
  float w=.061*sin(TIME*1.6+site.x*.43+site.z*.73)+.028*sin(TIME*2.6+site.x*1.81);
  VERTEX.x+=w*smoothstep(0.,1.5,VERTEX.y);
  if(fringe>.5){
   VERTEX+=transpose(mat3(MODELVIEW_MATRIX))*vec3(UV,0.)/max(.18,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
  }
 }
}
void fragment(){
 vec2 plane=site.xz*.19+vec2(site.y*.07,-site.y*.26);
 vec3 grain=texture(detail,plane).rgb;
 vec3 c=COLOR.rgb;
 if(part<.12){
  vec3 strata=texture(detail,site.xz*.079+site.y*.014).rgb;
  float moss=smoothstep(.57,.82,strata.g+.09*grain.r);
  c=mix(c*vec3(.89,.94,1.0),vec3(.23,.41,.26),moss*.62);
  c*=.77+.24*grain.g+.23*strata.b;
 }else if(part>.4){
  if(fringe>.5){
   vec2 st=UV/.31;
   vec3 tips=texture(detail,site.xz*.13+st*.25).rgb;
   if(dot(st,st)>.61+1.49*(tips.r-.5)+.46*(tips.b-.5))discard;
   c*=.62+.58*tips.g+.3*tips.b;
   if(!FRONT_FACING)NORMAL=-NORMAL;
  }
  c*=.72+.29*grain.b+.23*grain.r;
  EMISSION=c*.115;
 }
 float haze=campaign ? .35*smoothstep(108.,242.,-VERTEX.z) : smoothstep(62.,87.,max(abs(site.x),-site.z*1.12));
 if(campaign){
  if(part>.4 && part<.95){
   float glow=smoothstep(.22,.83,grain.g);
   c*=mix(vec3(.41,.61,.72),vec3(.69,.85,.82),glow);
   EMISSION=c*.049;
  }else if(part<.12)c*=vec3(.86,.91,.94);
 }
 ALBEDO=mix(c,vec3(.51,.77,.81),haze*.51);
 EMISSION+=vec3(.11,.21,.23)*haze;
 ROUGHNESS=.96;
}
