shader_type spatial;
render_mode cull_disabled;
varying vec3 rest;
void vertex(){
 rest=VERTEX;
 float k=clamp(-VERTEX.y/1.45,0.,1.);
 VERTEX.z+=k*(.09*sin(TIME*5.+VERTEX.x*9.+VERTEX.y*6.)+.045*cos(VERTEX.x*17.+TIME*2.));
}
void fragment(){
 float fade=1.-smoothstep(.005,.034,length(fwidth(rest)));
 float weave=sin(rest.y*208.)*cos((rest.x+rest.z)*227.);
 ALBEDO=COLOR.rgb*(.98+.11*fade*weave);
 ROUGHNESS=.9;
}
