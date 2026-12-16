shader_type spatial;
uniform bool siege=false;
varying vec2 p;
float hash2(vec2 a){
 vec3 q=fract(a.xyx*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float field(vec2 a){
 vec2 i=floor(a), f=fract(a);
 f=f*f*(3.-2.*f);
 return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void vertex(){
 p=VERTEX.xz;
 if(!siege){
  VERTEX.y+=.92*sin(p.x*.098)*sin(p.y*.136)*smoothstep(4.,24.,abs(p.x));
  NORMAL=normalize(vec3(-.09*cos(p.x*.098)*sin(p.y*.136),1.,-.125*sin(p.x*.098)*cos(p.y*.136)));
 }
 VERTEX.y+=smoothstep(52.,85.,abs(p.y))*(3.+field(p*.085)*14.);
}
void fragment(){
 float broad=field(p*.081);
 float t=broad*.4+field(p*.43)*.24+field(p*1.34)*.18+field(p*6.)*.18;
 float z=siege?p.y:mod(p.y+14.5,29.)-14.5;
 float road=abs(z+sin(p.x*.19)*1.55)+3.*t;
 float path=1.-smoothstep(3.,6.,road);
 vec3 grass=mix(vec3(.043,.096,.044),vec3(.46,.47,.136),smoothstep(.21,.86,t));
 vec3 dirt=mix(vec3(.24,.132,.058),vec3(.69,.49,.25),t);
 ALBEDO=mix(grass,dirt,path*.87)*(.83+.26*field(p*12.));
 ALBEDO*=1.-.16*(1.-smoothstep(.08,.3,abs(road-2.8)));
 ROUGHNESS=.92;
 if(!siege){
  float bank=abs(p.x)+.64*field(p*1.9);
  float ford=smoothstep(5.,6.5,abs(z));
  float wave=field(vec2(p.x*1.8,p.y*5.-TIME*2.));
  float foam=smoothstep(.61,.89,wave);
  vec3 water=mix(vec3(.028,.117,.15),vec3(.087,.33,.32),wave);
  water=mix(mix(dirt,water,.53),water,ford);
  ALBEDO=mix(ALBEDO,dirt,1.-smoothstep(3.9,5.,bank));
  ALBEDO=mix(ALBEDO,water+vec3(.49,.62,.58)*foam*(.29+smoothstep(2.5,4.,bank)),1.-smoothstep(3.62,3.94,bank));
  ROUGHNESS=mix(.28,.92,smoothstep(3.5,4.,bank));
 }
 vec2 d=abs(p)-vec2(80.,50.);
 float edge=max(d.x,d.y);
 ALBEDO*=1.-.43*smoothstep(.0,4.,edge);
 if(abs(edge)<.085)ALBEDO=vec3(.78,.59,.31);
}
