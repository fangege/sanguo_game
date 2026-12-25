shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable,filter_linear_mipmap;
uniform sampler2D pasture : source_color,repeat_enable,filter_linear_mipmap;
uniform bool waterway=true;
uniform bool siege=false;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz;
 vec3 cloud=texture(detail,uv*.0046).rgb;
 vec3 wind=texture(detail,uv*.017+cloud.gr*.07).rgb;
 vec3 tuft=texture(detail,uv*.087+wind.rg*.063).rgb;
 vec3 fine=texture(detail,uv*vec2(.241,.352)).rgb;
 vec3 tile=texture(layout_map,(uv+2.7*(wind.rg-.5))/vec2(130.,100.)+.5).rgb;
 vec3 moss=texture(pasture,uv*.026+wind.gb*.022).rgb;
 float sun=smoothstep(.22,.77,.45*wind.b+.33*cloud.g+.22*tuft.g);
 vec3 grass=mix(vec3(.175,.385,.243),vec3(.423,.565,.242),sun);
 grass*=.83+.12*tuft.g+.13*fine.b+.11*(moss.g-.38);
 grass=mix(grass,vec3(.53,.487,.251),tile.r*(.43+.19*wind.b));
 float slope=smoothstep(.19,1.3,p.y);
 vec3 fern=mix(vec3(.094,.257,.202),vec3(.289,.415,.194),.75*sun+.25*tuft.b);
 vec3 rock=mix(vec3(.242,.314,.322),vec3(.49,.537,.504),.52*tuft.r+.48*fine.g);
 vec3 upland=mix(fern,rock,smoothstep(.38,.83,.5*wind.g+.21*tuft.b+.33*slope));
 grass=mix(grass,upland,tile.g*(.56+.40*slope));
 float row=floor((uv.y+15.)/30.);
 float bend=sin(uv.x*.127+row*2.7)*3.1+sin(uv.x*.274)*.91;
 float lane=abs(uv.y-row*30.+bend*smoothstep(4.,24.,abs(uv.x))+.22*(tuft.g-.5));
 float width=1.19-.38*abs(row);
 float path=1.-smoothstep(.41,1.4,(lane+.62*(fine.b-.5)+.72*(tuft.g-.5))/width);
 path*=1.-.85*smoothstep(.3,1.2,p.y);
 vec3 dust=mix(vec3(.42,.302,.172),vec3(.69,.57,.367),.65*tuft.g+.35*fine.r);
 grass=mix(grass,dust,path*(.78+.21*tuft.r));
 if(waterway){
  float shore=1.-smoothstep(-.46,.21,p.y+.14*(fine.g-.5));
  grass=mix(grass,mix(vec3(.42,.36,.25),vec3(.685,.63,.424),tuft.g),shore);
 }
 ALBEDO=grass*(.815+.245*cloud.b);
 ROUGHNESS=.97;
}
