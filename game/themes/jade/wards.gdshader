shader_type spatial;
render_mode cull_disabled,specular_disabled;
varying vec3 p;
varying vec3 axis;
void vertex(){
 p=VERTEX;
 axis=abs(NORMAL);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float factor=1.-smoothstep(.04,.21,length(fwidth(p)));
 vec2 wall=vec2(mix(p.x,p.z,step(axis.z,axis.x)),p.y);
 float patina=fract(sin(dot(floor(p*17.),vec3(15.7,2.3,13.6)))*4771.33);
 if(COLOR.a<.8){
  c*=.79+.33*patina;
 }else if(c.b>c.r && c.g>c.r || distance(c,vec3(.443,.255,.20))<.019){
  float flute=.5+.5*cos(mix(p.x,p.z,step(axis.z,axis.x))*39.);
  float lap=smoothstep(.05,.22,fract(p.y*6.));
  c*=mix(1.,.52+.65*flute+.24*lap,factor);
  c+=vec3(.032,.058,.068)*flute;
 }else if(abs(c.r-c.g)<.26 && c.r>c.b && c.g>.40 && c.r<.82){
  vec2 brick=abs(fract(vec2(wall.x*1.8+floor(wall.y*4.)*.5,wall.y*4.))-.5);
  c*=1.-.48*factor*smoothstep(.41,.49,max(brick.x,brick.y));
 }
 c*=mix(.66,1.,smoothstep(-.04,1.24,p.y));
 ALBEDO=c*(1.+.17*(patina-.5)*factor);
 ROUGHNESS=.91;
}
