shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float steel=step(.8,COLOR.a);
	float cloth=step(.45,COLOR.a)-steel;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float glint=pow(max(0.,dot(reflect(-VIEW,n),normalize(vec3(-.25,.78,.56)))),9.);
	float brushed=.023*sin(local.y*296.+sin(local.x*41.))*steel*(1.-smoothstep(.006,.026,fwidth(local.y)));
	vec3 base=pow(COLOR.rgb,vec3(1.82));
	ALBEDO=base*(1.+brushed);
	METALLIC=steel*.46;
	ROUGHNESS=.79-.46*steel-.12*cloth;
	SPECULAR=.34+.22*steel;
	EMISSION=base*(.13+.14*rim+.1*cloth)+steel*(.32*glint+.08*rim)*vec3(.95,.97,1.);
}
