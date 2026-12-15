// Minimal Windows x64 host. Simulation and all drawing are in game.c.
typedef unsigned long long WP;
typedef long long LP;
typedef unsigned int D;
extern D GetTickCount(void);
typedef void *Handle;
typedef struct {int x,y,r,b;} Rect;
typedef struct {D size;int width,height;unsigned short planes,bits;D compression,bytes;int xd,yd;D used,important;} Header;
typedef struct {Handle hwnd;D id;WP wp;LP lp;D time;int x,y;D private_;} Msg;
typedef struct {Handle dc;int erase;Rect area;int restore,inc;unsigned char padding[32];} Paint;
typedef struct {D style;LP (*proc)(Handle,D,WP,LP);int extra,more;Handle instance,icon,cursor,color;const Ch *menu,*name;} Class;
_Static_assert(sizeof(Class)==72&&sizeof(Paint)==72&&sizeof(Msg)==48&&sizeof(Header)==40,"x64");
extern Handle GetModuleHandleW(const Ch*);
extern D GetEnvironmentVariableW(const Ch*,Ch*,D);
extern Handle CreateFileW(const Ch*,D,D,void*,D,D,Handle);
extern int ReadFile(Handle,void*,D,D*,void*),WriteFile(Handle,const void*,D,D*,void*),CloseHandle(Handle);
extern void ExitProcess(D);
extern int SetProcessDPIAware(void),GetSystemMetrics(int),MessageBoxW(Handle,const Ch*,const Ch*,D);
extern Handle LoadCursorW(Handle,const Ch*);
extern unsigned short RegisterClassW(const Class*);
extern Handle CreateWindowExW(D,const Ch*,const Ch*,D,int,int,int,int,Handle,Handle,Handle,void*);
extern int ShowWindow(Handle,int),GetMessageW(Msg*,Handle,D,D),TranslateMessage(const Msg*);
extern LP DispatchMessageW(const Msg*),DefWindowProcW(Handle,D,WP,LP);
extern int InvalidateRect(Handle,const Rect*,int),GetClientRect(Handle,Rect*),EndPaint(Handle,Paint*),ScreenToClient(Handle,void*);
extern Handle BeginPaint(Handle,Paint*),SetCapture(Handle);
extern int ReleaseCapture(void);
extern WP SetTimer(Handle,WP,D,void*);
extern void PostQuitMessage(int);
extern int StretchDIBits(Handle,int,int,int,int,int,int,int,int,const void*,const Header*,D,D),SetStretchBltMode(Handle,int);
static Ch savename[512];
static void store(int writing){
 D size=0;
 if(!savename[0]){say(L"存档目录不可用");return;}
 Handle f=CreateFileW(savename,writing?0x40000000u:0x80000000u,1,0,writing?2:3,128,0);
 if(f==(void*)-1){say(writing?L"无法创建存档":L"尚无可读存档");return;}
 State copy;int ok=writing?WriteFile(f,&game,sizeof(game),&size,0):ReadFile(f,&copy,sizeof(copy),&size,0);
 CloseHandle(f);
 if(!ok||size!=sizeof(game)||(!writing&&!valid(&copy))){say(L"存档读写失败");return;}
 if(!writing){game=copy;sel=-1;impact=0;zoom=130;int i=U(0).men?0:1;camX=PX(U(i).pos);camY=PY(U(i).pos);camera();}
 say(writing?L"已保存战局，按 F9 恢复":L"已恢复战局");
}
extern Handle GetDC(Handle),wglCreateContext(Handle);
extern int ChoosePixelFormat(Handle,void*),SetPixelFormat(Handle,int,void*),SwapBuffers(Handle),wglMakeCurrent(Handle,Handle);
static Handle device;
static int dragging,dx,dy,dirty=1;
static LP windowProc(Handle hwnd,D msg,WP key,LP lp){
 if(msg==2){PostQuitMessage(0);return 0;}
 if(msg==20)return 1;
 if(msg==5){cw=max(1,lp&65535);ch=max(1,(lp>>16)&65535);dirty=1;return 0;}
 if(msg==15){
  Paint paint;Handle dc=BeginPaint(hwnd,&paint);
  if(device){render();SwapBuffers(device);}
  EndPaint(hwnd,&paint);return 0;
 }
 if(msg==0x113){
  tick();T+=.04f;InvalidateRect(hwnd,0,0);return 0;
 }
 if((modal||retTime)&&msg==0x100)return 0;
 if(msg==0x215){dragging=0;return 0;}
 if(msg>=0x200&&msg<=0x20a){
  int pt[2]={(short)lp,(short)(lp>>16)};
  if(msg==0x20a)ScreenToClient(hwnd,pt);
  mx=pt[0]*SW/cw;my=pt[1]*SH/ch;
  if(modal||retTime){if(dragging){dragging=0;ReleaseCapture();}if(msg==0x201)left(mx,my);InvalidateRect(hwnd,0,0);return 0;}
  if(msg==0x201)left(mx,my);
  if(msg==0x204)right(mx,my);
  if(msg==0x207){dragging=1;dx=mx;dy=my;SetCapture(hwnd);}
  if(msg==0x208){dragging=0;ReleaseCapture();}
  if(msg==0x200&&dragging){if(key&4){yaw+=(dx-mx)*.006f;pitch+=(dy-my)*.004f;if(pitch<.29f)pitch=.29f;if(pitch>1.53f)pitch=1.53f;}else slide((dx-mx)*100.f/zoom,(dy-my)*100.f/(zoom*st));dx=mx;dy=my;camera();}
  if(msg==0x20a&&!gallery)zoomAt((short)(key>>16)>0?13:-13);
 }else if(msg==0x100){
  if(key!=81&&key!=69&&key!=87&&key!=68&&(lp&(1LL<<30))&&(key<37||key>40))return 0;
  if(key==9){gallery=!gallery;showHelp=0;}
  else if(gallery){gallery=0;}
  else if(key==27){if(showHelp)showHelp=0;else sel=-1;}
  else if(key==112)showHelp=!showHelp;
  else if(key=='R'){
   if(game.result||MessageBoxW(hwnd,L"是否重新出征？未保存的进度会丢失。",L"剑门入蜀",0x124)==6){entropy=GetTickCount()|1;initialize();}
  }else if(!showHelp){
   if(key==116)store(1);
   if(key==120)store(0);
   if(key=='S')cancel();
   if(key==13)nextRound();
   if(key=='G')showGrid=!showGrid;
   if(key==32){zoom=56;camX=MW/2;camY=MH/2;}
   if((key=='1'||key=='2')&&U(key-'1').men){sel=key-'1';camX=PX(U(sel).pos);camY=PY(U(sel).pos);toastTime=0;}
   if(key=='Q')yaw-=.085f;if(key=='E')yaw+=.085f;
   if(key=='W'&&pitch<1.42f)pitch+=.052f;if(key=='D'&&pitch>.31f)pitch-=.052f;
   if(key=='H')clean=!clean;
   if(key=='F'){camX=1410;camY=562;zoom=540;pitch=.55f;yaw=1.19f;}
   if(key==32){pitch=1.53f;yaw=0;zoom=51;}
   if(key=='1'||key=='2'){zoom=590;pitch=.53f;}
   if(key==37)slide(-17,0);if(key==39)slide(17,0);if(key==38)slide(0,-17);if(key==40)slide(0,17);camera();
  }
 }else return DefWindowProcW(hwnd,msg,key,lp);
 dirty=1;InvalidateRect(hwnd,0,0);return 0;
}
void entry(void){
 entropy=GetTickCount()|1;
 SetProcessDPIAware();initialize();Handle instance=GetModuleHandleW(0);
 D n=GetEnvironmentVariableW(L"LOCALAPPDATA",savename,440);
 if(n&&n<440){const Ch *suffix=L"\\SanGuoM21.save";while(*suffix)savename[n++]=*suffix++;savename[n]=0;}else savename[0]=0;
 Class cls={35,windowProc,0,0,instance,0,LoadCursorW(0,(Ch*)32512),0,0,L"ShanheCampaign11"};
 if(!RegisterClassW(&cls)){ExitProcess(1);return;}
 int X=GetSystemMetrics(0),Y=GetSystemMetrics(1);
 int width=min(X-48,(Y-136)*SW/SH+16),height=(width-16)*SH/SW+39;
 Handle hwnd=CreateWindowExW(0,cls.name,L"三国乱世    ·    剑门入蜀     M2.1",0x00cf0000,(X-width)/2,(Y-height)/2-18,width,height,0,0,instance,0);
 if(!hwnd){ExitProcess(2);return;}
 unsigned char fmt[40]={40,0,1,0,37,0,0,0,0,32};fmt[23]=24;
 device=GetDC(hwnd);int k=ChoosePixelFormat(device,fmt);
 if(!k||!SetPixelFormat(device,k,fmt)||!wglMakeCurrent(device,wglCreateContext(device))){MessageBoxW(hwnd,L"OpenGL 初始化失败",L"三国乱世",16);ExitProcess(3);return;}
 setup();ShowWindow(hwnd,5);SetTimer(hwnd,1,40,0);
 Msg m;while(GetMessageW(&m,0,0,0)>0){TranslateMessage(&m);DispatchMessageW(&m);}
 ExitProcess(0);
}
