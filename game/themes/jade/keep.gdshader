shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
varying vec3 axis;
void vertex(){pos=VERTEX;axis=abs(NORMAL);}
void fragment(){
 vec3 paint=COLOR.rgb;
 float grain=fract(sin(dot(floor(pos*25.),vec3(12.37,63.26,47.82)))*4375.32);
 vec2 p=vec2(mix(pos.x,pos.z,step(axis.z,axis.x)),pos.y);
 bool slate=paint.b>paint.r || paint.g>paint.r;
 float brick=min(distance(paint,vec3(.569,.525,.443)),distance(paint,vec3(.408,.365,.325)));
 if(brick<.024){
  vec2 q=vec2(p.x*2.+floor(p.y*4.8)*.5,p.y*4.8);
  vec2 f=abs(fract(q)-.5);
  paint*=.86+.15*grain-.26*smoothstep(.406,.50,max(f.x,f.y));
 }else if(slate){
  float rib=pow(.5+.5*cos(p.x*46.),4.);
  float lines=smoothstep(.035,.27,fract(pos.y*7.));
  paint*=.55+.24*lines+.48*rib;
  paint+=vec3(.075,.086,.093)*rib;
 }
 float foot=.66+.34*smoothstep(-.1,1.1,pos.y);
 ALBEDO=paint*foot*(.94+.1*grain);
 ROUGHNESS=slate ? .52 : .87;
}
