typedef void* Hnd;
extern Hnd eglGetDisplay(void*),eglCreateContext(Hnd,Hnd,Hnd,int*),eglCreatePbufferSurface(Hnd,Hnd,int*);
extern int eglInitialize(Hnd,int*,int*),eglBindAPI(int),eglChooseConfig(Hnd,int*,Hnd*,int,int*),eglMakeCurrent(Hnd,Hnd,Hnd,Hnd);
extern void glReadPixels(int,int,int,int,int,int,void*);
static void snap(char *name){
 render();glReadPixels(0,0,SW,SH,6408,5121,pix);
 FILE *f=name?fopen(name,"wb"):stdout;for(int i=SH-1;i>=0;i--)fwrite(pix+i*SW,4,SW,f);if(name)fclose(f);}
int main(int argc,char**argv){
 Hnd d=eglGetDisplay(0),config;int n;
 assert(eglInitialize(d,0,0));eglBindAPI(0x30a2);
 int cfg[]={0x3033,1,0x3040,8,0x3025,24,0x3024,8,0x3023,8,0x3022,8,0x3038},surf[]={0x3057,SW,0x3056,SH,0x3038};
 assert(eglChooseConfig(d,cfg,&config,1,&n)&&n);Hnd b=eglCreatePbufferSurface(d,config,surf);
 assert(eglMakeCurrent(d,b,b,eglCreateContext(d,config,0,0)));
 initialize();setup();sel=0;toastTime=0;mx=640;my=360;
 snap("out/view.raw");clean=1;camX=600;camY=129;zoom=1500;yaw=-.52f;pitch=.37;snap("out/close.raw");
 camX=1410;camY=562;zoom=540;pitch=.55f;yaw=1.19f;snap("out/river.raw");
 initialize();camera();int x,y;position(0,&x,&y);left(x,y);assert(sel==0);
 position(2,&x,&y);right(x,y);assert(U(0).dest==U(2).pos);
 for(int k=0;k<45;k++)tick();assert(!U(2).men);
 int gate=bases[goals[0]][0];position(1,&x,&y);left(x,y);assert(sel==1);
 project(plus(cell(gate),V3(0,16,0)),&x,&y);
 fprintf(stderr,"gate %d %d pick %d\n",x,y,cellAt(x,y));
 right(x,y);for(int k=0;k<500;k++)tick();assert(U(1).attacked);
 nextRound();sel=0;order(0,gate);for(int k=0;k<100;k++)tick();assert(wonCount()==1);
 for(int k=0;k<6&&!game.result;k++){
 for(int i=0;i<2&&!game.result;i++)if(!U(i).attacked&&U(i).mp){
 sel=i;order(i,bases[goals[wonCount()]][0]);for(int t=0;t<650;t++)tick();}
 if(!game.result)nextRound();}
 assert(game.result==1);fprintf(stderr,"PASS round %d\n",game.round);
 if(argc<2)return 0;
 initialize();camera();toastTime=0;sel=0;mx=0;my=0;
 for(int frame=0;frame<960;frame++){int k=frame/2;float time=frame*.5f;
 T=time*.06666667f;
 if(k<65){clean=1;camX=600;camY=129;zoom=1530-6*time;yaw=.04f-time*.021f;pitch=.34f+.002f*time;sel=-1;}
 if(!(frame%2)&&k==65){clean=0;initialize();camera();toastTime=0;position(1,&mx,&my);left(mx,my);assert(sel==1);}
 if(!(frame%2)&&k==78){project(cell(W+7),&mx,&my);right(mx,my);assert(U(1).dest==W+7);}
 if(k>=81&&k<107){clean=1;V a=army(1);camX=a.x;camY=a.z;yaw=1.09f+(time-81)*.035f;zoom=1380;pitch=.34f;}
 if(!(frame%2)&&k==107){assert(U(1).pos==W+7);clean=0;camX=713;camY=167;yaw=3.35f;pitch=.61f;zoom=525;camera();position(0,&mx,&my);left(mx,my);assert(sel==0);position(2,&mx,&my);}
 if(!(frame%2)&&k==131){right(mx,my);assert(U(0).dest==U(2).pos);}
 if(k>=132&&k<158){clean=1;camX=731;camY=179;zoom=1100;pitch=.39f;yaw=1.38f+.012f*(time-132);}
 if(!(frame%2)&&k==158){assert(!U(2).men);clean=0;camX=716;camY=188;yaw=3.4f;pitch=.68f;zoom=530;camera();position(1,&mx,&my);left(mx,my);assert(sel==1);project(plus(cell(gate),V3(0,16,0)),&mx,&my);}
 if(!(frame%2)&&k==173){right(mx,my);assert(U(1).dest==gate);}
 if(!(frame%2)&&k==282){assert(U(1).attacked);nextRound();sel=0;order(0,gate);}
 if(k>=283&&k<350){clean=1;camX=746;camY=233;zoom=910;pitch=.46f;yaw=3.69f-.009f*(time-283);}
 if(k>=350&&k<440){assert(wonCount()==1);clean=1;camX=1360+(time-350);camY=578;zoom=713;pitch=.43f;yaw=1.26f+(time-350)*.008f;}
 if(k>=440){clean=0;camX=751;camY=232;zoom=550;pitch=.6f;yaw=3.76f;mx=my=0;}
 camera();snap(0);for(int t=frame*5/6;t<(frame+1)*5/6;t++)tick();}
}
