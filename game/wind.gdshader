shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
varying vec3 local;
float speckle(vec3 p){
 vec3 q=fract(p*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yxz+33.33);
 return fract((q.x+q.y)*q.z);
}
void vertex(){
 float phase=MODEL_MATRIX[3].x*.9+MODEL_MATRIX[3].z;
 float r=speckle(floor(VERTEX*31.+.5)+floor(phase));
 VERTEX*=.93+.14*r;
 VERTEX.x+=(.04*sin(TIME*1.6+phase*.4)+.011*sin(TIME*3.1+phase))*(VERTEX.y+.65);
 local=VERTEX;
}
void fragment(){
 float leaves=speckle(floor(local*66.));
 float cluster=speckle(floor(local*16.));
 ALBEDO=tint.rgb*COLOR.r*(1.16+.42*local.y+.3*cluster+.32*leaves);
 NORMAL=normalize(NORMAL+vec3(leaves-.5,cluster-.5,0.)*.28);
 ROUGHNESS=.96;
}
