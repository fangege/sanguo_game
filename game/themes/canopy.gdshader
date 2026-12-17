shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_map : filter_linear_mipmap,repeat_enable;
uniform sampler2D sprays : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 forest;
void vertex(){
 forest=VERTEX;
 VERTEX.x+=COLOR.r*.074*sin(TIME*1.26+forest.z*.65+forest.x*.22);
}
void fragment(){
 vec2 p=forest.xz;
 vec3 patchwork=texture(noise_map,p*.037).rgb;
 vec3 bough=texture(noise_map,p*.183).rgb;
 vec3 leaf=texture(noise_map,p*.79).rgb;
 float mass=COLOR.r;
 float crest=COLOR.g;
 float cold=COLOR.b;
 float fleck=.55*leaf.r+.45*bough.g;
 float shade=smoothstep(.02,.78,mass)*(.58+.56*crest);
 vec3 low=mix(vec3(.022,.073,.027),vec3(.016,.058,.052),cold);
 vec3 high=mix(vec3(.225,.345,.05),vec3(.049,.19,.133),cold);
 vec3 tone=mix(low,high,smoothstep(.24,.81,patchwork.g*.38+crest*.31+fleck*.31));
 vec3 sun=mix(vec3(.32,.35,.068),vec3(.12,.23,.17),cold);
 tone=mix(tone,sun,smoothstep(.48,.86,patchwork.r*.46+fleck*.54)*.72);
 vec2 layer=p*.34+(bough.rb-.5)*.28;
 vec2 fold=1.-abs(fract(layer*.5)*2.-1.);
 vec2 scale=vec2(.49,.98);
 vec4 spray=textureGrad(sprays,vec2(.505-.5*step(.5,cold),.01)+fold*scale,dFdx(layer)*scale,dFdy(layer)*scale);
 tone*=.63+.84*fleck;
 tone*=mix(vec3(1.),vec3(.56)+spray.rgb*1.37,spray.a*.67);
 ALBEDO=mix(tone,vec3(.62,.78,.86),cold*smoothstep(.42,.83,crest*.7+fleck*.47))*(.33+.77*shade);
 NORMAL=normalize(NORMAL+vec3(bough.r-.5,leaf.g-.5,bough.b-.5)*.46);
 ROUGHNESS=.96;
}
