shader_type spatial;
render_mode cull_disabled;
varying vec3 loc;
void vertex(){loc=VERTEX;}
void fragment(){
 vec3 c=COLOR.rgb;
 float weave=(1.-smoothstep(.005,.036,length(fwidth(loc))))*sin(loc.y*195.)*sin((loc.x+loc.z)*238.);
 float steel=step(.78,loc.y)*step(loc.y,1.28)*step(abs(c.b-c.r),.19);
 ALBEDO=c*(.98+.1*weave)*(.79+.21*smoothstep(.05,1.6,loc.y));
 METALLIC=.42*steel;
 ROUGHNESS=.9-.45*steel;
}
