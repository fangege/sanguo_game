shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D paths : filter_linear_mipmap,repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec3 terrain;
varying float steepness;
void vertex(){terrain=VERTEX;steepness=1.-abs(NORMAL.y);}
vec3 swatch(vec2 q,vec2 page){
 vec2 fold=1.-abs(fract(q*.5)*2.-1.);
 return textureGrad(atlas,page+.009+fold*.482,dFdx(q)*.482,dFdy(q)*.482).rgb;
}
void fragment(){
 vec2 p=terrain.xz;
 vec3 cloud=texture(detail_map,p*.033).rgb;
 vec3 mid=texture(detail_map,p*.094).rgb;
 float speck=texture(detail_map,p*.372).g;
 vec2 flow=p+(mid.rg-.5)*.12+(cloud.gb-.5)*.8;
 vec2 twist=mat2(vec2(.8,.6),vec2(-.6,.8))*flow;
 vec3 meadow=swatch(flow*.124,vec2(0.));
 vec3 fine=swatch(twist*.184,vec2(0.));
 vec3 grass=mix(meadow,fine,.25+.4*smoothstep(.4,.68,cloud.r));
 // Broad dry meadows, sheltered hollows, then fine straw at grazing angles.
 float dry=smoothstep(.41,.73,.48*cloud.g+.32*mid.b+.20*speck);
 float cover=smoothstep(.27,.69,cloud.b*.67+mid.r*.33);
 grass*=mix(vec3(.54,.69,.76),vec3(1.04,.98,.72),dry);
 grass=mix(grass,vec3(.32,.255,.099),dry*dry*.34);
 grass*=mix(vec3(.76,.84,.95),vec3(1.07,1.04,.98),cover);
 float straw=texture(detail_map,twist*vec2(.68,1.42)).b;
 grass+=vec3(.085,.066,.021)*smoothstep(.58,.78,straw)*dry;
 vec3 ochre=swatch(twist*.113,vec2(.5,0.));
 vec3 dust=swatch(flow*.194,vec2(.5,0.));
 vec3 soil=mix(ochre,dust,.28)*vec3(.81,.88,1.04);
 float route=texture(paths,UV+(mid.rb-.5)*vec2(.00053,.00097)).r;
 float shore=1.-smoothstep(.06,.64,terrain.y);
 float blend=max(route,shore)+(speck-.5)*.42+(mid.g-.5)*.35-(meadow.g-.46)*.62;
 float trail=smoothstep(.28,.56,blend);
 float edge=smoothstep(.07,.32,blend)*(1.-smoothstep(.39,.73,blend));
 vec3 land=mix(grass,soil*(.79+.25*route),trail)*(1.-.24*edge);
 float slope=steepness;
 float cliff=max(smoothstep(3.5,7.8,terrain.y+(mid.r-.5)*2.),smoothstep(.07,.39,slope));
 vec3 rock=swatch(vec2(flow.x+.28*flow.y,flow.y-terrain.y*.73)*.107,vec2(0.,.5));
 float gravel=smoothstep(.35,.67,mid.r*.52+speck*.48)*smoothstep(.018,.13,slope);
 land=mix(land,rock*vec3(.77,.8,.75),gravel*(1.-trail)*.66);
 ALBEDO=mix(land,rock*vec3(.84,.89,.93)*(.72+.38*cloud.g),cliff*(1.-.79*trail));
 float bank=1.-smoothstep(.03,.61,terrain.y);
 float wet=1.-smoothstep(.02,.29,terrain.y+(speck-.5)*.16);
 vec3 sand=mix(soil*vec3(1.08,1.04,.94),rock*.72,smoothstep(.54,.69,mid.r));
 ALBEDO=mix(ALBEDO,sand*mix(vec3(1.),vec3(.48,.60,.67),wet),bank*.9);
 ALBEDO*=1.-.14*smoothstep(.16,.55,abs(cover-.5))*(1.-trail);
 ALBEDO*=.94+.14*mid.r;
 NORMAL=normalize(NORMAL+vec3(mid.r-.5,speck-.5,mid.b-.5)*(.11+cliff*.36));
 ROUGHNESS=mix(.95,.46,wet);
}
