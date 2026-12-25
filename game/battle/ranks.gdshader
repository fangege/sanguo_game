shader_type spatial;
render_mode cull_disabled;
// Vertex alpha stores rigid part IDs in the merged formation mesh.
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	float step_cycle=INSTANCE_CUSTOM.r*2.0-1.0;
	float hit=INSTANCE_CUSTOM.g*2.0-.8;
	float hip=mix(.7,.96,INSTANCE_CUSTOM.a);
	if(COLOR.a<.37){
		float lead=sign(VERTEX.x)*mix(1.0,sign(VERTEX.z),INSTANCE_CUSTOM.a);
		VERTEX.z+=lead*step_cycle*.52*max(hip-VERTEX.y,0.);
		VERTEX.y+=abs(step_cycle)*.06;
	}else if(COLOR.a<.8){
		VERTEX.z+=hit*.48*(VERTEX.y-hip);
		VERTEX.y-=hit*.19;
	}
	VERTEX.y+=abs(step_cycle)*.044;
	VERTEX*=INSTANCE_CUSTOM.b;
}
void fragment(){
	float fade=1.-smoothstep(.008,.044,length(fwidth(rest)));
	float weave=sin((rest.x+.63*rest.z)*197.)*cos(rest.y*212.);
	ALBEDO=COLOR.rgb*(.98+.1*weave*fade);
	ROUGHNESS=.84;
}
