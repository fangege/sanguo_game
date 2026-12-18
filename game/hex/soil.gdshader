shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
varying vec3 pos;
varying vec3 n;
void vertex(){pos=VERTEX;n=NORMAL;}
void fragment(){
 vec2 uv=pos.xz;
 uv+=.39*texture(detail,uv*.011).rg;
 vec3 mass=texture(detail,uv*.017).rgb;
 vec3 fleck=texture(detail,uv*.064+mass.rb*.026).rgb;
 vec3 fine=texture(detail,uv*.49+fleck.bg*.042).rgb;
 float wet=clamp(.55*mass.r+.36*fleck.g+.24*fine.g,0.,1.);
 vec3 grass=mix(vec3(.59,.535,.184),vec3(.152,.329,.09),smoothstep(.21,.76,wet));
 grass*=.61+.47*fleck.r+.33*fine.g;
 float lane=abs(mod(uv.y+15.+.72*sin(uv.x*.18)+.41*(mass.g-.5),30.)-15.);
 vec3 dust=mix(vec3(.49,.312,.13),vec3(.92,.743,.416),fleck.r*.54+fine.b*.46);
 float track=1.-smoothstep(.05,.24,abs(lane-.67));
 grass=mix(grass,dust*(1.-track*.16),1.-smoothstep(1.05,1.67,lane+.37*(fine.r-.5)));
 float bank=1.-smoothstep(-.18,.19,pos.y+.13*(fleck.g-.5));
 grass=mix(grass,dust*.84,bank);
 float rock=smoothstep(.15,.43,1.-n.y+.3*(fleck.r-.5));
 vec3 stone=mix(vec3(.186,.179,.17),vec3(.66,.62,.54),fine.b*.32+fleck.g*.68);
 grass=mix(grass,stone,max(rock,smoothstep(2.2,4.2,pos.y)));
 ALBEDO=grass*(.82+.31*fine.r);
 NORMAL=normalize(NORMAL+.18*(fine-.5));
 ROUGHNESS=.86;
}
