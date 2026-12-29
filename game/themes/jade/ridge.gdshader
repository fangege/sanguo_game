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
 float split=texture(details,world.xz*.058+world.y*vec2(.051,-.009)).b;
 float ledge=abs(fract(world.y*.43+world.z*.082+world.x*.065+chip.r*.68+split*.39)-.5);
 float seam=smoothstep(.02,.155,ledge);
 vec3 slate=mix(vec3(.139,.15,.19),vec3(.474,.439,.392),chip.b*.64+grain.r*.36);
 float ice=max(smoothstep(991.,1159.,world.x)*(1.-smoothstep(105.,191.,world.z)),smoothstep(19.,26.,world.y));
 float dry=(1.-smoothstep(350.,525.,world.x))*(1.-smoothstep(257.,370.,world.z));
 ice*=1.-dry;
 slate=mix(slate,slate*vec3(.71,.947,.954),.64);
 slate=mix(slate,mix(vec3(.382,.169,.055),vec3(.80,.547,.266),chip.r*.72+split*.28),dry);
 float cap=smoothstep(.23,.61,axis.y+.46*(chip.g-.48));
 vec3 lichen=mix(vec3(.252,.299,.161),vec3(.81,.855,.94),ice);
 float humidity=smoothstep(.26,.71,chip.g*.7+grain.b*.3);
 slate=mix(slate,slate*vec3(.68,.91,.83),humidity*(1.-ice));
 lichen=mix(lichen,vec3(.057,.197,.128),humidity*.78*(1.-ice));
 ALBEDO=mix(slate*(.84+.16*seam),lichen,cap*(.5+.5*ice)*(1.-dry))*(.65+.36*grain.g+.3*split);
 NORMAL=normalize(NORMAL+.38*(grain-.5));
 ROUGHNESS=.92;
}
