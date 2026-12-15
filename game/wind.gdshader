shader_type spatial;
uniform vec4 tint : source_color;
void vertex(){
 float height=VERTEX.y+.5;
 float a=atan(VERTEX.z,VERTEX.x);
 float phase=MODEL_MATRIX[3].x*3.+MODEL_MATRIX[3].z;
 float r=sin(a*5.+phase)*.14+cos(a*11.)*.13;
 VERTEX.xz*=1.+r;
 VERTEX.y+=r*.46*(1.-height);
 VERTEX.x+=.073*height*sin(TIME*2.+phase*.4);
}
void fragment(){
 ALBEDO=tint.rgb*(.97-UV.y*.26);
 ROUGHNESS=.93;
}
