shader_type spatial;
void vertex(){
 VERTEX.y+=0.09*sin(VERTEX.x*0.7-TIME*2.0+VERTEX.z)+0.06*cos(VERTEX.z*1.7-TIME);
}
void fragment(){
 vec2 p=UV*vec2(1360.0,806.0);
 float a=sin(p.y*3.0+sin(p.x*0.4-TIME*1.9)+cos(p.x*0.73+p.y+TIME));
 float b=sin(p.x*0.7-TIME*2.8+p.y*2.5);
 ALBEDO=mix(vec3(0.023,0.224,0.245),vec3(0.13,0.47,0.48),a*.17+b*.1+.5)+vec3(.24)*smoothstep(1.87,2.,a+b);
 ROUGHNESS=.25;
 NORMAL=normalize(NORMAL+vec3(.09*b,.05*a,.04*b));
}
