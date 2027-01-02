shader_type spatial;
render_mode cull_disabled;
uniform bool simple=false;
uniform bool jade=false;
uniform float hero_day=1.0;
uniform int style_id=0;
uniform sampler2D bottom : filter_linear;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec2 world_xz;
void vertex(){
 world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 NORMAL=vec3(0.,1.,0.);
 VERTEX.y=UV2.x-.05+.038*sin(world_xz.x*.87+world_xz.y*1.5-TIME*1.48)+.018*cos(world_xz.y*2.8-TIME);
}
void fragment(){
 vec2 p=world_xz;
 float bed=texture(bottom,UV+vec2(.5)/vec2(648.,352.)).r;
 float shallows=smoothstep(.15,.55,bed);
 vec2 a=texture(detail_map,p*vec2(.055,.19)-vec2(TIME*.032,.0)).rg;
 vec2 b=texture(detail_map,p.yx*vec2(.27,.064)+vec2(TIME*.022,-TIME*.05)).gb;
 float wave=(a.x+b.y)*.5;
 float glint=smoothstep(.68,.77,wave);
 float foam=smoothstep(.445,.51,bed+.033*(wave-.5)+.011*sin(TIME*1.65+p.y*2.+a.x*6.));
 vec3 deep=vec3(.022,.137,.172);
 vec3 pale=vec3(.105,.375,.327);
 if(jade){
  float south=smoothstep(360.,405.,UV.y*792.-13.5);
  float ribbons=sin(59.*bed+wave*5.2-TIME*1.84);
  deep=mix(vec3(.016,.054,.143),vec3(.026,.174,.256),a.y);
  pale=vec3(.084,.445,.425);
  deep=mix(deep,vec3(.019,.183,.291)*(.88+.32*a.y),south);
  pale=mix(pale,vec3(.20,.465,.424),south);
  shallows=mix(smoothstep(.225,.52,bed),smoothstep(.04,.54,bed),south);
  foam=smoothstep(.37,.5,bed)*smoothstep(.44,.99,ribbons)*(.37+.6*a.x);
  glint=smoothstep(.67,.79,wave)*(.32+.68*b.x);
  float current=sin(p.y*.45+a.y*4.+p.x*.11-TIME*.46);
  deep=mix(deep,vec3(.031,.143,.181),.37+.15*current);
  pale=mix(pale,vec3(.108,.286,.218),.59);
  // Soft sunlit shallows, broken current lines and a narrow moving edge.
  vec2 bend=vec2(a.y-b.x,a.x-b.y);
  float flow=sin(dot(p,vec2(.93,4.1))+5.*a.y+2.*b.y-TIME*.97);
  float sky=smoothstep(.30,.79,.61*a.y+.39*b.x);
  deep=mix(deep,mix(vec3(.024,.189,.202),vec3(.076,.285,.321),sky),.40);
  pale=mix(pale,vec3(.17,.445,.354),.43);
  float wash=smoothstep(.14,.49,bed+.034*flow);
  foam=foam*(.63+.23*current)+.29*wash*smoothstep(.59,.98,flow);
  if(!simple){
   vec2 ripples=texture(detail_map,p*.34+bend*.13+TIME*vec2(-.046,.023)).rg;
   float sparkle=smoothstep(.64,.82,.62*wave+.38*ripples.x);
   glint+=sparkle*smoothstep(.34,.92,flow)*.84;
   NORMAL=normalize(NORMAL+vec3(ripples-.5,0.)*.18);
  }
  EMISSION=vec3(.19,.30,.28)*foam+vec3(.38,.44,.42)*glint;
 }
 if(style_id==5){
  deep=vec3(.092,.387,.446);pale=vec3(.39,.667,.553);
  foam=smoothstep(.412,.511,bed)*smoothstep(.27,.99,sin(72.*bed+a.x*3.-TIME));
  glint=smoothstep(.89,1.,sin(13.*p.y+5.*a.x+p.x*.45-TIME*.48))*smoothstep(.44,.64,b.y);
  float curl=sin(61.*bed+wave*4.2-.71*TIME);
  EMISSION=vec3(.057,.139,.151)+vec3(.25,.235,.20)*glint+vec3(.27,.235,.17)*smoothstep(.82,1.,curl)*smoothstep(.29,.51,bed);
 }
 if(style_id==1){deep=vec3(.06,.18,.18);pale=vec3(.39,.55,.46);}
 if(style_id==2){deep=vec3(.016,.032,.078);pale=vec3(.08,.18,.27);}
 if(style_id==3){deep=vec3(.03,.18,.54);pale=vec3(.07,.62,.71);wave=floor(wave*4.)*.25;}
 if(style_id==4){
  deep=vec3(.012,.067,.143);pale=vec3(.065,.335,.305);
  float crest=sin(42.*bed+3.5*a.x-2.2*TIME);
  foam=smoothstep(.34,.495,bed)*smoothstep(.21,.96,crest)*(.41+.39*b.x);
  glint=smoothstep(.67,.76,wave);
  if(!simple){
   vec2 ripple=texture(detail_map,p*.37+vec2(TIME*.059,-TIME*.067)+a*.08).rg-.5;
   vec3 normal_wave=normalize(NORMAL+vec3(a.x-b.y,b.x-a.y,b.y-a.x)*.20+vec3(ripple,0.)*.16);
   float fresnel=pow(1.-clamp(dot(normal_wave,VIEW),0.,1.),3.);
   vec3 sky=mix(vec3(.18,.37,.54),vec3(.8,.87,.96),smoothstep(.26,.8,a.y));
   deep=mix(deep,sky,.09+.48*fresnel);
   pale=mix(pale,sky,.07+.32*fresnel);
   // A broken ribbon of sky light following the view and small waves.
   vec3 reflection=reflect(-VIEW,normal_wave);
   float band=smoothstep(.44,.96,dot(reflection,normalize(vec3(.31,.72,-.56))));
   float sparkle=smoothstep(.59,.77,wave+ripple.x*.28);
   glint=.12*glint+sparkle*(.32+band*1.85)*hero_day;
   deep+=vec3(.022,.048,.058)*band;
   NORMAL=normal_wave;
  }
  EMISSION=vec3(.19,.31,.32)*foam+vec3(.41,.41,.36)*glint*hero_day;
 }
 ALBEDO=mix(deep,pale,shallows*.86+wave*.21)+vec3(.44,.55,.49)*(glint*.49+foam*(.27+.54*a.y));
 if(style_id==5){ALBEDO*=.69;SPECULAR=0.;NORMAL=vec3(0.,0.,1.);}
 if(style_id!=4 || simple) NORMAL=normalize(NORMAL+vec3(a.x-b.y,b.x-a.y,b.y-a.x)*.24);
 ROUGHNESS=style_id==4 ? .24+.27*foam : .33;
}
