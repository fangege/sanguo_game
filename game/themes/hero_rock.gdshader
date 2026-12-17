shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 coord;
varying vec3 axis;
varying float foot;
void vertex(){
 coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=abs(mat3(MODEL_MATRIX)*NORMAL);
 foot=VERTEX.y;
}
vec3 slate(vec2 p){
 vec2 q=p*.157;
 return textureGrad(atlas,vec2(.01,.51)+.48*(1.-abs(fract(q*.5)*2.-1.)),dFdx(q)*.48,dFdy(q)*.48).rgb;
}
void fragment(){
 vec3 w=pow(abs(axis),vec3(3.));
 w/=max(.001,dot(w,vec3(1.)));
 vec3 rock=slate(coord.zy)*w.x+slate(coord.xz)*w.y+slate(coord.xy)*w.z;
 float ledge=sin(dot(coord,vec3(.73,3.5,-.51))+rock.g*5.);
 float base=1.-smoothstep(-.38,.27,foot);
 float moss=smoothstep(.23,.82,w.y+.35*base+.19*ledge);
 vec3 stone=rock*vec3(.78,.83,.89)*(.94+.08*ledge);
 stone*=mix(vec3(1.),vec3(.64,.85,.49),moss);
 float frost=smoothstep(1000.,1140.,coord.x)*(1.-smoothstep(74.,166.,coord.z));
 float west=(1.-smoothstep(388.,617.,coord.x))*(1.-smoothstep(208.,342.,coord.z));
 float humid=smoothstep(211.,436.,coord.z)*(1.-west);
 float green=clamp(.56*w.y+.33*base+.23*humid+.13*ledge,0.,.9)*(1.-west)*(1.-frost);
 stone=mix(stone,vec3(.107,.241,.071)*(.68+rock.g),green);
 stone*=mix(vec3(1.),vec3(1.24,.91,.66),west);
 ALBEDO=mix(stone*(1.-.36*base),vec3(.76,.85,.90),frost*smoothstep(.19,.78,w.y));
 ROUGHNESS=.9;
}
