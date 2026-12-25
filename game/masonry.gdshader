shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 c=COLOR.rgb;
 float grit=fract(sin(dot(floor(local*28.),vec3(12.37,63.26,47.82)))*4375.32);
 float fade=1.-smoothstep(.024,.14,length(fwidth(local)));
 grit=mix(.5,grit,fade);
 vec2 p=vec2(local.x+local.z,local.y);
 if(abs(c.r-.57)<.03 && c.g>.49 && c.g<.57){
   vec2 q=vec2(p.x*1.83+floor(p.y*4.4)*.5,p.y*4.4);
   vec2 f=abs(fract(q)-.5);
   float seam=smoothstep(.42,.50,max(f.x,f.y));
   c*=1.-.32*seam*fade+.17*(grit-.5);
 }else if(c.b>c.r || c.g>c.r){
   c*=.95+fade*(.095*cos(49.*p.x)+.05*cos(58.*p.y));
 }
 ALBEDO=c*(.74+.26*smoothstep(-.1,1.2,local.y))*(.96+.08*grit);
 ROUGHNESS=(c.b>c.r||c.g>c.r)?.65:.94;
}
