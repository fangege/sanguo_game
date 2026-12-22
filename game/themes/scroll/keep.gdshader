shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
varying vec3 pos;
varying vec3 axis;
void vertex(){pos=VERTEX;axis=abs(NORMAL);}
void fragment(){
 vec3 paint=COLOR.rgb;
 float grit=fract(sin(dot(floor(pos*25.),vec3(12.37,63.26,47.82)))*4375.32);
 vec2 p=vec2(mix(pos.x,pos.z,step(axis.z,axis.x)),pos.y);
 bool slate=paint.b>paint.r || paint.g>paint.r;
 float brick=min(distance(paint,vec3(.569,.525,.443)),distance(paint,vec3(.408,.365,.325)));
 if(brick<.024){
  vec2 q=vec2(p.x*2.+floor(p.y*4.8)*.5,p.y*4.8);
  vec2 f=abs(fract(q)-.5);
  paint*=.86+.15*grit-.26*smoothstep(.406,.50,max(f.x,f.y));
 }else if(slate){
  float rib=pow(.5+.5*cos(p.x*46.),4.);
  float lines=smoothstep(.035,.27,fract(pos.y*7.));
  paint*=.55+.24*lines+.48*rib;
  paint+=vec3(.075,.086,.093)*rib;
 }
 float foot=.66+.34*smoothstep(-.1,1.1,pos.y);
 float ink=texture(grain,(pos.xz+pos.y*.31)*.49).g;
 float light=.77+.28*axis.y+.14*axis.z;
 if(brick<.024)paint=mix(paint,vec3(.76,.596,.397),.54);
 if(COLOR.g>COLOR.r*1.04 && COLOR.g>COLOR.b*1.14)paint=COLOR.rgb;
 light*=.88+.12*smoothstep(.1,.42,abs(dot(normalize(NORMAL),normalize(VERTEX))));
 if(slate && COLOR.g<COLOR.b*1.15)paint=mix(paint,vec3(.085,.225,.25),.38);
 ALBEDO=(paint*light*foot+vec3(.10,.073,.04))*(.89+.23*ink);
 ROUGHNESS=slate ? .52 : .87;
}
