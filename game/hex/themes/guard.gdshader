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
	float weave=.092*sin((local.x+.67*local.z)*275.)*sin(local.y*294.)*(1.-smoothstep(.008,.038,length(fwidth(local))));
	float brushed=.08*sin(local.y*296.+sin(local.x*41.))*steel*(1.-smoothstep(.006,.026,fwidth(local.y)));
	vec3 base=pow(COLOR.rgb,vec3(1.82));
	ALBEDO=base*(1.+brushed+weave*(.46+cloth*.66));
	METALLIC=steel*.46;
	ROUGHNESS=.77-.32*steel+.14*cloth-brushed;
	SPECULAR=.34+.22*steel;
	EMISSION=base*(.13+.14*rim+.1*cloth)+steel*(.32*glint+.08*rim)*vec3(.95,.97,1.);
}
