shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
// Camera-space apertures preserve depth writes and the opaque shadow pass.
uniform int cut_count = 0;
uniform vec3 cut_centres[4];
uniform bool close_lens = false;
varying vec3 pos;
varying float top;
void vertex(){
	pos=VERTEX;
	top=abs(NORMAL.y);
}
float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	if (cut_count>0 && !IN_SHADOW_PASS) {
		for(int i=0;i<cut_count;i++){
			vec3 c=cut_centres[i];
			if(VERTEX.z<=c.z+0.15) continue;
			vec2 plane=close_lens ? VERTEX.xy*(c.z/VERTEX.z) : VERTEX.xy;
			float window=1.0-smoothstep(1.65,3.45,length((plane-c.xy)*vec2(0.87,1.08)));
			// Stable screen-door fade, avoiding transparent triangle sorting.
			if(window*.90>fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))) discard;
		}
	}
	vec3 base=COLOR.rgb;
	vec2 uv=top>.78?pos.xz:vec2(pos.x+pos.z,pos.y);
	float coarse=grain(floor(uv*vec2(3.,7.)));
	float fine=grain(floor(uv*25.));
	float patina=.915+.07*coarse+.10*fine;
	// Angular paving edges, a dark foot on the walls and fine fired tile ribs.
	float toe=mix(.73,1.,smoothstep(.0,1.75,pos.y));
	patina*=mix(toe,1.,smoothstep(.45,.95,top));
	if(base.b>base.r*1.14 && top>.52){
		float rib=max(abs(dFdx(uv.x)),abs(dFdy(uv.x)));
		patina+=.09*cos((uv.x+uv.y)*24.)*(1.-smoothstep(.07,.28,rib));
	}
	// Ground mottling is continuous over the plaza. Keep roof reds saturated.
	if(top>.96 && pos.y<.31){
		float broad=texture(detail,uv*.048).g;
		float fine_sand=texture(detail,uv*.25).r;
		patina*=.66+.32*broad+.26*fine_sand;
		if(base.r-base.g>.1)patina*=.94+.18*(broad-.5);
	}
	ALBEDO=base*patina*mix(.99,.78,smoothstep(.58,.96,top));
	ROUGHNESS=.9;
}
