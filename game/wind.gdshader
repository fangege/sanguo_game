shader_type spatial;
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
 VERTEX*=.81+.39*r;
 VERTEX.x+=.052*(VERTEX.y+.63)*sin(TIME*1.8+phase*.4);
 local=VERTEX;
}
void fragment(){
 float leaves=speckle(floor(local*46.));
 float cluster=speckle(floor(local*16.));
 ALBEDO=tint.rgb*(.7+.56*local.y+.35*cluster+.29*leaves);
 NORMAL=normalize(NORMAL+vec3(leaves-.5,cluster-.5,0.)*.4);
 ROUGHNESS=.93;
}
