shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_map : filter_linear_mipmap,repeat_enable;
uniform sampler2D sprays : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 forest;
void vertex(){
 forest=VERTEX;
 float wind=sin(TIME*1.35+VERTEX.z*.57+VERTEX.x*.35);
 VERTEX.x+=COLOR.a*.067*wind*(1.-UV.y);
}
void fragment(){
 vec4 frond=texture(sprays,UV);
 float light=texture(noise_map,forest.xz*.027).g;
 if(COLOR.a<.1){
  ALBEDO=vec3(.089,.047,.024)*(.55+light);
 }else{
  if(frond.a<.38){discard;}
  float tip=1.-UV.y;
  float pine=1.-step(.5,UV.x);
  float warmth=smoothstep(.19,.92,COLOR.g*.6+light*.4);
  vec3 hue=mix(vec3(.24,.61,1.19),vec3(.79,.73,.71),warmth);
  hue=mix(hue,vec3(.31,.61,.92),pine*.74);
  vec3 leaf=mix(frond.rgb,frond.ggg,vec3(.06,0.,.17))*hue*(.58+.6*tip)*COLOR.r;
  float frost=smoothstep(.47,.93,tip*.46+frond.g*.53+COLOR.r*.22);
  ALBEDO=mix(leaf,vec3(.69,.83,.93),frost*COLOR.b*.89);
  EMISSION=leaf*.052;
 }
 ROUGHNESS=.92;
}
