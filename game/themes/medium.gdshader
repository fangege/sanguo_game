shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bones : filter_linear, repeat_disable;
uniform float row;
uniform sampler2D wood_map : filter_linear_mipmap, repeat_disable;
uniform bool has_timber=false;
varying vec2 timber_uv;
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
	timber_uv=CUSTOM0.xy;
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
	if(has_timber && timber_uv.y>.05){
		float fiber=texture(wood_map,timber_uv).r;
		float tint=OUTPUT_IS_SRGB ? fiber : pow(fiber,2.2);
		ALBEDO=base*tint;
		ROUGHNESS=clamp(1.08-.18*fiber,.86,.98);
		EMISSION=ALBEDO*.15;
	}
}
