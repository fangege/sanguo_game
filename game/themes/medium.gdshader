shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bones : filter_linear, repeat_disable;
uniform float row;
uniform sampler2D wood_map : filter_linear_mipmap, repeat_disable;
uniform bool has_timber=false;
varying vec2 timber_uv;
varying vec3 pigment;
varying float category;
varying vec3 rest;
uniform sampler2D surface_map : filter_linear_mipmap,repeat_enable;
uniform float grain_scale=0.;

mat4 skin(float joint){
	vec2 texel=1.0/vec2(textureSize(bones,0));
	vec2 p=vec2(round(joint)*3.0+.5,row+.5)*texel;
	vec2 dx=vec2(texel.x,0.);
	return transpose(mat4(textureLod(bones,p,0.),textureLod(bones,p+dx,0.),
		textureLod(bones,p+dx*2.,0.),vec4(0.,0.,0.,1.)));
}
uniform vec3 paint;
uniform bool officer=false;
uniform sampler2D portrait_map : source_color, filter_linear_mipmap, repeat_disable;
void vertex(){
	timber_uv=CUSTOM0.xy;
	pigment=UV.y>0.0?min(paint*UV.y,vec3(1.0)):COLOR.rgb;
	category=COLOR.a*255.;
	if(officer && abs(category-1.)<.4){
		// Retain the signature colours of the officer, with the army tint on textiles.
		pigment=mix(pigment,paint*(.42+.65*max(pigment.r,max(pigment.g,pigment.b))),.29);
	}
	rest=VERTEX*grain_scale;
	mat4 pose=skin(UV.x);
	if(UV2.y>.001)pose=pose*(1.-UV2.y)+skin(UV2.x)*UV2.y;
	VERTEX=(pose*vec4(VERTEX,1.)).xyz;
	NORMAL=normalize(mat3(pose)*NORMAL);
}
void fragment(){
	vec3 base=OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
	float kind=round(category);
	vec2 uv=rest.xy+rest.z*vec2(.87,.23);
	if(kind==3.||kind==11.)uv=vec2(rest.x+rest.z+rest.y*.24,rest.y-.35*rest.z+.23*rest.x)*vec2(3.1,1.6);
	vec4 tex=texture(surface_map,uv)-.5;
	if(grain_scale==0.)tex=vec4(0.);
	float tone=.96+.36*tex.a+.16*tex.r;
	float rough=.74-.22*tex.a;
	float metal=0.;
	if(kind==1.){
		tone=.96+.52*tex.b+.21*tex.r;
		rough=.91-.12*tex.b;
	}else if(kind==3.||kind==11.){
		tone=.98+.31*tex.g+.2*tex.r;
		rough=kind==3.?.73:.82;
	}else if(kind==4.||kind==5.){
		float gilt=step(4.5,kind);
		tone=1.025+.21*tex.g+.13*tex.r;
		metal=.45+.09*gilt;
		rough=.46-.07*gilt-.2*tex.g+.13*tex.a;
	}else if(kind==6.){
		tone=.91+.53*tex.g+.18*tex.r;
		rough=.92;
	}else if(kind==12.){
		tone=1.+.06*tex.r;
	}
	ALBEDO=base*max(tone,.55);
	ROUGHNESS=clamp(rough,.29,.98);
	METALLIC=metal;
	EMISSION=.21*ALBEDO+metal*vec3(.085,.105,.12);
	if(officer && kind==20.){
		ALBEDO=texture(portrait_map,timber_uv).rgb*base;
		EMISSION=.22*ALBEDO;
		ROUGHNESS=.88;
	}
	if(has_timber && timber_uv.y>.05){
		float fiber=texture(wood_map,timber_uv).r;
		float tint=OUTPUT_IS_SRGB ? fiber : pow(fiber,2.2);
		ALBEDO=base*tint;
		ROUGHNESS=clamp(1.08-.18*fiber,.86,.98);
		EMISSION=ALBEDO*.15;
	}
}
