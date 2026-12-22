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
 world=VERTEX;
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
 float west=(1.-smoothstep(402.,575.,q.x))*(1.-smoothstep(199.,330.,q.y));
 float steppe=(1.-smoothstep(70.,170.,q.y))*smoothstep(320.,565.,q.x);
 float frost=smoothstep(991.,1159.,q.x)*(1.-smoothstep(80.,160.,q.y));
 float humid=smoothstep(300.,532.,q.y);
 float h=world.y;
 float slope=1.-abs(axis.y);
 float fleck=.7*fine.r+.3*brush.b;
 float moisture=smoothstep(.22,.74,.57*patchwork.r+.29*brush.r+.14*fleck);
 vec3 ground=mix(vec3(.538,.527,.196),vec3(.157,.321,.104),moisture);
 ground=mix(ground,vec3(.39,.397,.121),steppe*.66);
 ground=mix(ground,ground*vec3(.56,1.05,.93),humid);
 float ripple=sin(q.x*.54+q.y*1.6+patchwork.g*13.+brush.r);
 ground=mix(ground,mix(vec3(.52,.365,.171),vec3(.74,.52,.222),patchwork.b+.11*ripple),west);
 float high=smoothstep(3.,9.,h+2.*(brush.r-.5));
 ground=mix(ground,ground*vec3(.48,.72,.69),high*(1.-west));
 ground*=.73+.25*brush.g+.28*fine.g;
 // The crop map follows the warped UVs, keeping the plots on the soil even at the riverbanks.
 float crop=zone.g*6.07143;
 vec3 grain=mix(vec3(.68,.425,.078),vec3(.29,.384,.044),smoothstep(1.,2.,crop));
 grain=mix(grain,vec3(.108,.29,.066),smoothstep(2.,3.,crop));
 grain=mix(grain,vec3(.527,.566,.117),smoothstep(3.,4.,crop));
 grain=mix(grain,vec3(.119,.355,.195),smoothstep(4.,5.,crop));
 float berm=1.-smoothstep(.19,.62,crop);
 vec3 tilled=mix(grain*(.58+.75*zone.b+.26*fine.b),vec3(.396,.286,.123),berm);
 ground=mix(ground,tilled,smoothstep(.16,.85,crop+.06*zone.b));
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
 ground=mix(ground,cliff,max(ridge,summit*.79));
 float snow=max(frost*.91,smoothstep(13.,18.,h+2.7*patchwork.b)*(1.-west));
 ground=mix(ground,mix(vec3(.44,.55,.633),vec3(.89,.914,.92),brush.r),snow*(1.-.66*ridge));
 float r=texture(roads,UV+(fine.rb-.5)*vec2(.00039,.00072)).r;
 r=shore_paths(r,UV);
 float lane=smoothstep(.45,.82,r+.22*(fleck-.5));
 float rut=1.-smoothstep(.02,.115,abs(r-.85));
 vec3 dust=mix(vec3(.427,.254,.101),vec3(.784,.575,.306),brush.g*.5+fine.g*.5);
 ground=mix(ground,dust*(1.-.22*rut),lane);
 ground*=1.-.18*smoothstep(.04,.27,r)*(1.-lane);
 float beach=1.-smoothstep(.05,.58,h+.23*(fleck-.5));
 ground=mix(ground,vec3(.637,.503,.302)*(.75+.4*fine.b)*(.64+.36*smoothstep(.0,.23,h)),beach);
 ALBEDO=ground*(1.-.82*zone.r);
 vec3 gt=texture(ground_types,UV+(brush.rg-.5)*.0013).rgb;
 float hill=smoothstep(.2,.7,gt.r);
 float mountain=smoothstep(.2,.7,gt.g);
 float marsh=smoothstep(.3,.72,gt.b);
 float puddle=marsh*smoothstep(.46,.72,brush.g*.8+brush.r*.2);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.84,.90,.78),hill*.46);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.89,.87,.83)+vec3(.10,.10,.09),mountain*.42);
 ALBEDO=mix(ALBEDO,mix(vec3(.19,.245,.135),vec3(.095,.23,.22),puddle),marsh*.8);
 NORMAL=normalize(NORMAL+vec3(fine.x-.5,brush.g-.5,fine.z-.5)*(.087+.39*ridge));
 ROUGHNESS=.89-.26*beach;
 ROUGHNESS=mix(ROUGHNESS,.29,puddle);
 ALBEDO=seat_paths(ALBEDO,UV,fine.r);
 ALBEDO=wash_water(ALBEDO,UV,p,fine.r,lane,true);
 float fringe=1.-smoothstep(.18,.85,texture(ground_types,UV).a);
 ALBEDO=mix(ALBEDO,vec3(.61,.68,.72)*dot(ALBEDO,vec3(.28,.59,.13)),fringe*.81);
}
