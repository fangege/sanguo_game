shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D layout_map : repeat_disable,filter_linear_mipmap;
uniform bool waterway=true;
varying vec3 p;
varying vec3 n;
void vertex(){ p=VERTEX; n=NORMAL; }
void fragment(){
 vec2 uv = p.xz;
 vec3 wash = texture(detail,uv*.015).rgb;
 vec3 paint = texture(detail,uv*.061+wash.rg*.18).rgb;
 float straw = texture(detail,vec2(uv.x+uv.y*.65,uv.y)*vec2(.31,.76)).g;
 vec3 mask = texture(layout_map,uv/vec2(130.,100.)+.5).rgb;
 float patch = smoothstep(.2,.84,wash.r*.6+paint.r*.24+wash.b*.16);
 vec3 grass = mix(vec3(.195,.428,.175),vec3(.6,.681,.243),patch);
 grass *= .88+.14*paint.g+.08*straw;
 float edge = abs(uv.x-(.775-2.075*cos(uv.y*.31415926)));
 float border = waterway ? 1.-smoothstep(3.8,8.,edge) : 0.;
 grass = mix(grass,vec3(.19,.46,.22),.56*border);
 grass = mix(grass,vec3(.67,.59,.245),mask.r*.46);
 // Warm footpaths with a grassy seam and worn wheel tracks.
 float lane = abs(mod(uv.y+15.+.56*sin(uv.x*.18)+.25*(paint.r-.5),30.)-15.);
 vec3 dust = mix(vec3(.66,.421,.182),vec3(.98,.813,.497),.16+paint.b*.79);
 dust *= 1.-.17*(1.-smoothstep(.02,.16,abs(lane-.5)));
 grass = mix(grass,dust,(1.-smoothstep(.65,1.32,lane+.37*(paint.b-.5)))*.86);
 float bank = border * (1.-smoothstep(-.65,.75,p.y+.23*paint.g));
 grass=mix(grass,vec3(.843,.754,.528),bank);
 vec3 stone=mix(vec3(.315,.33,.445),vec3(.799,.741,.585),wash.g);
 grass=mix(grass,stone,max(mask.g*.69,smoothstep(.14,.41,1.-n.y)));
 vec3 swamp=mix(vec3(.31,.405,.145),vec3(.125,.402,.394),smoothstep(.43,.61,wash.g*.56+paint.b*.44));
 ALBEDO=mix(grass,swamp,mask.b*.94);
 ROUGHNESS=.88-.41*mask.b;
}
