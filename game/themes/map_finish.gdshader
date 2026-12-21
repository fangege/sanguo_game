shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform int style_id = 0;
uniform float block_size = 4.0;
float lum(vec3 c){return dot(c,vec3(.26,.62,.12));}
float paper(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 c=texture(scene_tex,uv).rgb;
	float l=lum(c);
	if(style_id==5){
		vec3 a=texture(scene_tex,uv+px*vec2(.94,.67)).rgb;
		vec3 b=texture(scene_tex,uv-px*vec2(.94,.67)).rgb;
		float line=smoothstep(.07,.44,abs(lum(a)-lum(b)));
		float fiber=paper(floor(uv/px*vec2(.38,1.)));
		float grain=paper(floor(uv/px));
		c=mix(c,vec3(.12,.13,.096),line*.31)+.055*(grain-.5)+.036*(fiber-.5);
		c=mix(c,vec3(.905,.791,.588),.037+.09*smoothstep(.32,.48,abs(uv.y-.5)));
	}
	if(style_id==1){
		vec2 d=px*1.42;
		float a=lum(texture(scene_tex,uv+vec2(d.x,0.)).rgb)-lum(texture(scene_tex,uv-vec2(d.x,0.)).rgb);
		float b=lum(texture(scene_tex,uv+vec2(0.,d.y)).rgb)-lum(texture(scene_tex,uv-vec2(0.,d.y)).rgb);
		float ink=smoothstep(.055,.38,length(vec2(a,b)));
		float grain=paper(floor(uv/px));
		vec3 wash=mix(vec3(.085,.142,.14),vec3(.973,.939,.814),smoothstep(.05,.83,l));
		float dye=smoothstep(.045,.24,max(c.r,c.b)-c.g);
		c=mix(wash,c,.14+.51*dye)* (1.-.58*ink)+.037*(grain-.5);
	}else if(style_id==2){
		float edge=dot(uv-.5,uv-.5);
		vec3 shade=mix(vec3(.07,.105,.17),vec3(.96,.68,.42),smoothstep(.19,.92,l));
		c=mix(c,shade,.30)*(1.04-.67*edge)+vec3(.045,.015,.0);
	}else if(style_id==4){
		vec3 soft=texture(scene_tex,uv+px*vec2(1.3,.8)).rgb+texture(scene_tex,uv-px*vec2(1.3,.8)).rgb;
		float sunlit=smoothstep(.24,.83,l);
		c=mix(vec3(l),c,.96)+.052*(2.*c-soft);
		c*=mix(vec3(.88,.95,1.05),vec3(1.07,1.025,.94),sunlit);
		c+=vec3(.014,.023,.039)*(1.-sunlit);
		c=mix(c,vec3(.62,.72,.79),.083*(1.-smoothstep(.0,.48,uv.y)));
		c*=1.02-.23*dot(uv-.5,uv-.5);
	}else if(style_id==3){
		vec2 cell=floor(uv/(px*block_size));
		c=texture(scene_tex,(cell+.5)*px*block_size).rgb;
		float d=mod(cell.x+cell.y,2.)*.32;
		c=clamp(mix(vec3(lum(c)),c,1.24),0.,1.);
		c=floor(c*9.+.34+d)/9.;
	}
	COLOR=vec4(c,1.);
}
