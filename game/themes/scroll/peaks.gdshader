shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform bool jade_valley=false;
uniform float focus_depth=54.;
varying vec3 p;
varying vec3 n;
varying float height;
varying vec3 local_p;
varying float landmark_tag;
void vertex(){
 local_p=VERTEX;
 landmark_tag=COLOR.a;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 height=VERTEX.y;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 // Thin only intervening ridges. Opaque stippling preserves depth sorting.
 float front=1.-smoothstep(focus_depth*.30,focus_depth*.77,-VERTEX.z);
 float across=length((SCREEN_UV-.5)*vec2(1.5,1.));
 float fade=max(1.-smoothstep(2.,6.,-VERTEX.z),front*(1.-smoothstep(.12,.32,across)));
 float stipple=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if(stipple<fade*.88)discard;
 if(landmark_tag>.1 && landmark_tag<.91){
  vec3 c=COLOR.rgb;
  vec3 pos=local_p;
  vec2 uv=vec2(pos.x+.73*pos.z,pos.y+.27*pos.z);
  float grain1=texture(grain,uv*.21).g;
  float grain2=texture(grain,uv*1.35).r;
  float noise=grain1*.66+grain2*.34;
  float key=max(0.,dot(normalize(n),normalize(vec3(.69,.85,.36))));
  float sky=normalize(n).y*.5+.5;
  float lit=.65+.49*key+.24*sky;
  if(landmark_tag>.3 && landmark_tag<.5){
   vec2 v=vec2(uv.x*.43+uv.y*.081,uv.y*.084);
   float vein=texture(grain,v).g;
   float joint=abs(sin(uv.x*6.3+pos.y*1.35+1.65*vein+grain1*.55));
   c*=.68+.42*noise+.28*vein-.26*(1.-smoothstep(.015,.095,joint));
   float moss=smoothstep(.51,.85,.32*noise+.36*vein+.43*max(0.,n.y));
   c=mix(c,vec3(.29,.40,.16),moss*.86);
  }else if(landmark_tag>.5 && landmark_tag<.7){
   c*=.78+.45*noise;
   c+=vec3(.046,.05,.014)*smoothstep(.52,.76,noise);
  }else if(landmark_tag>.7){
   float spray=texture(grain,vec2(pos.x*1.45,(pos.y+TIME*1.95)*.36)).g;
   c=mix(c,vec3(.91,.99,1.),smoothstep(.46,.86,spray)*.76);
   lit=1.05;
  }else{
   c*=.91+.15*grain2;
  }
  float haze=smoothstep(68.,225.,-VERTEX.z)*.28;
  ALBEDO=mix(c*lit,vec3(.61,.77,.76),haze);
 }else{
 float wash=texture(grain,p.xz*.082+p.y*.013).g;
 float paper=texture(grain,(p.xz+vec2(.44,.72)*p.y)*.7).r;
 float stripe=sin(dot(p.xz,vec2(4.3,3.1))+1.65*p.y+9.*wash);
 float h=height+.17*(wash-.5)+.016*stripe;
 vec3 low=mix(vec3(.68,.51,.30),vec3(.35,.56,.435),smoothstep(-.22,.27,h));
 vec3 pigment=mix(low,vec3(.14,.43,.46),smoothstep(.24,.70,h));
 pigment=mix(pigment,vec3(.09,.29,.435),smoothstep(.55,1.,h));
 float rim=smoothstep(.0,.31,abs(dot(normalize(NORMAL),normalize(VERTEX))));
 float lit=.90+.32*dot(normalize(n),normalize(vec3(-.7,.72,.45)));
 float dry=smoothstep(.77,.98,stripe)*smoothstep(.21,.67,wash);
 vec3 tone=pigment*lit*(.70+.30*rim+.31*(paper-.5)-.28*dry)+.075*wash;
 float haze=smoothstep(73.,215.,-VERTEX.z)*.29;
 if(jade_valley){
  vec3 rock=mix(vec3(.135,.197,.213),vec3(.60,.596,.48),wash*.8+.2*paper);
  float ledges=smoothstep(.19,.62,n.y+.31*(paper-.5));
  vec3 moss=mix(vec3(.038,.163,.115),vec3(.284,.423,.13),wash);
  vec3 shade=mix(rock,moss,clamp(ledges*.79+.19*(1.-h),0.,1.));
  tone=shade*(.64+.33*lit+.17*rim-.21*dry+.15*paper)*lit;
  ALBEDO=mix(tone,vec3(.56,.75,.76),haze);
 }else ALBEDO=mix(tone,vec3(.91,.86,.66),haze);
}
}
