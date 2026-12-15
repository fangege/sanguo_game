static void roof(V a,float w,float l,float h){
 for(int i=0;i<4;i++){
 float u=i*.25f,v=u+.25f;
 V prev=a,last=a;
 for(int j=0;j<=32;j++){
 float x=j<=8?j*.25f-1:j<=16?1:j<=24?5-j*.25f:-1,z=j<=8?-1:j<=16?j*.25f-3:j<=24?1:7-j*.25f;
 float curl=x*x*z*z*1.65f;
 V p=plus(a,V3(x*w*(1-u*.58f),curl*(1-u)+h*u*u,z*l*(1-u*.91f)));
 V q=plus(a,V3(x*w*(1-v*.58f),curl*(1-v)+h*v*v,z*l*(1-v*.91f)));
 if(j)face(prev,p,q,last,j%2?0x394758:0x526073,j<=8?1.12f:j<=16?.77f:j<=24?.86f:1);
 if(i==0&&j)rod(prev,p,.28f,.28f,0xbe8438,4);
 last=q;prev=p;}}
 block(plus(a,V3(0,h-.1f,0)),w*.51f,.64f,.62f,0xc4904f);
}
static void tower(V a,int tiers){
 for(int i=0;i<tiers;i++){
 float w=8-i*1.4f;
 block(a,w,4.7f,w*.65f,0x923625);
 for(int j=-3;j<=3;j++)for(int k=-1;k<=1;k+=2)
 block(plus(a,V3(j*w*.31f,.6f,k*w*.651f)),w*.108f,3,.17f,j%2?0xe4bc78:0x362425);
 roof(plus(a,V3(0,4.6f,0)),w+3,w*.68f+3,4.4f);a.y+=7.6f;}
}
static void town(int j){
 int p=bases[j][0],kind=bases[j][1];V a=cell(p);
 if(!visible(a,zoom/2))return;
 Color col=game.side[j]==1?INDI:game.side[j]==2?VERM:0x198b6a;
 shadeGround(a,32,27);
 if(kind==3){for(int k=-3;k<=3;k++)block(plus(a,V3(0,-.9f,2*k)),17,1.6f,.95f,0x916337);tower(a,1);}
 else{
 for(int i=-1;i<=1;i+=2){
 block(plus(a,V3(i*12,-3,0)),8,12,kind==2?5:12,0x908779);
 if(zoom>175)for(int sign=-1;sign<=1;sign+=2)for(int row=0;row<8;row++)for(int col=0;col<5;col++){
 V q=plus(a,V3(i*(5.6f+col*3.13f+.24f*(row%2)),row*1.25f-1,sign*(kind==2?5:12)));
 block(q,1.52f,1.19f,.1f,blend(0x746f63,0xc8b394,(row*157+col*105)%185));}
 for(int k=0;k<5;k++)for(int s=-1;s<=1;s+=2)block(plus(a,V3(i*(5+3.3f*k),8.9f,s*(kind==2?4:11))),1,1.9f,1,0xc1b59c);
 if(kind!=2)tower(plus(a,V3(13*i,9,0)),1);}
 block(plus(a,V3(0,6,0)),6,3,5,0xae9b7f);
 tower(plus(a,V3(0,9,0)),j==goals[2]?3:2);}
 banner(plus(a,V3(-9,9,4)),13,col);banner(plus(a,V3(9,9,4)),13,col);
}
static unsigned seed;
static float randf(void){seed=seed*1664525+1013904223;return (seed>>16)/65536.f;}
static void pine(V a,float h,int j){
 if(!visible(a,zoom/4))return;
 float wind=si(T*2.1f+a.x*.075f+a.z*.08f)*.068f+.032f;
 V top=plus(a,V3(wind*h,h,wind*.4f*h));
 rod(a,mix(a,top,.82f),h*.042f,.16f,0x623b22,5);
 int n=zoom>200?12:6;
 if(zoom>150)for(int k=0;k<26;k++){
 float t=.27f+.022f*k,u=j+k*2.4f,r=h*(.32f-.28f*t);
 V b=mix(a,top,t),c=plus(b,V3(co(u)*r,-.24f*r,si(u)*r));
 V e=V3(si(u)*r*.38f,0,-co(u)*r*.38f),f=plus(b,V3(0,r*.52f,0));
 V m=mix(b,c,.63f);
 Color tint=j%5==0?0x8a9f3f:j%3?0x42703b:0x67882e;
 face(f,plus(m,e),c,f,tint,.73f+t*.55f-.2f*co(u));
 face(f,sub(m,e),c,f,tint,.49f+t*.5f-.15f*si(u));
 }
 for(int k=0;k<4;k++){
 float t=.21f+.159f*k,r=h*(.195f-.027f*k);
 V b=mix(a,top,t),c=mix(a,top,.64f+.124f*k);
 V prev=b;
 for(int l=0;l<=n;l++){
 float ang=l*6.283185f/n+j,s=r*(1+.14f*co(ang*4+j));
 V v=plus(b,V3(co(ang)*s,si(ang*3+j)*r*.29f,si(ang)*s));
 if(l)face(prev,v,c,c,j%5==0?0x90a943:j%3?0x397446:0x5f883b,.66f+k*.12f-.25f*co(ang)-.19f*si(ang));prev=v;}}
}
static void meadow(void){
 if(zoom<165)return;
 for(int p=0;p<COUNT;p++){
 if(!LAND(p)||!visible(cell(p),zoom*3/4))continue;
 seed=p*58431;
 for(int k=0;k<95;k++){
 float x=PX(p)+randf()*82-41,z=PY(p)+randf()*62-31;
 V a=land(x,z);if(a.y<.8f||!visible(a,20))continue;
 if(absn(x-PX(p))<16||absn(z-PY(p))<9)continue;
 float h=.35f+randf()*1.22f,wind=si(3*T+.31f*x+.11f*z)*.31f;
 for(int j=-1;j<=1;j++){
 V b=plus(a,V3(j*.51f+wind,h,j*.37f));
 face(plus(a,V3(j*.23f-.17f,0,-.08f)),plus(a,V3(j*.23f+.15f,0,.14f)),b,b,k%4?0x79822e:0xcabb67,1+j*.16f);}}
 }}
