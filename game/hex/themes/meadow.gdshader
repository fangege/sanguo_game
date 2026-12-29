shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable, filter_linear_mipmap;
uniform sampler2D pasture : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D march_lanes : repeat_disable,filter_linear;
uniform bool waterway=true;
uniform bool siege=false;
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
 // Blend two differently oriented scales across the open field.
 vec2 meadow=uv*.0305+.009*(brush.rg-.5);
 vec3 dry=texture(pasture,meadow).rgb;
 vec3 herbs=texture(pasture,mat2(vec2(.96,.95),vec2(-.95,.96))*meadow+.34).rgb;
 vec3 paint=mix(dry,herbs,smoothstep(.34,.66,wind.g));
 vec3 moss=paint*vec3(.898,1.021,1.34)+vec3(.0,.014,.043);
 grass=mix(grass,moss,.69)*(.88+.19*season+.12*wind.b);
 float river=abs(uv.x-(.775-2.075*cos(uv.y*.31415926)));
 float valley=waterway?1.-smoothstep(3.35,9.,river+2.*brush.r-1.):0.;
 grass=mix(grass,vec3(.186,.342,.208),.55*valley);
 grass=mix(grass,vec3(.58,.476,.272),tile.r*.48);
 // Each lane meets its crossing, then breaks into two worn wheel tracks.
 float row=floor((uv.y+15.)/30.);
 vec3 offsets=(texture(march_lanes,vec2((uv.x*.5+32.5)/65.,.5)).rgb-.5)*16.;
 float bend=-(row<-.5?offsets.r:(row>.5?offsets.b:offsets.g));
 float lane=abs(uv.y-row*30.+bend+.36*(brush.g-.5));
 float secondary=step(.5,abs(row));
 if(siege){lane+=secondary*4.*smoothstep(-21.,-4.,uv.x);}
 float width=1.18-.44*secondary+.13*brush.b;
 vec3 earth=mix(vec3(.383,.279,.166),vec3(.763,.623,.408),.27+.48*brush.g+.24*blades.b);
 earth*=.85+.31*flick;
 earth*=1.-.26*(1.-smoothstep(.037,.153,abs(lane-.49*width)));
 float track=1.-smoothstep(.54,1.38,(lane+.57*(blades.g-.5)+.39*(brush.b-.5))/width);
 float broken=secondary*smoothstep(8.,43.,abs(uv.x))*(1.-smoothstep(.18,.57,brush.g));
 grass=mix(grass,earth,track*(.96-.27*(1.-smoothstep(.05,.36,lane))*brush.b)*(1.-broken*.9));
 float shore=valley*(1.-smoothstep(-.49,.35,p.y+.28*(blades.g-.5)));
 grass=mix(grass,mix(vec3(.343,.31,.232),vec3(.688,.587,.401),brush.g),shore);
 vec3 stone=mix(vec3(.212,.259,.223),vec3(.563,.501,.37),brush.g*.58+blades.b*.42);
 grass=mix(grass,stone,max(tile.g*.70,smoothstep(.031,.25,1.-n.y))*(1.-.68*track));
 vec3 swamp=mix(vec3(.305,.352,.184),vec3(.12,.296,.268),smoothstep(.37,.6,wind.g*.48+brush.b*.52));
 grass*=1.-.26*smoothstep(.025,.20,1.-n.y)+.08*smoothstep(.35,2.3,p.y);
 float fringe=smoothstep(.7,1.,max(abs(uv.x)/72.,abs(uv.y)/57.));
 float sky=texture(detail,uv*.0038+vec2(.16,.24)).b;
 float shade=smoothstep(.44,.7,sky*.79+wind.g*.21);
 vec3 light=mix(vec3(1.05,1.03,.998),vec3(.76,.84,.94),shade);
 ALBEDO=mix(grass,swamp,tile.b*.95)*(1.-.25*fringe)*light;
 ROUGHNESS=.97-.28*tile.b;
}
