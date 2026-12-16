shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 coord;
varying vec3 axis;
varying float foot;
void vertex(){
 coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=abs(mat3(MODEL_MATRIX)*NORMAL);
 foot=VERTEX.y;
}
vec3 slate(vec2 p){
 vec2 q=p*.157;
 return textureGrad(atlas,vec2(.01,.51)+.48*(1.-abs(fract(q*.5)*2.-1.)),dFdx(q)*.48,dFdy(q)*.48).rgb;
}
void fragment(){
 vec3 w=pow(abs(axis),vec3(3.));
 w/=max(.001,dot(w,vec3(1.)));
 vec3 rock=slate(coord.zy)*w.x+slate(coord.xz)*w.y+slate(coord.xy)*w.z;
 ALBEDO=rock*(.69+.41*smoothstep(-.38,.38,foot))*mix(vec3(1.),vec3(.72,.94,.62),w.y*.73);
 ROUGHNESS=.9;
}
