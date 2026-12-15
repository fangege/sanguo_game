shader_type spatial;
render_mode cull_disabled;
void vertex(){
 float k=clamp(-VERTEX.y/1.45,0.,1.);
 VERTEX.z+=k*(.09*sin(TIME*5.+VERTEX.x*9.+VERTEX.y*6.)+.045*cos(VERTEX.x*17.+TIME*2.));
}
void fragment(){ALBEDO=COLOR.rgb;ROUGHNESS=.72;}
