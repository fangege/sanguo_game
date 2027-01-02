shader_type spatial;
render_mode cull_disabled;
#include "res://game/themes/waterscape.gdshaderinc"
uniform sampler2D ground_types : filter_linear_mipmap,repeat_disable;
uniform sampler2D details : filter_linear_mipmap,repeat_enable;
uniform sampler2D roads : filter_linear_mipmap,repeat_disable;
uniform sampler2D districts : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tiles : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 world;
varying vec3 axis;
void vertex(){
 world=VERTEX;world.y=UV2.y;
 axis=NORMAL;
}
vec3 stone(vec2 q){
 vec2 uv=vec2(.01,.51)+.48*(1.-abs(fract(q*.5)*2.-1.));
 return textureGrad(tiles,uv,.48*dFdx(q),.48*dFdy(q)).rgb;
}
void fragment(){
 vec2 p=world.xz;
 vec3 patchwork=texture(details,p*.008).rgb;
 vec3 brush=texture(details,p*.052).rgb;
 vec3 fine=texture(details,p*.255).rgb;
 vec3 zone=texture(districts,UV).rgb;
 vec2 q=UV*vec2(1458.,792.)-13.5+48.*(patchwork.rb-.5)+9.*(brush.bg-.5);
 // Use logical latitude, before the campaign map's north/south stretch.
 float latitude=UV.y*792.-13.5;
 float south=smoothstep(360.,405.,latitude+min(0.,(patchwork.g-.5)*26.));
 float west=(1.-smoothstep(402.,575.,q.x))*(1.-smoothstep(199.,330.,q.y));
 float steppe=(1.-smoothstep(70.,170.,q.y))*smoothstep(320.,565.,q.x);
 float frost=smoothstep(991.,1159.,q.x)*(1.-smoothstep(80.,160.,q.y));
 float humid=smoothstep(300.,532.,q.y);
 float h=world.y;
 float distant=smoothstep(90.,250.,length(VERTEX));
 float slope=1.-abs(axis.y);
 float fleck=.7*fine.r+.3*brush.b;
 float moisture=smoothstep(.22,.74,.57*patchwork.r+.29*brush.r+.14*fleck);
 float cover=smoothstep(.45,.71,patchwork.r*.60+brush.g*.32+fine.r*.08);
 float loess=1.-smoothstep(240.,375.,q.y);
 vec3 grass=mix(vec3(.386,.482,.144),vec3(.119,.305,.108),moisture);
 vec3 ground=mix(grass,vec3(.55,.459,.172),loess*.26*(1.-cover));
 ground=mix(ground,vec3(.39,.397,.121),steppe*.66);
 ground=mix(ground,ground*vec3(.56,1.05,.93),humid);
 float ripple=sin(q.x*.54+q.y*1.6+patchwork.g*13.+brush.r);
 ground=mix(ground,mix(vec3(.52,.365,.171),vec3(.74,.52,.222),patchwork.b+.11*ripple),west);
 float high=smoothstep(3.,9.,h+2.*(brush.r-.5));
 ground=mix(ground,ground*vec3(.48,.72,.69),high*(1.-west));
 ground*=.78+.24*brush.g+.18*fine.g;
 // Qingxi meadow under the crop, village, shore and road layers.
 float sun=smoothstep(.22,.77,.45*patchwork.b+.33*brush.g+.22*fine.g);
 vec3 meadow=mix(vec3(.058,.205,.088),vec3(.296,.463,.105),sun);
 meadow*=.79+.18*brush.g+.18*fine.r+.17*(patchwork.b-.38);
 meadow=mix(meadow,vec3(.036,.257,.117),.72*smoothstep(3.,11.,h));
 float basin=(1.-smoothstep(510.,680.,q.x))*smoothstep(290.,380.,q.y);
 meadow=mix(meadow,vec3(.051,.237,.156),basin*.32+cover*.12);
 ground=mix(ground,meadow,max(south*.91,humid*.67));
 ground=mix(ground,vec3(.29,.412,.132),.17*steppe);
 ground=mix(ground,vec3(.094,.237,.148),high*.55*(1.-west));
 // Sloping meadow patches, used below the existing crop and road masks.
 float contour=sin(h*2.78+p.y*.091+2.7*brush.b+.44*patchwork.r);
 ground*=.94+.09*fine.b+.06*contour*moisture;
 // The crop map follows the warped UVs, keeping the plots on the soil even at the riverbanks.
 float crop=zone.g*6.07143;
 vec3 grain=mix(vec3(.68,.425,.078),vec3(.29,.384,.044),smoothstep(1.,2.,crop));
 grain=mix(grain,vec3(.108,.29,.066),smoothstep(2.,3.,crop));
 grain=mix(grain,vec3(.527,.566,.117),smoothstep(3.,4.,crop));
 grain=mix(grain,vec3(.119,.355,.195),smoothstep(4.,5.,crop));
 float berm=1.-smoothstep(.19,.62,crop);
 vec3 tilled=mix(grain*(.58+.75*zone.b+.26*fine.b),vec3(.396,.286,.123),berm);
 float plots=smoothstep(.16,.85,crop+.06*zone.b);
 vec3 rice=mix(vec3(.149,.311,.064),vec3(.70,.592,.211),smoothstep(.15,.91,grain.r+patchwork.r*.25));
 tilled=mix(tilled,rice*(.58+.65*zone.b+.23*brush.g),.35);
 ground=mix(ground,tilled,plots);
 // Directional rock facets, narrow snow ledges and moss-filled gullies.
 vec2 flow=p*.078+.043*(brush.gr-.5);
 vec3 weights=pow(abs(axis),vec3(4.));
 weights/=max(dot(weights,vec3(1.)),.001);
 vec3 mineral=stone(vec2(flow.y,h*.113))*weights.x+stone(flow)*weights.y+stone(vec2(flow.x,h*.113))*weights.z;
 float ridge=smoothstep(.105,.395,slope+.18*(fleck-.5));
 float summit=smoothstep(8.,14.,h+brush.b*2.);
 vec3 cliff=mix(vec3(.112,.119,.149),vec3(.49,.433,.36),clamp(mineral.r*1.9+brush.r*.28,0.,1.));
 cliff*=mix(vec3(.91,.99,1.06),vec3(1.31,.91,.69),west);
 float vein=abs(fract(h*.51+.28*brush.g+.06*p.y)-.5);
 cliff*=.82+.17*smoothstep(.01,.21,vein)+.16*fine.g;
 vec3 karst=mix(vec3(.091,.128,.145),vec3(.389,.421,.423),.59*mineral.g+.41*brush.b);
 karst*=.81+.16*smoothstep(.01,.21,vein)+.22*fine.g;
 float moss=smoothstep(.43,.75,patchwork.r*.54+brush.b*.36+fine.r*.10);
 karst=mix(karst,vec3(.061,.244,.092)*(.65+.58*brush.g),moss*.71);
 cliff=mix(cliff,karst,mix(.52,.91,south)*(1.-west));
 cliff=mix(cliff,vec3(.13,.237,.16),moss*.27*(1.-west));
 ground=mix(ground,cliff,max(ridge,summit*mix(.79,.22,south)));
 float snow=max(frost*.91,smoothstep(13.,18.,h+2.7*patchwork.b)*(1.-west));
 ground=mix(ground,mix(vec3(.44,.55,.633),vec3(.89,.914,.92),brush.r),snow*(1.-.66*ridge)*(1.-south));
 float r=texture(roads,UV+(fine.rb-.5)*vec2(.00039,.00072)).r;
 r=shore_paths(r,UV);
 // Keep the wheel tracks legible up close and reduce ochre at map scale.
 float lane=smoothstep(.46,.84,r+.16*(fleck-.5)+.09*(brush.g-.5));
 float rut=1.-smoothstep(.02,.115,abs(r-.85));
 vec3 dust=mix(vec3(.349,.224,.119),vec3(.661,.501,.272),brush.g*.5+fine.g*.5);
 dust=mix(dust,vec3(.51,.341,.17)*(.78+.36*brush.g+.21*fine.b),south*.71);
 vec3 verge=mix(ground,dust,.26+.18*brush.r);
 ground=mix(ground,verge,smoothstep(.24,.69,r)*(1.-lane));
 ground=mix(ground,dust*(1.-.14*rut),lane*(.94-.38*distant));
 ground*=1.-.18*smoothstep(.04,.27,r)*(1.-lane);
 float beach=1.-smoothstep(.04,.68,h+.29*(fleck-.5));
 float bank=1.-smoothstep(.35,1.48,h+.53*(brush.g-.5));
 ground=mix(ground,ground*vec3(.61,.82,.79),bank*(1.-lane));
 ground=mix(ground,vec3(.441,.391,.248)*(.74+.24*brush.g+.14*fine.b)*(.64+.36*smoothstep(.0,.23,h)),beach);
 ALBEDO=ground*(1.-.82*zone.r);
 vec3 gt=texture(ground_types,UV+(brush.rg-.5)*.0013).rgb;
 float hill=smoothstep(.2,.7,gt.r);
 float mountain=smoothstep(.2,.7,gt.g);
 float marsh=smoothstep(.3,.72,gt.b);
 float puddle=marsh*smoothstep(.46,.72,brush.g*.8+brush.r*.2);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.84,.90,.78),hill*.46);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.89,.87,.83)+vec3(.10,.10,.09),mountain*.42);
 ALBEDO=mix(ALBEDO,mix(vec3(.244,.317,.111),vec3(.057,.208,.188),puddle),marsh*.66);
 NORMAL=normalize(NORMAL+vec3(fine.x-.5,brush.g-.5,fine.z-.5)*(.087+.39*ridge));
 ROUGHNESS=.89-.26*beach;
 ROUGHNESS=mix(ROUGHNESS,.29,puddle);
 ALBEDO*=1.-.12*zone.r;
 ALBEDO=seat_paths(ALBEDO,UV,fine.r);
 ALBEDO=highland(ALBEDO,UV2);
 ALBEDO=wash_water(ALBEDO,UV,p,fine.r,lane,true);
 // Recolour decorative tributaries only inside their mapped footprint.
 float stream=texture(decor_water,decor_uv(UV*vec2(1458.,792.)-13.5)).r;
 float depth=smoothstep(.22,.89,stream+.11*(fine.r-.5));
 vec3 brook=mix(vec3(.247,.324,.178),vec3(.058,.286,.254),smoothstep(.19,.42,stream));
 brook=mix(brook,vec3(.028,.23,.323),depth);
 float wet=smoothstep(.004,.14,stream)*(1.-smoothstep(.02,.60,lane));
 ALBEDO=mix(ALBEDO,brook*(.84+.31*fine.g),wet*(.92+.06*south));
 ALBEDO=mix(ALBEDO,mix(ALBEDO,vec3(.24,.35,.29),.19),distant);
 float fringe=1.-smoothstep(.18,.85,texture(ground_types,UV).a);
 ALBEDO=mix(ALBEDO,vec3(.61,.68,.72)*dot(ALBEDO,vec3(.28,.59,.13)),fringe*.81);
}