static void forest(void){
 meadow();
 for(int p=0;p<COUNT;p++){
 seed=71223+p*97;
 int n=SITE(p)>=0?0:!LAND(p)?11:LAND(p)>=15?13:6;
 for(int j=0;j<n;j++){
 float x=PX(p)+(randf()-.5f)*76,z=PY(p)+(randf()-.5f)*61;
 V a=land(x,z);float h=10+randf()*15;
 if(a.y<.1f||a.y>40||(LAND(p)&&absn(x-PX(p))<26&&absn(z-PY(p))<24))continue;
 if(!visible(a,zoom/3))continue;
 shadeGround(a,h*.44f,h*.39f);pine(a,h,p+j);}
 }}
static void water(void){
 for(int x=1110;x<1820;x+=3)for(int z=492;z<645;z+=2){
 if(!visible(V3(x,0,z),120))continue;
 V v[4];for(int i=0;i<4;i++){
 float X=x+(i==1||i==2?3:0),Z=z+(i>=2?2:0);
 float y=.31f*si(X*.19f+Z*.47f-T*3)+.23f*si(Z*.93f-X*.126f+T*2);
 v[i]=V3(X,y,Z);}
 for(int k=0;k<6;k++){
 V q=v[k<3?k:k==3?0:k-2];
 float foam=.5f+.5f*si(q.z*1.2f-q.x*.24f+T*3);
 float l=.88f+q.y*.23f+.09f*foam+.11f*si(q.z*.3f+q.x*.05f-T);
 emit(clip(q),0x37959b,l,1,0,0);}}
 seed=329;
 for(int i=0;i<1000;i++){
 float x=randf()*632+T*(6+randf()*7);x=1170+x-632*(int)(x/632);
 float z=530+randf()*74,l=2+randf()*12;
 face(V3(x,.53f,z),V3(x+l,.53f,z+.1f),V3(x+l*.71f,.53f,z+.45f),V3(x+1,.53f,z+.31f),0xa1e4df,.76f+.28f*si(i+T*3));}
}
static void terrain(void){
 glEnable(3553);glBindTexture(3553,1);
 int s=zoom<130?8:4;
 for(int z=0;z<1080;z+=s)for(int x=0;x<1816;x+=s){
 if(!visible(V3(x,ht(x,z),z),zoom/4+40))continue;
 for(int i=0;i<6;i++){
 float a=x+(i==1||i==2||i==4?s:0),b=z+(i==2||i>=4?s:0);
 emit(clip(land(a,b)),0xffffff,1,1,a/2048,b/2048);}}
 flush();glDisable(3553);
}
static void halo(V a,float r,Color c){
 for(int i=0;i<48;i++){
 float t=i*PI/24,u=(i+1)*PI/24;
 V h=V3(0,.38f,0);
 face(plus(h,land(a.x+co(t)*r,a.z+si(t)*r)),plus(h,land(a.x+co(u)*r,a.z+si(u)*r)),plus(h,land(a.x+co(u)*(r+.63f),a.z+si(u)*(r+.63f))),plus(h,land(a.x+co(t)*(r+.63f),a.z+si(t)*(r+.63f))),c,1);}
}
static void scene(int p){
 glViewport(0,0,cw,ch);glClearColor(.69f,.79f,.83f,1);glClear(16640);glEnable(2929);glEnable(3042);
 terrain();water();forest();for(int j=0;j<SITES;j++)town(j);
 if(showGrid)for(int j=0;j<COUNT;j++)if(LAND(j))halo(cell(j),28,0xb0b370);
 for(int i=0;i<4;i++)if(U(i).men){squad(i);if(i==sel&&!clean)halo(army(i),14,0xffdf55);}
 if(sel>=0&&p>=0&&p!=U(sel).pos){
 int n=route(sel,p);V a=army(sel);n=route(sel,p);
 for(int k=0;k<n;k++){V b=cell(path[k]);for(int j=1;j<10;j++){V d=mix(a,b,j*.1f);d.y=ht(d.x,d.z)+.5f;block(d,.42f,.38f,.42f,0xffffaa);}a=b;}
 if(n>0)halo(a,12,hostile(p)?0xff4333:0x8dffff);}
 flush();glDisable(2929);
}
