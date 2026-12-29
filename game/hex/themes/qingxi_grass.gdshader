shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable,filter_linear_mipmap;
uniform sampler2D pasture : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D march_lanes : repeat_disable,filter_linear;
uniform bool waterway=true;
uniform bool siege=false;
varying vec3 p;
varying vec3 slope_normal;
void vertex(){p=VERTEX;slope_normal=NORMAL;}
void fragment(){
 vec2 uv=p.xz;
 vec3 cloud=texture(detail,uv*.0046).rgb;
 vec3 wind=texture(detail,uv*.017+cloud.gr*.07).rgb;
 vec3 tuft=texture(detail,uv*.087+wind.rg*.063).rgb;
 vec3 fine=texture(detail,uv*vec2(.241,.352)).rgb;
 vec3 tile=texture(layout_map,(uv+2.7*(wind.rg-.5))/vec2(130.,100.)+.5).rgb;
 vec3 moss=texture(pasture,uv*.026+wind.gb*.022).rgb;
 float sun=smoothstep(.22,.77,.45*wind.b+.33*cloud.g+.22*tuft.g);
 vec3 grass=mix(vec3(.124,.363,.217),vec3(.341,.576,.191),sun);
 grass*=.83+.12*tuft.g+.13*fine.b+.11*(moss.g-.38);
 grass=mix(grass,vec3(.384,.536,.214),tile.r*(.24+.19*wind.b));
 float height=smoothstep(.1,3.8,p.y);
 float slope=smoothstep(.028,.25,1.-normalize(slope_normal).y);
 vec3 fern=mix(vec3(.083,.316,.172),vec3(.294,.509,.175),.75*sun+.25*tuft.b);
 vec3 rock=mix(vec3(.242,.314,.322),vec3(.49,.537,.504),.52*tuft.r+.48*fine.g);
 vec3 upland=mix(fern,rock,slope*smoothstep(.31,.63,.54*wind.g+.36*tuft.b));
 grass=mix(grass,upland,tile.g*(.32+.37*slope));
 grass*=.92+.19*height;
 grass*=1.-.27*slope;
 grass=mix(grass,rock,slope*.55);
 grass*=1.-.19*tile.g+.12*height;
 float row=floor((uv.y+15.)/30.);
 vec3 offsets=(texture(march_lanes,vec2((uv.x*.5+32.5)/65.,.5)).rgb-.5)*16.;
 float bend=-(row<-.5?offsets.r:(row>.5?offsets.b:offsets.g));
 float lane=abs(uv.y-row*30.+bend+.22*(tuft.g-.5));
 float width=1.19-.38*abs(row);
 float path=1.-smoothstep(.41,1.4,(lane+.62*(fine.b-.5)+.72*(tuft.g-.5))/width);
 path*=1.-.38*slope-.1*height;
 grass*=1.-.12*exp(-28.*pow(abs(lane-.47*width),2.));
 vec3 dust=mix(vec3(.42,.302,.172),vec3(.69,.57,.367),.65*tuft.g+.35*fine.r);
 grass=mix(grass,dust,path*(.78+.21*tuft.r));
 if(waterway){
  float shore=1.-smoothstep(-.46,.21,p.y+.14*(fine.g-.5));
  grass=mix(grass,mix(vec3(.42,.36,.25),vec3(.685,.63,.424),tuft.g),shore);
 }
 ALBEDO=grass*(.787+.268*cloud.b);
 ROUGHNESS=.97;
}
