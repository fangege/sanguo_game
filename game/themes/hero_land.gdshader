shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D paths : filter_linear_mipmap,repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap,repeat_enable;
varying vec3 terrain;
void vertex(){terrain=VERTEX;}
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
 grass*=mix(vec3(.41,.68,.93),vec3(.93,1.12,.94),smoothstep(.22,.78,cloud.g*.6+mid.b*.4));
 vec3 ochre=swatch(twist*.113,vec2(.5,0.));
 vec3 dust=swatch(flow*.194,vec2(.5,0.));
 vec3 soil=mix(ochre,dust,.28)*vec3(.81,.88,1.04);
 float route=texture(paths,UV+(mid.rb-.5)*vec2(.00053,.00097)).r;
 float shore=1.-smoothstep(.06,.64,terrain.y);
 float blend=max(route,shore)+(speck-.5)*.42+(mid.g-.5)*.35-(meadow.g-.46)*.62;
 float trail=smoothstep(.28,.56,blend);
 float edge=smoothstep(.07,.32,blend)*(1.-smoothstep(.39,.73,blend));
 vec3 land=mix(grass,soil*(.79+.25*route),trail)*(1.-.24*edge);
 float cliff=smoothstep(3.4,7.7,terrain.y+(mid.r-.5)*2.);
 vec3 rock=swatch(vec2(flow.x+.28*flow.y,flow.y-terrain.y*.73)*.107,vec2(0.,.5));
 ALBEDO=mix(land,rock*(.83+.31*cloud.g),cliff*(1.-.79*trail));
 float bank=1.-smoothstep(.03,.61,terrain.y);
 ALBEDO=mix(ALBEDO,soil*vec3(.47,.59,.63)+vec3(.026,.05,.049),bank*.83);
 ALBEDO*=.94+.14*mid.r;
 NORMAL=normalize(NORMAL+vec3(mid.r-.5,speck-.5,mid.b-.5)*(.11+cliff*.36));
 ROUGHNESS=.94;
}
