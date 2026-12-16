shader_type spatial;
varying vec2 p;
float hash2(vec2 a){return fract(sin(dot(a,vec2(12.9898,78.233)))*43758.545);}
float field(vec2 a){
 vec2 i=floor(a), f=fract(a);
 f=f*f*(3.-2.*f);
 return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void vertex(){p=VERTEX.xz;}
void fragment(){
 float t=field(p*.21)*.55+field(p*.6)*.27+field(p*4.)*.18;
 float path=1.-smoothstep(1.,4.,abs(p.y+sin(p.x*.24)*1.3)+t*2.);
 vec3 grass=mix(vec3(.16,.27,.15),vec3(.61,.63,.33),t);
 vec2 d=abs(p)-vec2(29.,20.);
 float edge=max(d.x,d.y);
 ALBEDO=mix(grass,vec3(.65,.535,.36),path*.82)*(.91+.15*field(p*12.))*(1.-.37*smoothstep(.0,3.,edge));
 if(abs(edge)<.06)ALBEDO=vec3(.8,.7,.46);
}
