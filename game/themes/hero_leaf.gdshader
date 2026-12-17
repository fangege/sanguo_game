shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sprays : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 tint : source_color;
varying float shade;
varying float crown;
varying float grove;
varying float frost;
void vertex(){
 vec2 center=MODEL_MATRIX[3].xz;
 frost=smoothstep(1000.,1140.,center.x)*(1.-smoothstep(74.,166.,center.y));
 float phase=dot(center,vec2(.79,.41));
 VERTEX.x+=sin(TIME*1.42+phase)*(.012+.031*(1.-UV.y))*(VERTEX.y+.65);
 crown=smoothstep(-.23,.56,VERTEX.y);
 grove=.5+.28*sin(center.x*.17+center.y*.21)+.22*cos(phase*7.3);
 shade=COLOR.r*(.75+.36*crown);
}
void fragment(){
 vec4 frond=texture(sprays,UV);
 if(frond.a<.39){discard;}
 vec3 pine=vec3(.49,.94,1.23);
 vec3 oak=vec3(.91,.92,.89);
 vec3 leaf=frond.rgb*mix(pine,oak,step(.5,UV.x))*mix(vec3(.96),tint.rgb,.38);
 vec3 autumn=mix(vec3(.69,.90,1.02),vec3(1.24,1.02,.69),grove);
 leaf*=mix(vec3(.67,.81,.92),autumn,crown*.65+.35);
 ALBEDO=leaf*shade+vec3(.064,.048,.008)*crown*crown*grove;
 ALBEDO=mix(ALBEDO,vec3(.65,.79,.87),frost*smoothstep(.47,.96,crown+frond.g*.31)*.88);
 EMISSION=leaf*(.024+.044*crown);
 ROUGHNESS=.93;
}
