shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D paint : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 crop;
uniform float grounding;
void vertex(){
 vec3 anchor=MODELVIEW_MATRIX[3].xyz;
 float size=length(MODEL_MATRIX[0].xyz);
 anchor.z+=grounding*size+.18;
 MODELVIEW_MATRIX=mat4(vec4(size,0.,0.,0.),vec4(0.,size,0.,0.),vec4(0.,0.,size,0.),vec4(anchor,1.));
}
void fragment(){
 vec4 a=texture(paint,(crop.xy+crop.zw*UV)/vec2(textureSize(paint,0)));
 ALBEDO=a.rgb;
 ALPHA=a.a;
 ALPHA_SCISSOR_THRESHOLD=.36;
}
