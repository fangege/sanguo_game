static V base;static float fx,fz;
static V P(float x,float y,float z){return V3(base.x+fz*x+fx*z,base.y+y,base.z+fz*z-fx*x);}
static void rod(V a,V b,float r,float s,Color c,int n){
 V axis=norm(sub(b,a)),u=norm(cross(axis,axis.y>.95f||axis.y<-.95f?V3(1,0,0):V3(0,1,0))),v=cross(axis,u),p=u;
 for(int i=1;i<=n;i++){
 float t=i*6.283185f/n;V q=plus(mul(u,co(t)),mul(v,si(t)));
 float k=.79f-.21f*(q.x+p.x)*.5f+.21f*q.y-.17f*q.z;
 face(plus(a,mul(p,r)),plus(a,mul(q,r)),plus(b,mul(q,s)),plus(b,mul(p,s)),c,k);p=q;}
}
static void band(float y,float h,float r,float s,Color c,int n){rod(P(0,y,0),P(0,y+h,0),r,s,c,n);}
static void block(V a,float x,float h,float z,Color c){
 V p=V3(a.x-x,a.y,a.z-z),q=V3(a.x+x,a.y,a.z-z),r=V3(q.x,a.y,a.z+z),s=V3(p.x,a.y,r.z),b=V3(0,h,0);
 face(p,q,plus(q,b),plus(p,b),c,.92f);face(q,r,plus(r,b),plus(q,b),c,.66f);
 face(r,s,plus(s,b),plus(r,b),c,.74f);face(s,p,plus(p,b),plus(s,b),c,1);
 face(plus(p,b),plus(q,b),plus(r,b),plus(s,b),c,1.12f);
}
static void banner(V a,float h,Color col){
 rod(a,plus(a,V3(0,h+.7f,0)),.13f,.09f,0x62331d,7);
 rod(plus(a,V3(0,h,0)),plus(a,V3(0,h+1.5f,0)),.35f,0,0xffc45a,7);
 for(int k=0;k<5;k++){
 float lo=k==0?0:k==1?.25f:k==2?2:k==3?2.3f:4.3f,hi=k==0?.25f:k==1?2:k==2?2.3f:k==3?4.3f:4.6f;
 V b=a,c=a;
 for(int j=0;j<=14;j++){
 float x=j*.44f,t=T*5-x*1.3f+a.z,y=h-.11f*x+.06f*x*si(t);
 V d=plus(a,V3(x,y-lo,.16f*x*co(t))),e=plus(a,V3(x,y-hi,.16f*x*co(t+.3f)));
 if(j)face(b,d,e,c,j==14||k==0||k==4||k==2?0xffca66:col,.84f+.23f*si(t));b=d;c=e;}
 }
}
static void shadeGround(V a,float r,float l){
 for(int k=0;k<12;k++){
 float t=k*PI/6,u=(k+1)*PI/6;
 V p=land(a.x+r*co(t),a.z+l*si(t)),q=land(a.x+r*co(u),a.z+l*si(u));
 p.y+=.19f;q.y+=.19f;a.y=ht(a.x,a.z)+.18f;
 emit(clip(a),0x10121b,1,.82f,0,0);emit(clip(p),0x10121b,1,.04f,0,0);emit(clip(q),0x10121b,1,.04f,0,0);}
}
#define INDI 0x134f9c
#define VERM 0xbe2719
#define METAL 0x475162
#define RIM 0xedb454
static void man(V a,int i,int j,float phase,float walk,float attack){
 base=a;int n=zoom>500?10:6;
 Color cloth=i<2?INDI:VERM,steel=j==0?0x94723c:METAL;
 float bob=.12f*si(T*2+phase*.02f)+walk*.24f*co(phase*2),y=4.45f+bob;
 for(int d=-1;d<=1;d+=2){
 float step=d*si(phase)*walk,lift=d*co(phase)*walk;if(lift<0)lift=0;
 float x=d*.69f,z=step*2.24f+d*.36f;
 V hip=P(x,y,0),knee=P(x,2.33f+lift*.61f,.38f+z*.54f+lift*.74f),foot=P(x,.5f+lift*1.33f,z);
 rod(hip,knee,.68f,.52f,0x2c2a30,n);rod(knee,foot,.53f,.38f,0x2d2420,n);
 rod(knee,mix(knee,foot,.16f),.56f,.54f,RIM,n);
 rod(foot,plus(foot,V3(fx*.89f,-.12f,fz*.89f)),.48f,.36f,0x201a17,n);
 }
 band(y-1.05f,1.88f,1.68f,1.19f,cloth,n);band(y-.89f,.16f,1.67f,1.65f,RIM,n);
 band(y+.5f,2.72f,1.18f,1.61f,steel,n);
 for(int k=0;k<5;k++)band(y+.56f+k*.47f,.108f,1.23f+k*.08f,1.25f+k*.08f,k==0?RIM:0x252931,n);
 band(y+3.15f,.43f,1.68f,.68f,cloth,n);
 band(y+3.48f,1.53f,.66f,1.02f,0xd99b65,n);
 if(zoom>=400){
 for(int side=-1;side<=1;side+=2){
 rod(P(.18f*side,y+4.32f,.89f),P(.57f*side,y+4.43f,.78f),.092f,.06f,0x221815,4);
 rod(P(.84f*side,y+4.63f,.34f),P(.76f*side,y+3.55f,.37f),.31f,.22f,steel,5);}
 rod(P(0,y+4.3f,.86f),P(0,y+4.03f,1.09f),.1f,.124f,0xcd894e,5);
 rod(P(0,y+3.92f,.77f),P(0,y+3.19f,.85f),.47f,.12f,0x32241d,7);}
 band(y+4.52f,.52f,1.22f,1.13f,steel,n);band(y+4.89f,.19f,1.34f,1.27f,RIM,n);
 band(y+5.04f,.65f,1.21f,.69f,steel,n);band(y+5.68f,.24f,.72f,.08f,RIM,n);
 rod(P(0,y+5.86f,0),P(0,y+6.69f,-.45f),.14f,.36f,cloth,n);
 rod(P(0,y+6.69f,-.45f),P(.12f*si(T*6),y+6.39f,-1.8f),.37f,.03f,cloth,n);
 for(int d=-1;d<=1;d+=2){
 float arm=-d*walk*si(phase),thrust=d==1?attack:0;
 V shoulder=P(1.54f*d,y+2.87f,0),elbow=P(d*1.86f,y+1.39f+thrust,arm*.9f+.4f+thrust),hand=P(d*1.89f,y+1.5f+thrust,1.88f+arm+thrust*1.5f);
 rod(shoulder,elbow,.72f,.46f,cloth,n);rod(elbow,hand,.53f,.43f,steel,n);
 rod(mix(elbow,hand,.8f),hand,.49f,.46f,RIM,n);
 rod(plus(shoulder,V3(0,.58f,0)),mix(shoulder,elbow,.53f),.45f,.89f,steel,n);
 rod(mix(shoulder,elbow,.5f),mix(shoulder,elbow,.62f),.94f,.91f,RIM,n);
 if(d<0){
 V front=V3(fx,0,fz);
 rod(hand,plus(hand,mul(front,.19f)),1.76f,1.76f,RIM,12);
 rod(plus(hand,mul(front,.18f)),plus(hand,mul(front,.59f)),1.62f,.41f,cloth,12);
 rod(plus(hand,mul(front,.58f)),plus(hand,mul(front,.88f)),.43f,0,RIM,9);
 }else{
 float angle=.24f+arm*.14f+attack*1.24f;
 V pole=V3(fx*si(angle),co(angle),fz*si(angle));
 rod(sub(hand,mul(pole,4.7f)),plus(hand,mul(pole,6.4f)),.119f,.098f,0x63391e,5);
 rod(plus(hand,mul(pole,5.6f)),plus(hand,mul(pole,6.47f)),.36f,.13f,0xe63923,6);
 rod(plus(hand,mul(pole,6.4f)),plus(hand,mul(pole,8.3f)),.32f,0,0xdbeafa,6);
 }}
 if(j==0)banner(P(-1,y,-1),13,cloth);
}
static V facing[4];
static void squad(int i){
 V a=army(i);if(!visible(a,zoom/3))return;
 float walk=0,hit=0;
 if(!facing[i].z&&!facing[i].x)facing[i]=V3(0,0,i>=2?-1:1);
 if(U(i).wait&&route(i,U(i).dest)>0){
 V dir=sub(loc(i,path[0]),loc(i,U(i).pos));dir.y=0;facing[i]=norm(dir);walk=1;
 if(hostile(path[0])&&U(i).wait>=26){walk=0;hit=.54f-.53f*co((U(i).wait-26)*.72f);}}
 for(int k=0;k<2;k++)if(i>=2&&U(k).wait>26&&U(k).dest==U(i).pos)hit=.5f+.5f*si(T*19);
 fx=facing[i].x;fz=facing[i].z;
 for(int j=0;j<12;j++){
 base=a;V b=P((j%4-1.5f)*5.7f,0,(1-j/4)*6.5f);b.y=ht(b.x,b.z);
 shadeGround(plus(b,V3(1,0,1)),4,4);
 if(walk&&zoom>225){
  for(int l=0;l<3;l++){
   float f=T*2.4f+j*.36f+l*.33f;f-=(int)f;
   V dust=plus(b,V3(-fx*6*f+si(j+l)*1.52f,.25f+f*1.55f,-fz*6*f+co(j+l)));
   float r=.46f*(1-f);block(dust,r,.21f,r,0xd9b675);
  }}
 man(b,i,j,T*16.6f+j*.37f+i*4,walk,hit);}
}
