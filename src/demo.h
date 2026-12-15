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
 setup();entropy=1043;initialize();camera();int x,y;
 assert(valid(&game)&&number(U(0).alive)==3&&number(U(1).alive)==2&&number(U(3).alive)==1);
 int start=U(0).pos,enemy=U(2).pos,gate=bases[goals[0]][0];
 position(0,&x,&y);left(x,y);assert(sel==0);
 position(2,&x,&y);right(x,y);assert(modal==1&&battle.p==enemy);
 int back=battle.back;assert(back>=0&&LAND(back)&&!adjacent(back,enemy));
 left(925,550);nextRound();tick();right(0,0);assert(modal==1&&game.round==1&&U(0).mp==100&&U(0).pos==start);
 left(410,550);assert(!modal&&retTime&&U(0).pos==back);
 for(int k=0;k<35;k++)tick();
 order(0,start);for(int k=0;k<60;k++)tick();
 assert(modal==1&&battle.p==enemy&&U(0).pos==start);
 left(682,560);assert(modal==2&&battle.win&&battle.foeFallen==1&&!U(2).men&&U(0).pos==enemy&&valid(&game));
 int mp=U(0).mp;tick();assert(U(0).mp==mp);left(682,560);assert(!modal);
 order(0,gate);assert(modal==1&&!ready());left(682,560);assert(!modal&&U(0).dest==gate);nextRound();tick();
 assert(modal==1&&ready()&&battle.p==gate);left(682,560);assert(modal==2&&wonCount()==1&&valid(&game));
 int defeats=0,deaths=0;
 for(int seed=1;seed<=500;seed++){
  initialize();game.rng=seed;order(0,enemy);resolve();
  assert(modal==2&&valid(&game)&&battle.before==6200);
  assert(U(0).men+battle.lost==battle.before&&U(2).men+battle.hit==battle.def);
  if(!battle.win){defeats++;assert(U(0).pos==start&&U(2).men>0);}
  if(battle.fallen){deaths++;assert(!(U(0).alive&battle.fallen));}
 }
 assert(defeats&&deaths);
 fprintf(stderr,"PASS retreat, adjacency, disabled manual, city, next turn, 500 battles (%d defeats, %d own casualties among commanders)\n",defeats,deaths);
 // Verify the full campaign can still be won with the encounter layer.
 int success=0;
 for(int seed=1;seed<=120&&!success;seed++){
  initialize();game.rng=seed;
  for(int turn=1;turn<=LAST&&!game.result;turn++){
   for(int team=0;team<2&&!game.result;team++){
    if(!U(team).men||U(team).attacked)continue;
    int dest=U(2).men?enemy:U(3).men&&wonCount()>=2?U(3).pos:bases[goals[wonCount()]][0];
    order(team,dest);
    for(int t=0;t<850&&!modal&&U(team).dest>=0;t++)tick();
    if(modal==1){choose(681,550);if(modal==2)choose(681,550);}
    if(!modal)halt(team);
    assert(valid(&game));
   }
   if(!game.result)nextRound();
  }
  if(game.result==1){success=seed;fprintf(stderr,"Campaign PASS seed %d round %d\n",seed,game.round);}
 }
 assert(success);
 initialize();toastTime=0;sel=0;mx=0;my=0;snap("out/view.raw");
 camX=732;camY=148;zoom=1470;yaw=-.48f;pitch=.35f;clean=1;snap("out/close.raw");
 initialize();sel=0;order(0,enemy);snap("out/encounter.raw");resolve();snap("out/report.raw");
 if(argc<2)return 0;
 initialize();toastTime=0;mx=my=0;sel=0;
 for(int k=0;k<630;k++){
  T=k/30.f;
  if(k<90){clean=1;camX=732;camY=148;zoom=1490-k*3;yaw=-.33f+.008f*k;pitch=.36f;}
  if(k==90){initialize();toastTime=0;position(0,&mx,&my);left(mx,my);}
  if(k==111){position(2,&mx,&my);right(mx,my);}
  if(k==138){mx=434;my=556;}
  if(k==176){left(mx,my);assert(retTime);mx=my=0;}
  if(k==222){order(0,start);}
  if(k==286){assert(modal==1);mx=680;my=558;}
  if(k==320){left(mx,my);assert(modal==2&&battle.win);}
  if(k==409){left(mx,my);nextRound();mx=my=0;}
  if(k==435){project(plus(cell(gate),V3(0,16,0)),&mx,&my);right(mx,my);assert(modal==1&&battle.p==gate);}
  if(k==467){mx=680;my=555;}
  if(k==496){left(mx,my);assert(modal==2&&wonCount()==1);}
  if(k==578){left(mx,my);mx=my=0;camX=741;camY=249;zoom=828;pitch=.52f;yaw=3.7f;}
  camera();snap(0);if(k%6!=0)tick();
 }
}
