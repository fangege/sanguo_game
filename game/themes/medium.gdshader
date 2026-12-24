shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bones : filter_linear, repeat_disable;
uniform float row;
varying vec3 pigment;
varying float steel;

mat4 skin(float joint){
	vec2 texel=1.0/vec2(textureSize(bones,0));
	vec2 p=vec2(round(joint)*3.0+.5,row+.5)*texel;
	vec2 dx=vec2(texel.x,0.);
	return transpose(mat4(textureLod(bones,p,0.),textureLod(bones,p+dx,0.),
		textureLod(bones,p+dx*2.,0.),vec4(0.,0.,0.,1.)));
}
uniform vec3 paint;
void vertex(){
	pigment=UV.y>0.0?min(paint*UV.y,vec3(1.0)):COLOR.rgb;
	steel=COLOR.a;
	mat4 pose=skin(UV.x);
	if(UV2.y>.001)pose=pose*(1.-UV2.y)+skin(UV2.x)*UV2.y;
	VERTEX=(pose*vec4(VERTEX,1.)).xyz;
	NORMAL=normalize(mat3(pose)*NORMAL);
}
void fragment(){
	vec3 base=OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
	ALBEDO=base;
	ROUGHNESS=.78-.44*steel;
	METALLIC=.43*steel;
	EMISSION=.24*base+steel*vec3(.045,.055,.066);
}
