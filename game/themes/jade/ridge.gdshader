shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
varying vec3 axis;
uniform sampler2D details : filter_linear_mipmap,repeat_enable;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 uv=world.xz*.19+vec2(.18,-.34)*world.y;
 vec3 chip=texture(details,uv).rgb;
 vec3 grain=texture(details,uv*3.8).rgb;
 float ledge=abs(fract(world.y*.61+world.z*.057+chip.r*.51)-.5);
 float seam=smoothstep(.02,.155,ledge);
 vec3 slate=mix(vec3(.139,.15,.19),vec3(.474,.439,.392),chip.b*.64+grain.r*.36);
 float ice=max(smoothstep(991.,1159.,world.x)*(1.-smoothstep(90.,186.,world.z)),smoothstep(12.,17.,world.y));
 float cap=smoothstep(.26,.64,axis.y+.39*(chip.g-.48));
 vec3 lichen=mix(vec3(.252,.299,.161),vec3(.81,.855,.94),ice);
 float humidity=smoothstep(.26,.71,chip.g*.7+grain.b*.3);
 slate=mix(slate,slate*vec3(.68,.91,.83),humidity*(1.-ice));
 lichen=mix(lichen,vec3(.14,.254,.135),humidity*.56*(1.-ice));
 ALBEDO=mix(slate*(.62+.38*seam),lichen,cap*(.5+.5*ice))*(.71+.52*grain.g);
 NORMAL=normalize(NORMAL+.38*(grain-.5));
 ROUGHNESS=.92;
}
