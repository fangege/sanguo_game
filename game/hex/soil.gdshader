shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable,filter_linear_mipmap;
uniform bool waterway=true;
varying vec3 pos;
varying vec3 n;
void vertex(){pos=VERTEX;n=NORMAL;}
void fragment(){
 vec2 uv=pos.xz;
 uv+=.39*texture(detail,uv*.011).rg;
 vec3 mass=texture(detail,uv*.017).rgb;
 vec3 fleck=texture(detail,uv*.064+mass.rb*.026).rgb;
 vec3 fine=texture(detail,uv*.49+fleck.bg*.042).rgb;
 // Fade sub-texel relief as the camera pulls back.
 vec2 weave=vec2(dot(pos.xz,vec2(.87,.49)),dot(pos.xz,vec2(-.49,.87)));
 vec3 tuft=texture(detail,weave*vec2(1.12,.36)+fleck.rb*.018).rgb;
 vec3 grit=texture(detail,weave*1.41).rgb;
 float near_weight=1.-smoothstep(.055,.175,length(fwidth(pos.xz)));
 float wet=clamp(.55*mass.r+.36*fleck.g+.24*fine.g,0.,1.);
 vec3 grass=mix(vec3(.59,.535,.184),vec3(.152,.329,.09),smoothstep(.21,.76,wet));
 grass*=.61+.47*fleck.r+.33*fine.g;
 grass=mix(grass,vec3(.62,.44,.174),.18*(1.-smoothstep(.08,.47,pos.y)));
 grass*=1.+near_weight*(.49*(tuft.g-.5)+.19*(grit.r-.5));
 float lane=abs(mod(uv.y+15.+.72*sin(uv.x*.18)+.41*(mass.g-.5),30.)-15.);
 vec3 dust=mix(vec3(.49,.312,.13),vec3(.92,.743,.416),fleck.r*.54+fine.b*.46);
 dust*=1.+near_weight*(.41*(grit.b-.5)+.16*smoothstep(.71,.85,grit.r));
 float track=(1.-smoothstep(.035,.19,abs(lane-.67+.065*(fine.r-.5))))*(.66+.78*fleck.g);
 grass=mix(grass,dust*(1.-track*.22),1.-smoothstep(1.05,1.67,lane+.37*(fine.r-.5)));
 // Match the river bend in country.gd. Low plains also sit near y=0.
 float shore=1.-smoothstep(3.35,4.52,abs(pos.x-(.775-2.075*cos(pos.z*.31415926)))+.4*(fleck.g-.5));
 float bank=float(waterway)*shore*(1.-smoothstep(-.2,.23,pos.y+.13*(fleck.g-.5)+.075*(grit.r-.5)));
 grass=mix(grass,dust*.84,bank);
 float rock=smoothstep(.15,.43,1.-n.y+.3*(fleck.r-.5));
 vec3 stone=mix(vec3(.186,.179,.17),vec3(.66,.62,.54),fine.b*.32+fleck.g*.68);
 grass=mix(grass,stone,max(rock,smoothstep(2.2,4.2,pos.y)));
 vec3 ground_type=texture(layout_map,(pos.xz+vec2(65.,50.))/vec2(130.,100.)).rgb;
 float marsh=smoothstep(.36,.7,ground_type.b);
 float pool=marsh*smoothstep(.47,.66,mass.g*.55+fleck.r*.45);
 grass=mix(grass,grass*vec3(.85,.81,.67),ground_type.r*.5);
 grass=mix(grass,stone*.85,ground_type.g*.56);
 grass=mix(grass,mix(vec3(.20,.24,.13),vec3(.10,.23,.22),pool),marsh*.85);
 ALBEDO=grass*(.82+.31*fine.r);
 NORMAL=normalize(NORMAL+.18*(fine-.5)+.14*near_weight*(grit-.5));
 ROUGHNESS=mix(.86,.29,pool);
}
