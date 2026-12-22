shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://game/themes/waterscape.gdshaderinc"
uniform sampler2D ground_types : filter_linear_mipmap,repeat_disable;
uniform sampler2D details : filter_linear_mipmap,repeat_enable;
uniform sampler2D roads : filter_linear_mipmap,repeat_disable;
uniform sampler2D districts : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 world;
varying float incline;
void vertex(){world=VERTEX;incline=1.-abs(NORMAL.y);}
void fragment(){
 vec2 p=world.xz;
 vec3 ink=texture(details,p*.008).rgb;
 vec3 broad=texture(details,p*.032+ink.rg*.083).rgb;
 vec3 tip=texture(details,p*.24).rgb;
 vec2 field_uv=UV+vec2(.0017,.0028)*(broad.rg-.5);
 vec3 zone=texture(districts,field_uv).rgb;
 vec3 types=texture(ground_types,UV).rgb;
 float h=world.y;
 float wash=dot(vec3(ink.r,broad.g,tip.b),vec3(.44,.43,.13));
 float az=smoothstep(2.6,9.8,h+2.6*(wash-.5)+incline*3.);
 float stroke=sin(p.x*1.8+.53*p.y+13.*broad.g+h*3.1);
 vec3 land=mix(vec3(.837,.692,.426),vec3(.539,.627,.34),smoothstep(.25,.77,wash));
 land=mix(land,vec3(.71,.55,.286),.37*types.r);
 vec3 hills=mix(vec3(.505,.588,.361),vec3(.176,.426,.458),az);
 hills*=.95+.082*stroke+.21*(tip.g-.5);
 land=mix(land,hills,max(.26*types.g,smoothstep(1.9,6.5,h+incline*5.+(wash-.5)*1.6)));
 land=mix(land,vec3(.285,.423,.282)+.33*wash,.65*types.b);
 float cold=smoothstep(.7,.83,UV.x)*(1.-smoothstep(.1,.22,UV.y));
 land=mix(land,vec3(.84,.857,.786),cold*.82);
 float field=zone.g*6.07143;
 vec3 crop=mix(vec3(.909,.681,.249),vec3(.491,.569,.262),smoothstep(1.7,4.,field));
 crop*=.65+.48*zone.b+.14*tip.r;
 land=mix(land,crop,smoothstep(.22,.8,field));
 float crop_lines=sin(p.x*5.+p.y*.83+3.*broad.g);
 land*=1.-smoothstep(.38,1.05,field)*(.052+.065*crop_lines);
 land=mix(land,vec3(.53,.41,.215),smoothstep(.13,.52,field)*(1.-smoothstep(.53,.92,field))*.65);
 float edge=texture(roads,UV+(tip.rb-.5)*vec2(.00011,.0002)).r;
 float lane=smoothstep(.19,.65,edge);
 land=mix(land,vec3(.497,.31,.164),smoothstep(.045,.29,edge)*.51);
 land=mix(land,vec3(.971,.80,.53)*(.89+.16*broad.b),lane);
 land=mix(land,vec3(.837,.683,.437),1.-smoothstep(.03,.46,h+.21*(tip.r-.5)));
 float coast=1.-smoothstep(.16,1.17,h+.31*(broad.g-.5));
 land=mix(land,vec3(.81,.666,.435),.46*coast*(1.-lane));
 ALBEDO=land*(.88+.23*tip.g+.12*(broad.b-.5))*(1.-.17*zone.r);
 ALBEDO=wash_water(ALBEDO,UV,p,tip.g,lane,false);
 float fringe=1.-smoothstep(.18,.85,texture(ground_types,UV).a);
 ALBEDO=mix(ALBEDO,vec3(.61,.68,.72)*dot(ALBEDO,vec3(.28,.59,.13)),fringe*.81);
}
