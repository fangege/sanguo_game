shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D erosion : repeat_enable,filter_linear_mipmap;
varying vec3 world;
varying float slope;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 slope=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
 vec2 rock=world.xz*vec2(.067,.083)+world.y*vec2(.026,-.128);
 vec3 blot=texture(erosion,rock*.45).rgb;
 vec3 grit=texture(erosion,rock*2.8).rgb;
 float strata=world.y*.56+world.x*.14+world.z*.074+.38*blot.r+.15*grit.b;
 float seam=abs(fract(strata)-.5);
 float recess=smoothstep(.02,.14,seam);
 float up=smoothstep(.16,.75,slope);
 float moss=smoothstep(.31,.72,blot.r+.22*grit.r)*(1.-smoothstep(.55,5.9,world.y));
 float sun=smoothstep(1.5,11.,world.y);
 vec3 slate=mix(vec3(.173,.211,.225),vec3(.456,.426,.356),.67*blot.b+.33*grit.r);
 slate*=.72+.28*recess;
 vec3 crown=mix(vec3(.492,.441,.343),vec3(.67,.658,.576),sun);
 vec3 shrub=mix(vec3(.121,.195,.123),vec3(.347,.391,.179),blot.g);
 ALBEDO=mix(mix(slate,crown,.76*up),shrub,moss*(.55+.35*up))*(.76+.48*grit.g);
 NORMAL=normalize(NORMAL+.28*(grit-.5));
 ROUGHNESS=.94;
}
