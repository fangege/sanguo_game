shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable, filter_linear_mipmap;
uniform bool waterway=true;
varying vec3 p;
varying vec3 n;
void vertex(){ p=VERTEX; n=NORMAL; }
void fragment(){
 vec2 uv=p.xz;
 vec3 wind=texture(detail,uv*.009).rgb;
 vec3 brush=texture(detail,uv*.034+wind.gr*.042).rgb;
 vec3 blades=texture(detail,vec2(uv.x+uv.y*.38,uv.y)*vec2(.213,.385)).rgb;
 vec3 tile=texture(layout_map,uv/vec2(130.,100.)+.5).rgb;
 float season=smoothstep(.17,.832,wind.g*.59+wind.r*.24+brush.r*.17);
 vec3 grass=mix(vec3(.216,.358,.207),vec3(.507,.569,.293),season);
 grass+=vec3(.058,.046,.013)*smoothstep(.47,.74,brush.g*.67+wind.b*.33);
 float flick=texture(detail,uv*vec2(.34,.19)+.1*blades.bg).r;
 grass*=.755+.11*brush.b+.20*blades.g+.184*flick;
 float river=abs(uv.x-(.775-2.075*cos(uv.y*.31415926)));
 float valley=waterway?1.-smoothstep(3.35,9.,river+2.*brush.r-1.):0.;
 grass=mix(grass,vec3(.186,.342,.208),.55*valley);
 grass=mix(grass,vec3(.58,.476,.272),tile.r*.48);
 // Each lane meets its crossing, then breaks into two worn wheel tracks.
 float row=floor((uv.y+15.)/30.);
 float bend=(1.46*sin(uv.x*.156+row*3.)+.47*sin(uv.x*.34+row)) * smoothstep(4.5,18.,abs(uv.x));
 float lane=abs(uv.y-row*30.+bend+.28*(brush.g-.5));
 vec3 earth=mix(vec3(.39,.278,.161),vec3(.755,.63,.415),.26+.56*brush.g+.21*blades.b);
 earth*=1.-.24*(1.-smoothstep(.05,.2,abs(lane-.49)));
 float track=1.-smoothstep(.60,1.52,lane+.45*(blades.g-.5)+.35*(brush.b-.5));
 grass=mix(grass,earth,track*(.94-.2*(1.-smoothstep(.05,.36,lane))*brush.b));
 float shore=valley*(1.-smoothstep(-.49,.35,p.y+.28*(blades.g-.5)));
 grass=mix(grass,mix(vec3(.343,.31,.232),vec3(.688,.587,.401),brush.g),shore);
 vec3 stone=mix(vec3(.212,.259,.223),vec3(.563,.501,.37),brush.g*.58+blades.b*.42);
 grass=mix(grass,stone,max(tile.g*.78,smoothstep(.12,.46,1.-n.y)));
 vec3 swamp=mix(vec3(.305,.352,.184),vec3(.12,.296,.268),smoothstep(.37,.6,wind.g*.48+brush.b*.52));
 float fringe=smoothstep(.7,1.,max(abs(uv.x)/72.,abs(uv.y)/57.));
 ALBEDO=mix(grass,swamp,tile.b*.95)*(1.-.25*fringe);
 ROUGHNESS=.97-.28*tile.b;
}
