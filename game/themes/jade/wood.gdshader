shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
varying float shade;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 float gust=sin(TIME*1.54+anchor.x*.54+anchor.z*.28);
 float flutter=sin(TIME*2.28+VERTEX.z*1.41+anchor.z);
 VERTEX.x+=(gust+.17*flutter)*max(0.,VERTEX.y-.9)*.029;
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.7+.117*clamp(VERTEX.y,0.,2.8);
}
void fragment(){
 vec3 v=floor(pos*vec3(14.,21.,14.));
 float grit=fract(sin(dot(v,vec3(1.73,34.67,51.42)))*7342.21);
 float crown=smoothstep(.73,1.,shade);
 float copse=.5+.5*sin(pos.x*.201+pos.z*.28+sin(pos.z*.14));
 vec3 tone=mix(vec3(.67,.83,.86),vec3(1.07,1.01,.91),.67*crown+.33*copse);
 ALBEDO=COLOR.rgb*shade*tone*(.81+.26*grit);
 ROUGHNESS=.9;
}
