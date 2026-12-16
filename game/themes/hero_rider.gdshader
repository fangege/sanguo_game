shader_type spatial;
render_mode cull_disabled;
uniform float metal=0.;
uniform float fur=0.;
varying vec3 rig_pos;
void vertex(){rig_pos=VERTEX;}
void fragment(){
 vec2 uv=vec2(rig_pos.x+.76*rig_pos.z,rig_pos.y+.17*rig_pos.z);
 float view_fade=1.-smoothstep(.007,.048,length(fwidth(uv)));
 float grain=sin(uv.x*487.+9.*sin(uv.y*13.))*sin(uv.y*301.+uv.x*8.);
 float brushed=sin(uv.y*430.+sin(uv.x*35.));
 float fleck=.5+.5*cos(uv.x*63.+sin(uv.y*21.));
 float stripe=sin(uv.x*210.+6.*sin(uv.y*7.+rig_pos.x*3.));
 float finish=mix(grain*.086,stripe*.076+fleck*.064,fur);
 finish=mix(finish,brushed*.065+grain*.035,metal)*view_fade;
 float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
 vec3 dye=pow(max(COLOR.rgb,vec3(0.)),vec3(1.65));
 ALBEDO=dye*(1.+finish)+vec3(.09,.084,.073)*rim*(.5+metal);
 METALLIC=.64*metal;
 ROUGHNESS=clamp(.77-.46*metal-.21*fur+finish,.22,.93);
 SPECULAR=.31+metal*.28;
 EMISSION=dye*rim*(.13+.2*metal);
}
