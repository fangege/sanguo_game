// Lake and stream ink follows the same triangles as fields and roads.
uniform sampler2D decor_water : filter_linear_mipmap,repeat_disable;
uniform vec4 decor_bounds;
vec2 decor_uv(vec2 q){
 return (q-decor_bounds.xy)/decor_bounds.zw;
}
float shore_paths(float baked,vec2 uv){
 vec2 q=uv*vec2(1458.,792.)-vec2(13.5);
 float lane=texture(decor_water,decor_uv(q)).g;
 return mix(lane,max(baked,lane),smoothstep(33.,43.,distance(q,vec2(931.14,439.40))));
}
vec3 wash_water(vec3 base,vec2 uv,vec2 p,float noise,float road,bool lit){
 vec2 map=decor_uv(uv*vec2(1458.,792.)-vec2(13.5));
 float d=texture(decor_water,map).r;
 float fade=smoothstep(.02,.33,d);
 d+=.11*(noise-.5)+.024*sin(p.x*2.4+p.y*3.);
 vec3 jade=mix(vec3(.45,.76,.60),vec3(.10,.45,.47),smoothstep(.28,1.,d));
 float wave=sin(p.y*7.5+.75*sin(p.x*1.4)+noise*3.);
 float spark=smoothstep(.95,.999,wave)*smoothstep(.46,.72,noise);
 jade+=.095*(noise-.5)+spark*vec3(.34,.31,.23);
 vec3 shore=mix(vec3(.60,.63,.33),vec3(.93,.82,.55),smoothstep(.12,.25,d));
 vec3 pigment=mix(shore,jade,smoothstep(.25,.4,d));
 if(lit)pigment*=mix(vec3(1.),pigment,.76);
 return mix(base,pigment,fade*(1.-smoothstep(.01,.66,road)));
}
// Existing jade and hero road atlases predate the two city approaches.
vec3 seat_paths(vec3 base,vec2 uv,float grain){
 vec2 q=uv*vec2(1458.,792.)-vec2(13.5);
 vec2 side=abs(q-vec2(459.,405.29988));
 vec2 east=abs(q-vec2(1026.,389.71142));
 float gap=min(length(vec2(max(0.,side.x-9.),side.y)),length(vec2(max(0.,east.x-9.),east.y)));
 return mix(base,vec3(.52,.33,.14)*(.88+.21*grain),1.-smoothstep(.7,1.17,gap+.22*(grain-.5)));
}

// Inland floodplains keep their banks and roads at any elevation.
vec3 highland(vec3 base, vec2 relief){
 float plateau=smoothstep(6.,22.,relief.x);
 float frost=smoothstep(26.,38.,relief.x+relief.y*.62);
 vec3 stone=base*vec3(.86,.95,1.08)+vec3(.013,.012,.02);
 vec3 snow=vec3(.56,.68,.74)+.33*base;
 return mix(mix(base,stone,.68*plateau),snow,frost*.74*smoothstep(.35,2.6,relief.y));
}
