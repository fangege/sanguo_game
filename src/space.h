extern void glViewport(int,int,int,int),glClearColor(float,float,float,float),glClear(int),glEnable(int),glDisable(int),glEnableClientState(int),glVertexPointer(int,int,int,const void*),glColorPointer(int,int,int,const void*),glTexCoordPointer(int,int,int,const void*),glDrawArrays(int,int,int),glBindTexture(int,int),glTexParameteri(int,int,int),glTexImage2D(int,int,int,int,int,int,int,int,const void*),glBlendFunc(int,int);
extern const float heights[];
extern const unsigned char ground[];
typedef struct{float x,y,z;} V;
typedef struct{float x,y,z,w,r,g,b,a,u,v;} Pt;
static Pt buf[60000];
static int count,cw=SW,ch=SH;
static int clean;
static float yaw=2.87f,pitch=.51f,T,cs,sn,ct,st,depthCam;
#define PI 3.14159265f
#define V3(a,b,c) ((V){a,b,c})
static float si(float x){x-=6.2831853f*(int)(x/6.2831853f);if(x>PI)x-=2*PI;if(x< -PI)x+=2*PI;float y=1.27323954f*x-.405284735f*x*(x<0?-x:x);return y+.225f*(y*(y<0?-y:y)-y);}
static float co(float x){return si(x+PI/2);}
static float root(float x){float t;__asm__("sqrtss %1,%0":"=x"(t):"x"(x));return t;}
static V plus(V a,V b){return V3(a.x+b.x,a.y+b.y,a.z+b.z);}
static V sub(V a,V b){return V3(a.x-b.x,a.y-b.y,a.z-b.z);}
static V mul(V a,float f){return V3(a.x*f,a.y*f,a.z*f);}
static V mix(V a,V b,float f){return plus(a,mul(sub(b,a),f));}
static V cross(V a,V b){return V3(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
static V norm(V a){return mul(a,1/root(.000001f+a.x*a.x+a.y*a.y+a.z*a.z));}
static float ht(float x,float z){
 int i=clamp(x/4,0,510),j=clamp(z/4,0,510);float a=x*.25f-i,b=z*.25f-j;const float *h=heights+i+j*512;
 return (h[0]*(1-a)+h[1]*a)*(1-b)+(h[512]*(1-a)+h[513]*a)*b;
}
static V land(float x,float z){return V3(x,ht(x,z),z);}
static V cell(int p){return land(PX(p),PY(p));}
static void camera(void){
 camX=clamp(camX,15,1800);camY=clamp(camY,15,1056);
 cs=co(yaw);sn=si(yaw);ct=co(pitch);st=si(pitch);depthCam=110000.f/zoom;
}
static void slide(float x,float z){camX+=(int)(cs*x+sn*z);camY+=(int)(cs*z-sn*x);camera();}
static void zoomAt(int m){zoom=clamp(zoom*(m>0?119:84)/100,47,1700);camera();}
static Pt clip(V p){
 float x=p.x-camX,z=p.z-camY,y=p.y-6,q=sn*x+cs*z,w=depthCam-q*ct-y*st;
 return (Pt){(cs*x-sn*z)*1.617647f,(y*ct-q*st)*2.682927f+w*.1195122f,w*1.0004f-2,w};
}
static int project(V p,int *x,int *y){
 Pt a=clip(p);if(a.w<1){*x=*y=-10000;return 0;}
 *x=680+680*a.x/a.w;*y=410-410*a.y/a.w;return 1;
}
static int visible(V p,int margin){int x,y;return project(p,&x,&y)&&x>=-margin&&x<SW+margin&&y>=-margin&&y<SH+margin;}
static V loc(int i,int p){
 V a=cell(p);if(SITE(p)>=0){a.x+=i==1?32:-32;a.z+=19;a.y=ht(a.x,a.z);}
 return a;
}
static V army(int i){
 V a=loc(i,U(i).pos);
 if(retTime&&i==retUnit){a=mix(a,loc(i,retFrom),retTime/30.f);a.y=ht(a.x,a.z);return a;}
 if(U(i).wait&&U(i).dest>=0&&route(i,U(i).dest)>0){
 float t=U(i).wait/43.f;if(hostile(path[0]))t=t<.64f?t:.64f;
 a=mix(a,loc(i,path[0]),t);a.y=ht(a.x,a.z);}
 return a;
}
static void position(int i,int *x,int *y){project(plus(army(i),V3(0,7,0)),x,y);}
static int unitAt(int x,int y){
 int best=999999,id=-1;
 for(int i=0;i<4;i++)if(U(i).men){int u,v;position(i,&u,&v);int r=clamp(zoom*15/100,22,220);
 int d=sq(clamp(x-u,-5000,5000))+sq(clamp(y-v,-5000,5000));if(d<best&&(d<r*r||(absn(u-x)<51&&absn(y-v+r+10)<16))){best=d;id=i;}}
 return id;
}
static int cellAt(int x,int y){
 if(!clean&&(y<TOP||y>=BOT))return -1;
 int i=unitAt(x,y);if(i>=0)return U(i).pos;
 for(int j=0;j<SITES;j++){int a,b,p=bases[j][0];project(plus(cell(p),V3(0,16,0)),&a,&b);
 if(absn(x-a)<max(38,zoom*13/100)&&absn(y-b)<max(16,zoom*14/100))return p;}
 float u=(x-680)/1100.f,v=(361-y)/1100.f;
 if(st-v*ct<.01f)return -1;
 float l=(depthCam*st+6)/(st-v*ct),q=depthCam*ct-l*(ct+v*st);
 float X=camX+cs*u*l+sn*q,Z=camY-sn*u*l+cs*q;
 int best=2300,id=-1;for(i=0;i<COUNT;i++){float d=(X-PX(i))*(X-PX(i))+(Z-PY(i))*(Z-PY(i));if(d<best){best=d;id=i;}}
 return id;
}
static void flush(void){if(count)glDrawArrays(4,0,count);count=0;}
static void emit(Pt p,Color c,float k,float alpha,float u,float v){
 float f=(p.w-depthCam*.99f)*.002f;if(f<0)f=0;if(f>.88f)f=.88f;
 k*=(1-f)/255;
 p.r=((c>>16)&255)*k+.71f*f;p.g=((c>>8)&255)*k+.8f*f;p.b=(c&255)*k+.81f*f;p.a=alpha;p.u=u;p.v=v;
 buf[count++]=p;if(count==60000)flush();
}
static void face(V a,V b,V c,V d,Color col,float k){
 Pt A=clip(a),B=clip(b),C=clip(c),E=clip(d);
 emit(A,col,k,1,0,0);emit(B,col,k,1,0,0);emit(C,col,k,1,0,0);
 emit(A,col,k,1,0,0);emit(C,col,k,1,0,0);emit(E,col,k,1,0,0);
}
static void tex(int id,int w,int h,int fmt,const void *data){
 glBindTexture(3553,id);glTexParameteri(3553,10241,9729);glTexParameteri(3553,10240,9729);
 glTexImage2D(3553,0,fmt,w,h,0,fmt,5121,data);
}
static void setup(void){
 glEnableClientState(32884);glEnableClientState(32886);glEnableClientState(32888);
 glVertexPointer(4,5126,sizeof(Pt),buf);glColorPointer(4,5126,sizeof(Pt),&buf[0].r);glTexCoordPointer(2,5126,sizeof(Pt),&buf[0].u);
 glBlendFunc(770,771);tex(1,2048,2048,6407,ground);
}
