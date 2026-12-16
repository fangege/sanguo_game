shader_type spatial;
uniform bool simple=false;
uniform int style_id=0;
uniform sampler2D bottom : filter_linear;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec2 world_xz;
void vertex(){
 world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y+=.038*sin(world_xz.x*.87+world_xz.y*1.5-TIME*1.48)+.018*cos(world_xz.y*2.8-TIME);
}
void fragment(){
 vec2 p=world_xz;
 float bed=texture(bottom,((p+vec2(13.5))/2.25+.5)/vec2(648.,352.)).r;
 float shallows=smoothstep(.15,.55,bed);
 vec2 a=texture(detail_map,p*vec2(.055,.19)-vec2(TIME*.032,.0)).rg;
 vec2 b=texture(detail_map,p.yx*vec2(.27,.064)+vec2(TIME*.022,-TIME*.05)).gb;
 float wave=(a.x+b.y)*.5;
 float glint=smoothstep(.68,.77,wave);
 float foam=smoothstep(.445,.51,bed+.033*(wave-.5)+.011*sin(TIME*1.65+p.y*2.+a.x*6.));
 vec3 deep=vec3(.022,.137,.172);
 vec3 pale=vec3(.105,.375,.327);
 if(style_id==1){deep=vec3(.06,.18,.18);pale=vec3(.39,.55,.46);}
 if(style_id==2){deep=vec3(.016,.032,.078);pale=vec3(.08,.18,.27);}
 if(style_id==3){deep=vec3(.03,.18,.54);pale=vec3(.07,.62,.71);wave=floor(wave*4.)*.25;}
 if(style_id==4){
  deep=vec3(.009,.141,.32);pale=vec3(.042,.685,.585);
  float crest=sin(42.*bed+3.5*a.x-2.2*TIME);
  foam=smoothstep(.24,.49,bed)*smoothstep(.35,.91,crest);
  glint=smoothstep(.67,.76,wave);
  if(!simple){
   vec2 ripple=texture(detail_map,p*.37+vec2(TIME*.059,-TIME*.067)+a*.08).rg-.5;
   vec3 normal_wave=normalize(NORMAL+vec3(a.x-b.y,b.x-a.y,b.y-a.x)*.20+vec3(ripple,0.)*.16);
   float fresnel=pow(1.-clamp(dot(normal_wave,VIEW),0.,1.),3.);
   vec3 sky=mix(vec3(.18,.37,.54),vec3(.8,.87,.96),smoothstep(.26,.8,a.y));
   deep=mix(deep,sky,.09+.48*fresnel);
   pale=mix(pale,sky,.07+.32*fresnel);
   glint+=smoothstep(.74,.92,wave+ripple.x*.24)*.46;
   NORMAL=normal_wave;
  }
  EMISSION=vec3(.21,.51,.57)*foam;
 }
 ALBEDO=mix(deep,pale,shallows*.86+wave*.21)+vec3(.44,.55,.49)*(glint*.49+foam*(.27+.54*a.y));
 if(style_id!=4 || simple) NORMAL=normalize(NORMAL+vec3(a.x-b.y,b.x-a.y,b.y-a.x)*.24);
 ROUGHNESS=.33;
}
