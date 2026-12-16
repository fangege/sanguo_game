shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 pos;
varying vec3 axis;
void vertex(){pos=VERTEX;axis=abs(NORMAL);}
void fragment(){
 vec3 c=COLOR.rgb;
 float side=step(axis.z,axis.x);
 vec2 p=vec2(mix(pos.x,pos.z,side),-pos.y);
 vec2 q=p*vec2(.33,.44);
 vec3 brick=textureGrad(atlas,vec2(.506)+.488*fract(q),dFdx(q)*.488,dFdy(q)*.488).rgb;
 float stone=1.-smoothstep(.008,.033,min(min(distance(c,vec3(.569,.525,.443)),distance(c,vec3(.408,.365,.325))),min(distance(c,vec3(.686,.631,.545)),distance(c,vec3(.404,.337,.29)))));
 float light=step(.98,c.r)*step(.62,c.g)*step(c.b,.27);
 float roof=step(.16,axis.y)*(1.-smoothstep(.055,.095,min(distance(c,vec3(.141,.341,.573)),min(distance(c,vec3(.067,.463,.416)),distance(c,vec3(.702,.22,.129))))));
 float row=fract(pos.y*6.);
 float ribs=.5+.5*cos(p.x*43.);
 float groove=smoothstep(.05,.22,row)*(1.-smoothstep(.88,1.,row));
 vec3 tile=c*(.68+.31*ribs+.24*groove)+vec3(.11,.106,.09)*smoothstep(.86,.99,ribs)*groove;
 float rim=pow(max(0.,1.-abs(dot(normalize(NORMAL),normalize(VIEW)))),3.);
 float court=1.-smoothstep(.008,.035,distance(c,vec3(.682,.522,.325)));
 float stair=1.-smoothstep(.008,.035,distance(c,vec3(.784,.635,.443)));
 vec2 floor_uv=pos.xz*vec2(.32,.42);
 vec3 paving=textureGrad(atlas,vec2(.506)+.488*fract(floor_uv),dFdx(floor_uv)*.488,dFdy(floor_uv)*.488).rgb;
 float lane=1.-smoothstep(.73,.83,abs(pos.x));
 float border=1.-smoothstep(.015,.055,abs(abs(pos.x)-.88));
 vec3 court_color=paving*vec3(1.25,1.15,.96)*(.81+.38*lane)+vec3(.28,.19,.06)*border;
 vec3 finish=mix(c,brick*(.64+.71*c.r),stone);
 finish=mix(finish,court_color,court);
 finish=mix(finish,mix(brick,paving,axis.y)*vec3(1.47,1.29,1.07),stair);
 finish=mix(finish,tile,roof);
 ALBEDO=finish*(.71+.32*smoothstep(-.2,1.8,pos.y))+vec3(.082,.062,.036)*rim;
 EMISSION=light*vec3(1.,.54,.08)*(.63+.11*sin(TIME*4.+pos.x));
 ROUGHNESS=mix(.86,.48,roof);
}
