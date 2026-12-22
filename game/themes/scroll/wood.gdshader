shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float focus_depth=54.;
varying vec3 p;
varying float shade;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 shade=.77+.065*clamp(VERTEX.y,0.,3.)+.18*dot(axis,normalize(vec3(-.65,.9,.35)));
}
void fragment(){
 float front=1.-smoothstep(3.,min(14.,focus_depth*.87),-VERTEX.z);
 if(fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))))<front*.91)discard;
 float brush=texture(grain,(p.xz+p.y*.48)*.57).g;
 float mottling=texture(grain,(p.xy+p.z*.51)*1.82).r;
 float rim=smoothstep(.05,.25,abs(dot(normalize(NORMAL),normalize(VERTEX))));
 ALBEDO=COLOR.rgb*shade*(.58+.40*brush+.26*mottling)*(.79+.21*rim)+vec3(.065,.044,.019)*brush;
}
