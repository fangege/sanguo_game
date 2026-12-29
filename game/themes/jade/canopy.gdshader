shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform bool campaign=true;
varying vec3 site;
varying vec3 axis;
varying float fringe;
varying float part;
varying float local_y;
void vertex(){
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 part=COLOR.a;
 local_y=VERTEX.y;
 fringe=step(.02,length(UV));
 if(part>.4){
  float wind=sin(TIME*1.38+site.x*.37+site.z*.58);
  VERTEX.x+=(.066*wind+.023*sin(TIME*2.64+site.z))*smoothstep(.34,2.,VERTEX.y);
  if(fringe>.5)VERTEX+=transpose(mat3(MODELVIEW_MATRIX))*vec3(UV,0.)/max(.18,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
 }
}
void fragment(){
 vec3 grain=texture(detail,site.xz*.19+vec2(.07,-.26)*site.y).rgb;
 vec3 grove=texture(detail,site.xz*.034+site.y*.003).rgb;
 float dry=(1.-smoothstep(350.,535.,site.x))*(1.-smoothstep(275.,377.,site.z));
 float frost=smoothstep(1050.,1175.,site.x)*(1.-smoothstep(115.,211.,site.z));
 vec3 c=COLOR.rgb;
 if(part<.12){
  vec2 cliff=vec2(dot(site.xz,vec2(.078,.056)),site.y*.145+site.z*.009);
  vec3 fissure=texture(detail,cliff+.062*grain.rb).rgb;
  float strata=smoothstep(.05,.24,abs(fract(site.y*.37+site.x*.032+.4*fissure.r)-.5));
  float shelf=smoothstep(.24,.74,axis.y+.45*(grain.g-.5));
  vec3 stone=mix(vec3(.095,.155,.175),vec3(.57,.575,.487),.6*fissure.r+.4*grove.b);
  stone=mix(stone,vec3(.59,.327,.163)*(.67+.54*fissure.g),dry);
  c=mix(stone,c,.29);
  c*=.62+.21*strata+.27*grain.b+.13*grove.r;
  float moss=smoothstep(.37,.85,grove.g*.6+grain.g*.22+shelf*.36);
  c=mix(c,mix(vec3(.047,.147,.132),vec3(.21,.335,.104),fissure.g),moss*(1.-dry)*.81);
  c=mix(c,vec3(.85,.9,.95),shelf*frost);
 }else if(part>.4){
  if(fringe>.5){
   vec2 st=UV/.31;
   vec3 tips=texture(detail,site.xz*.13+st*.25).rgb;
   if(dot(st,st)>.6+1.54*(tips.r-.5)+.46*(tips.b-.5))discard;
   c*=.65+.51*tips.g+.34*tips.b;
   if(!FRONT_FACING)NORMAL=-NORMAL;
  }
  float glow=smoothstep(.21,.83,.55*grove.g+.31*grain.r+.14*axis.y);
  float cap=smoothstep(.65,3.7,local_y);
  vec3 leaves=mix(vec3(.035,.146,.121),vec3(.34,.535,.11),glow*.84+.16*cap);
  leaves=mix(leaves,vec3(.58,.36,.094),dry);
  leaves=mix(leaves,vec3(.79,.87,.91),frost*smoothstep(.16,.73,axis.y));
  c=mix(c*vec3(.6,.72,.69),leaves,.57);
  c*=.58+.32*cap+.21*grain.g+.15*grove.r;
  EMISSION=c*.081;
 }
 float haze=campaign ? smoothstep(102.,272.,-VERTEX.z) : 0.;
 ALBEDO=mix(c,vec3(.36,.59,.61),haze*.27);
 ROUGHNESS=.95;
}
