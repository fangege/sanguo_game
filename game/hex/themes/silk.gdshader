shader_type canvas_item;
render_mode unshaded;
uniform sampler2D picture : hint_screen_texture,repeat_disable,filter_linear;
float luma(vec3 v){return dot(v,vec3(.26,.62,.12));}
float speck(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 px=SCREEN_PIXEL_SIZE;
 vec3 c=texture(picture,uv).rgb;
 float y=luma(c);
 float dx=luma(texture(picture,uv+vec2(px.x,0.)).rgb)-luma(texture(picture,uv-vec2(px.x,0.)).rgb);
 float dy=luma(texture(picture,uv+vec2(0.,px.y)).rgb)-luma(texture(picture,uv-vec2(0.,px.y)).rgb);
 float ink=smoothstep(.045,.44,length(vec2(dx,dy)));
 float fiber=speck(floor(FRAGCOORD.xy*vec2(.33,1.)));
 float silk=speck(floor(FRAGCOORD.xy));
 float dye=smoothstep(.035,.139,max(c.r,c.b)-c.g);
 float cool=smoothstep(.035,.14,c.g-c.r)*smoothstep(-.115,.024,c.b-c.g);
 vec3 paper=vec3(.925,.815,.608);
 vec3 hills=mix(vec3(.165,.251,.219),vec3(.484,.616,.459),smoothstep(.08,.43,y));
 hills=mix(hills,paper,smoothstep(.32,.81,y));
 vec3 field=mix(hills,c,.23);
 field=mix(field,mix(vec3(.203,.412,.379),vec3(.55,.686,.563),smoothstep(.1,.6,y)),cool*.89);
 vec3 paint=mix(field,c*.91+paper*.08,dye);
 paint=mix(paint,vec3(.157,.156,.115),ink*.52);
 float edge=smoothstep(.34,.53,abs(uv.x-.5));
 float wisp=sin(uv.x*38.+uv.y*21.)*.016+sin(uv.x*19.-uv.y*48.)*.01;
 float mist=smoothstep(.335,.5,abs(uv.y-.5)+wisp)*.24+.08*edge;
 mist+=smoothstep(.39,.51,abs(uv.x-.5)+wisp)*(.21+.12*sin(uv.y*43.+uv.x*11.));
 paint=mix(paint,paper,mist*(1.-dye*.73));
 COLOR=vec4(paint+(.038*(fiber-.5)+.066*(silk-.5)),1.);
}
