shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surface_map : repeat_enable,filter_linear_mipmap;
varying vec3 rest;
varying float top;
void vertex(){rest=VERTEX;top=abs(NORMAL.y);}
void fragment(){
	float kind=round(COLOR.a*255.);
	vec2 uv=top>.78?rest.xz:vec2(rest.x+rest.z,rest.y);
	vec4 t=texture(surface_map,uv)-.5;
	float tone=.97+.41*t.r+.23*t.a;
	float rough=.93;
	float metal=0.;
	float fade=1.-smoothstep(.024,.12,length(fwidth(rest)));
	if(kind==14.&&top<.78){
		vec2 q=uv*vec2(1.96,4.4);
		q.x+=.5*mod(floor(q.y),2.);
		vec2 e=.5-abs(fract(q)-.5);
		float d=min(2.*e.x,e.y)+t.r*.035;
		tone+=fade*(.32*smoothstep(.008,.052,d)-.32+.11*smoothstep(.03,.06,d)*(1.-smoothstep(.06,.1,d)));
	}else if(kind==8.){
		tone=.965+.32*t.r+.15*t.g;rough=.64-.21*t.r;
	}else if(kind==6.){
		tone=.91+.53*t.g+.19*t.r;rough=.89;
	}else if(kind==4.||kind==5.){
		tone=1.03+.21*t.g+.15*t.r;rough=.46-.21*t.g;metal=.43;
	}else if(kind==1.){
		tone=.97+.53*t.b+.18*t.r;
	}else if(kind==0.){
		tone=1.;rough=.81;
	}
	vec3 base=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ALBEDO=base*max(.5,tone);
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.29,.99);
}
