shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D erosion : repeat_enable,filter_linear_mipmap;
varying vec3 local;
varying vec3 tilt;
varying vec2 level;
void vertex(){
 local=VERTEX;
 tilt=MODEL_NORMAL_MATRIX*NORMAL;
 level=COLOR.rg;
}
void fragment(){
 vec2 p=local.xz+local.y*vec2(.074,-.061);
 vec3 n=texture(erosion,p*.112).rgb;
 vec3 grain=texture(erosion,p*.86).rgb;
 float t=level.x+.105*(n.r-.5)+.058*(grain.g-.5);
 vec3 foot=vec3(.77,.625,.395);
 vec3 jade=vec3(.202,.58,.472);
 vec3 blue=vec3(.084,.321,.596);
 vec3 pigment=mix(foot,jade,smoothstep(.01,.52,t));
 pigment=mix(pigment,blue,smoothstep(.46,.97,t+.09*level.y));
 float line=sin(14.*p.x+8.*p.y+1.8*local.y+6.*n.g+grain.b);
 float contour=abs(fract(10.*t+.34*n.r)-.5);
 float pen=1.-smoothstep(.01,.093+fwidth(contour)*.25,contour);
 float fold=sin(6.*p.x+3.5*p.y+.95*local.y+5.*n.r);
 float shade=dot(normalize(tilt),normalize(vec3(-.7,.41,.52)));
 float stroke=smoothstep(.69,.98,line)*(.47+.53*fold);
 vec3 col=pigment*(.92+.16*shade+.16*fold+.13*(grain.b-.5)-.44*stroke-.16*pen);
 ALBEDO=mix(col,vec3(.12,.2,.19),.6*smoothstep(.92,1.,t));
}
