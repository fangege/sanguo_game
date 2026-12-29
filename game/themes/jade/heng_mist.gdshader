shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float offset=0.;
uniform float density=.56;
float hash(vec2 p){
 vec3 a=fract(p.xyx*vec3(.103,.113,.109));
 a+=dot(a,a.zyx+31.32);
 return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 p=UV*2.-1.;
 vec2 t=p*vec2(4.,1.8)+vec2(offset-TIME*.064,offset*.3);
 float billow=.56*noise2(t)+.26*noise2(t*2.27)+.12*noise2(t*4.61)+.06*noise2(t*9.31);
 float rim=1.-smoothstep(.05,.99,dot(p,p));
 float band=smoothstep(.14,.76,billow+.21*rim-.35*abs(p.y));
 ALBEDO=mix(vec3(.68,.77,.79),vec3(1.,.986,.91),billow);
 ALPHA=density*rim*band*smoothstep(7.,16.,-VERTEX.z)*(1.-smoothstep(67.,109.,-VERTEX.z));
}
