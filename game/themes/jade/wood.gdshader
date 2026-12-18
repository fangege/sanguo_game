shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
varying float shade;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 float gust=sin(TIME*1.54+anchor.x*.54+anchor.z*.28);
 VERTEX.x+=gust*max(0.,VERTEX.y-.9)*.026;
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.7+.117*clamp(VERTEX.y,0.,2.8);
}
void fragment(){
 vec3 v=floor(pos*vec3(14.,21.,14.));
 float grit=fract(sin(dot(v,vec3(1.73,34.67,51.42)))*7342.21);
 ALBEDO=COLOR.rgb*shade*(.74+.42*grit);
 ROUGHNESS=.9;
}
