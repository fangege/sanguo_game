shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float focus_depth=54.;
varying vec3 p;
varying float shade;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.69+.12*clamp(VERTEX.y,0.,3.);
}
void fragment(){
 float front=1.-smoothstep(3.,min(14.,focus_depth*.87),-VERTEX.z);
 if(fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))))<front*.91)discard;
 float brush=texture(grain,(p.xz+p.y*.48)*.72).g;
 vec3 hue=mix(COLOR.rgb,vec3(.12,.32,.23),.41);
 ALBEDO=hue*shade*(.75+.48*brush)+vec3(.05,.04,.017)*brush;
}
