shader_type spatial;
render_mode cull_disabled;
uniform bool market=false;
uniform bool herd=false;
void vertex(){
 float t=TIME+MODEL_MATRIX[3].x*.31+MODEL_MATRIX[3].z*.14;
 if(market){
  VERTEX.z+=.24*sin(t*3.-VERTEX.x*2.)*smoothstep(2.,3.2,VERTEX.x)*step(2.4,VERTEX.y);
 }else if(herd){
  // UV holds the local hinge, UV2 the heading and signed part number.
  float part=UV2.y;
  if(abs(part)>.5){
   float a=UV2.x;
   float f=t*(.96+.065*abs(part))+abs(part)*2.1;
   vec3 base=vec3(UV.x,part>0.0?1.32:1.49,UV.y);
   vec3 v=VERTEX-base;
   vec3 axis=vec3(cos(a),0.,-sin(a));
   vec3 side=vec3(sin(a),0.,cos(a));
   if(part>0.){
    float angle=part==3.?-.16+.17*sin(f):-.55-.59*sin(f)+.043*sin(5.*f);
    float x=dot(v,axis);
    VERTEX=base+axis*(x*cos(angle)-v.y*sin(angle))+side*dot(v,side);
    VERTEX.y+=x*sin(angle)+v.y*cos(angle);
    NORMAL=axis*(dot(NORMAL,axis)*cos(angle)-NORMAL.y*sin(angle))+side*dot(NORMAL,side)+vec3(0.,dot(NORMAL,axis)*sin(angle)+NORMAL.y*cos(angle),0.);
   }else{
    VERTEX+=side*(.29*sin(3.1*f)*max(0.,-v.y));
   }
  }
 }else{
  float wave=.106*sin(t*2.35+VERTEX.x*1.35+VERTEX.z*.77)+.035*sin(4.3*t+VERTEX.z*2.);
  float bend=smoothstep(.22,.72,VERTEX.y);
  VERTEX.x+=wave*bend;
  VERTEX.z+=.45*wave*bend;
  NORMAL.x+=bend*wave*.86;
 }
}
void fragment(){ ALBEDO=COLOR.rgb; ROUGHNESS=.85; }
