shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sprays : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 tint : source_color;
varying float shade;
void vertex(){
 vec2 center=MODEL_MATRIX[3].xz;
 float phase=dot(center,vec2(.79,.41));
 VERTEX.x+=sin(TIME*1.42+phase)*(.012+.031*(1.-UV.y))*(VERTEX.y+.65);
 shade=COLOR.r*(.94+.08*cos(phase));
}
void fragment(){
 vec4 frond=texture(sprays,UV);
 if(frond.a<.39){discard;}
 vec3 pine=vec3(.49,.94,1.23);
 vec3 oak=vec3(.91,.92,.89);
 vec3 leaf=frond.rgb*mix(pine,oak,step(.5,UV.x))*mix(vec3(.96),tint.rgb,.38);
 ALBEDO=leaf*shade;
 EMISSION=leaf*.11;
 ROUGHNESS=.93;
}
