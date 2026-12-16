shader_type spatial;
render_mode cull_disabled;
varying float fold;
void vertex(){
 float t=TIME*3.+MODEL_MATRIX[3].x*.5;
 fold=sin(VERTEX.x*4.-t+VERTEX.y*.83);
 float a=max(0.,VERTEX.x);
 VERTEX.z+=a*(.16*fold+.04*sin(t*2.+VERTEX.y*4.));
 VERTEX.y+=a*(.046*fold-.065);
}
void fragment(){ALBEDO=COLOR.rgb*(.92+.12*fold);EMISSION=.18*COLOR.rgb;}
