shader_type spatial;
render_mode cull_disabled,specular_disabled;
varying vec3 p;
varying vec3 axis;
void vertex(){
 p=VERTEX;
 axis=abs(NORMAL);
}
float grain(vec2 k){
 vec3 v=fract(k.xyx*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float fade=1.-smoothstep(.035,.2,length(fwidth(p)));
 vec2 wall=vec2(mix(p.x,p.z,step(axis.z,axis.x)),p.y);
 bool tile=COLOR.a>.65 && COLOR.a<.85;
 bool rock=COLOR.a<.6;
 float grit=(grain(floor((wall+p.zx*.15)*26.))-.5)*fade;
 if(tile){
  float rib=pow(.5+.5*cos(wall.x*43.),4.);
  float row=smoothstep(.025,.24,fract(p.y*7.));
  c*=mix(.94,.64+.29*row+.49*rib,fade);
  c+=vec3(.049,.052,.059)*rib*fade;
 }else if(rock && axis.y>=.55){
  vec2 slab=abs(fract(p.xz*vec2(1.08,1.32))-.5);
  c*=.79-.16*fade*smoothstep(.44,.50,max(slab.x,slab.y));
 }else if(rock){
  vec2 brick=vec2(wall.x*1.52+floor(wall.y*3.75)*.5,wall.y*3.75);
  vec2 f=abs(fract(brick)-.5);
  float seam=smoothstep(.41,.5,max(f.x,f.y));
  float stain=grain(floor(wall*vec2(2.,.74)));
  c*=.94+fade*(.16*(grain(floor(brick))-.5)-.31*seam)+.07*(stain-.5);
  c*=mix(vec3(.69,.71,.64),vec3(1.),smoothstep(.15,1.66,p.y+.36*stain));
 }else if(axis.y<.38){
  c*=.89;
 }
 c*=mix(.7,1.,smoothstep(-.1,.74,p.y));
 ALBEDO=c*(1.+.16*grit);
 ROUGHNESS=.93;
}
