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
// Rounded volumes in the mount's local coordinate system.
static void oval(float x,float y,float z,float w,float h,float l,Color col){
 int n=zoom>800?14:9;
 for(int k=0;k<6;k++){
  float t=PI*(k-3)/6,u=t+PI/6;
  V p=base,q=base;
  for(int m=0;m<=n;m++){
   float a=m*2*PI/n,X=co(a),Z=si(a);
   V b=P(x+w*X*co(t),y+h*si(t),z+l*Z*co(t));
   V c=P(x+w*X*co(u),y+h*si(u),z+l*Z*co(u));
   if(m)face(p,b,c,q,col,.79f+.26f*si(u)-.16f*(X*fz+Z*fx)*co(t));
   p=b;q=c;
  }
 }
}
static void horse(int i,int slot,float t,float moving,int primary){
 Color colors[]={0x703421,0xe0d5b9,0x403638,0x955332};
 Color coat=colors[(slot+i)%4],cloth=i<2?INDI:VERM,trim=primary?RIM:0xc3c8c3;
 Color armor=slot==0?0x435264:slot==1?0x805b36:0x34404a;
 float y=6.25f+moving*.29f*co(t*2)+.07f*si(T*2+i);
 float nod=moving*.45f*si(t*2)+.14f*co(T*2);
 oval(0,y,0,2.02f,2.17f,4.74f,coat);
 for(int end=-1;end<=1;end+=2){
  oval(0,y,end*2.88f,1.88f,2.23f,2.15f,coat);
  for(int side=-1;side<=1;side+=2){
   float x=1.03f*side,z=end*3.21f,phase=side*end*si(t)*moving,lift=side*end*co(t)*moving;
   if(lift<0)lift=0;
   V thigh=P(x,y+.29f,z),knee=P(x,3.1f+lift*.86f,z+.64f*end+phase*1.2f+lift*.72f);
   V foot=P(x,.6f+lift*1.55f,z+phase*2.51f);
   rod(thigh,knee,1.02f,.54f,coat,8);rod(knee,foot,.49f,.28f,coat,8);
   rod(mix(knee,foot,.72f),foot,.35f,.34f,0xe3c58f,7);
   rod(foot,plus(foot,V3(0,-.57f,0)),.39f,.49f,0x271e19,7);
  }
 }
 V tail=P(si(T*3)*.83f,y-2,-6.4f);
 rod(P(0,y+.84f,-4),tail,.58f,.73f,0x241b19,8);
 rod(tail,P(si(T*3)*1.32f,y-4.6f,-6.9f-moving*1.8f),.76f,.18f,0x32211c,8);
 rod(P(0,y,2.9f),P(0,y+4+nod,4.74f),1.96f,1.14f,coat,10);
 rod(P(0,y+1.3f,1.64f),P(0,y+4.76f+nod,4.36f),.48f,.57f,0x25201e,9);
 oval(0,y+4+nod,5.34f,1.1f,1.26f,1.37f,coat);
 rod(P(0,y+4.1f+nod,5.6f),P(0,y+2.84f+nod,7.18f),1.04f,.71f,coat,9);
 oval(0,y+2.8f+nod,7.15f,.76f,.65f,.72f,0x392723);
 rod(P(0,y+3.31f+nod,6.58f),P(0,y+3.11f+nod,6.85f),.91f,.9f,RIM,10);
 for(int s=-1;s<=1;s+=2){
  rod(P(s*.61f,y+4.8f+nod,5),P(s*.81f,y+6.15f+nod,5.34f),.37f,.04f,coat,7);
  oval(s*.98f,y+4.29f+nod,5.72f,.19f,.17f,.23f,0x1d1610);
  rod(P(s,y+4.9f+nod,5.18f),P(s*.9f,y+2.83f+nod,6.83f),.115f,.11f,0x542a17,5);
  rod(P(s*.9f,y+2.83f+nod,6.83f),P(1.26f*s,y+3.66f,2.4f),.09f,.09f,0x492816,5);
  face(P(s*1.69f,y+1.56f,-2.7f),P(s*1.74f,y+1.56f,1.6f),P(s*2.16f,y-1.17f,1.72f),P(s*2.19f,y-1.18f,-2.86f),cloth,1);
  rod(P(s*2.19f,y-1.18f,-2.86f),P(s*2.16f,y-1.17f,1.72f),.14f,.14f,RIM,5);
  V knee=P(s*2.06f,y+1.25f,1.48f),boot=P(s*2.4f,y-.98f,1.1f);
  rod(P(s*.92f,y+2.32f,0),knee,.75f,.62f,armor,8);rod(knee,boot,.58f,.4f,0x38251e,8);
  rod(boot,P(s*2.4f,y-1.1f,2.23f),.46f,.36f,0x291e18,8);
 }
 float b=y+2.08f;
 band(b,3.88f,1.29f,1.91f,armor,12);
 for(int k=0;k<7;k++)band(b+.48f*k,.13f,1.34f+k*.08f,1.37f+k*.08f,k%3?0x282534:trim,12);
 band(b+3.78f,.55f,2,.89f,cloth,12);
 band(b+4.24f,1.82f,.78f,1.12f,0xd19363,10);
 for(int s=-1;s<=1;s+=2){
  rod(P(.13f*s,b+5.18f,.94f),P(.67f*s,b+5.33f,.77f),.096f,.08f,0x271d17,5);
  rod(P(s,b+5.79f,.24f),P(.95f*s,b+4.1f,.43f),.36f,.29f,armor,6);
  V sh=P(s*1.82f,b+3.54f,0),el=P(2.13f*s,b+1.94f,.62f),hand=P(s*1.21f,b+1.62f,2.42f);
  rod(sh,el,.8f,.59f,cloth,9);rod(el,hand,.61f,.43f,armor,9);
  oval(1.84f*s,b+3.49f,0,1,.81f,1.05f,trim);
  rod(sh,mix(sh,el,.49f),1.01f,1.12f,armor,10);
  rod(mix(sh,el,.49f),mix(sh,el,.6f),1.13f,1.16f,trim,10);
  rod(mix(el,hand,.78f),hand,.53f,.48f,trim,8);
 }
 rod(P(0,b+4.74f,.8f),P(0,b+3.71f-.32f*i,1.16f),.55f,.085f,0x291c17,9);
 band(b+5.5f,.77f,1.47f,1.33f,armor,12);
 band(b+5.96f,.22f,1.55f,1.54f,trim,12);band(b+6.16f,.86f,1.39f,.42f,armor,12);
 band(b+7,.33f,.54f,.08f,trim,10);
 for(int s=-1;s<=1;s+=2){
 V crest=P(s*.42f,b+8.45f,-.74f);
 rod(P(0,b+7.21f,0),crest,.22f,.39f,cloth,8);
 rod(crest,P(s*.71f,b+8.07f+.34f*si(T*4),-3-slot*.56f),.39f,.04f,cloth,8);}
 V l=P(-1.9f,b+3.69f,-.75f),r=P(1.9f,b+3.69f,-.75f);
 for(int k=1;k<=9;k++){
  float w=1.9f+k*.074f,Y=b+3.66f-k*(.61f-moving*.18f)+k*.074f*si(T*5-k*.63f),z=-1-k*(.53f+moving*.24f);
  V a=P(-w,Y,z),c=P(w,Y+.22f,z);
  face(l,r,c,a,k==9?trim:cloth,.87f+.16f*si(T*5-k*.63f));l=a;r=c;}
 if(primary)banner(P(-2,b,-1.46f),12,cloth);
}
static V facing[4];
static void squad(int i){
 V a=army(i);if(!visible(a,zoom/3))return;
 int retreat=retTime&&i==retUnit,walk=retreat||U(i).wait;
 if(!facing[i].z&&!facing[i].x)facing[i]=V3(0,0,i>=2?-1:1);
 if(retreat|| (U(i).wait&&route(i,U(i).dest)>0)){
 V dir=retreat?sub(loc(i,U(i).pos),loc(i,retFrom)):sub(loc(i,path[0]),loc(i,U(i).pos));dir.y=0;facing[i]=norm(dir);}
 fx=facing[i].x;fz=facing[i].z;
 int index=0;
 for(int j=0;j<3;j++)if(U(i).alive&(1<<j)){
  base=a;V b=P(index==0?0:index==1?-8:8,0,index?-6:2);b.y=ht(b.x,b.z);
  shadeGround(b,5,8);base=b;horse(i,j,T*12.6f+j*.84f+i*4,walk,index==0);index++;
 }
}
