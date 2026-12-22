shader_type spatial;
render_mode cull_disabled;
#include "res://game/themes/waterscape.gdshaderinc"
uniform sampler2D ground_types : filter_linear_mipmap,repeat_disable;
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
 // World coordinates follow the 18 x 15.588 campaign spacing. Scatter
 // the boundaries on two scales so no grid edges show through the ground.
 vec2 zone=UV*vec2(1458.,792.)-13.5+(cloud.rg-.5)*57.+(mid.bg-.5)*12.;
 float snow=smoothstep(1000.,1140.,zone.x)*(1.-smoothstep(74.,166.,zone.y));
 float west=(1.-smoothstep(388.,617.,zone.x))*(1.-smoothstep(208.,342.,zone.y));
 float steppe=(1.-smoothstep(72.,175.,zone.y))*smoothstep(288.,540.,zone.x)*(1.-smoothstep(878.,1020.,zone.x));
 float plains=smoothstep(636.,802.,zone.x)*(1.-smoothstep(274.,365.,zone.y))*smoothstep(104.,181.,zone.y)*(1.-snow);
 float south=smoothstep(488.,586.,zone.y)*smoothstep(485.,651.,zone.x);
 float humid=smoothstep(215.,431.,zone.y)*(1.-west);
 float cliff=smoothstep(.11,.42,slope+(mid.r-.5)*.12);
 float summit=smoothstep(8.5,14.5,terrain.y+cloud.r*2.);
 cliff=max(cliff,summit*mix(.8,.22,humid));
 float dry_ground=west*smoothstep(.1,.9,1.-steppe);
 vec3 rock=swatch(vec2(flow.x+.28*flow.y,flow.y-terrain.y*.73)*.107,vec2(0.,.5));
 float gravel=smoothstep(.35,.67,mid.r*.52+speck*.48)*smoothstep(.018,.13,slope);
 float ridge=smoothstep(2.4,7.,terrain.y);
 float crop=smoothstep(.46,.55,cloud.g*.65+mid.b*.35);
 vec3 lowland=mix(grass*vec3(1.16,1.11,.83),soil*vec3(1.02,1.15,.75),.18+.32*crop);
 vec3 turf=mix(grass,lowland,plains*(1.-ridge));
 turf=mix(turf,grass*vec3(1.26,1.22,.78)+vec3(.048,.056,.017),steppe);
 turf*=mix(vec3(1.),vec3(.68,1.12,.85),south);
 vec3 canopy=mix(vec3(.043,.121,.068),vec3(.212,.365,.102),cover);
 turf=mix(turf,canopy*(.74+.5*mid.r),ridge*(.47+.41*humid)*(1.-west));
 float sandsea=(1.-smoothstep(210.,414.,zone.x))*(1.-smoothstep(.03,.19,slope));
 float dune=.5+.5*sin(p.x*1.27+p.y*.57+cloud.r*12.+mid.r);
 vec3 desert=mix(soil,vec3(.77,.53,.26),.53)*(.84+.14*dune+.14*mid.b);
 vec3 gobi=mix(soil*vec3(.96,.83,.79),rock*vec3(.9,.76,.62),.24+.46*speck);
 turf=mix(turf,mix(gobi,desert,sandsea),dry_ground);
 land=mix(turf,land,trail);
 land=mix(land,rock*vec3(.77,.8,.75),gravel*(1.-trail)*(.42-.3*humid));
 vec3 stone=mix(rock*vec3(.84,.89,.93),rock*vec3(1.13,.84,.63),west);
 ALBEDO=mix(land,stone*(.72+.31*cloud.g),cliff*(1.-.79*trail));
 float bank=1.-smoothstep(.03,.61,terrain.y);
 float wet=1.-smoothstep(.02,.29,terrain.y+(speck-.5)*.16);
 vec3 sand=mix(soil*vec3(1.08,1.04,.94),rock*.72,smoothstep(.54,.69,mid.r));
 ALBEDO=mix(ALBEDO,sand*mix(vec3(1.),vec3(.48,.60,.67),wet),bank*.9);
 ALBEDO*=1.-.14*smoothstep(.16,.55,abs(cover-.5))*(1.-trail);
 float drift=smoothstep(.18,.66,.44*cloud.b+.46*mid.g+.20*speck+.18*ridge);
 vec3 ice=mix(vec3(.47,.63,.77),vec3(.91,.95,.99),drift);
 ALBEDO=mix(ALBEDO,ice,snow*(.56+.41*drift)*(1.-.77*trail)*(1.-.54*cliff));
 ALBEDO*=.94+.14*mid.r;
 vec3 gt=texture(ground_types,UV+(mid.rg-.5)*.0013).rgb;
 float hill=smoothstep(.2,.7,gt.r);
 float mountain=smoothstep(.2,.7,gt.g);
 float marsh=smoothstep(.3,.72,gt.b);
 float puddle=marsh*smoothstep(.46,.72,mid.g*.8+mid.r*.2);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.84,.90,.78),hill*.46);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.89,.87,.83)+vec3(.10,.10,.09),mountain*.42);
 ALBEDO=mix(ALBEDO,mix(vec3(.19,.245,.135),vec3(.095,.23,.22),puddle),marsh*.8);
 NORMAL=normalize(NORMAL+vec3(mid.r-.5,speck-.5,mid.b-.5)*(.11+cliff*.36));
 ROUGHNESS=mix(.95,.46,wet);
 ROUGHNESS=mix(ROUGHNESS,.29,puddle);
 ALBEDO=seat_paths(ALBEDO,UV,mid.g);
 ALBEDO=wash_water(ALBEDO,UV,p,mid.g,trail,true);
 float fringe=1.-smoothstep(.18,.85,texture(ground_types,UV).a);
 ALBEDO=mix(ALBEDO,vec3(.61,.68,.72)*dot(ALBEDO,vec3(.28,.59,.13)),fringe*.81);
}
