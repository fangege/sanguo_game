shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec3 c=COLOR.rgb;
 float row=floor(pos.y*3.2);
 vec2 p=vec2((pos.x+pos.z)*1.42+row*.5,pos.y*3.2);
 float joints=smoothstep(.43,.5,max(abs(fract(p.x)-.5),abs(fract(p.y)-.5)));
 float stone=1.-smoothstep(.025,.108,abs(c.r-.57)+abs(c.g-.525));
 float light=step(.98,c.r)*step(.62,c.g)*step(c.b,.27);
 float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
 ALBEDO=c*(.74+.3*smoothstep(.0,2.1,pos.y))*(1.-.32*joints*stone)+vec3(.09,.056,.02)*rim;
 EMISSION=light*vec3(1.,.54,.08)*(.63+.11*sin(TIME*4.+pos.x));
 ROUGHNESS=.66;
}
