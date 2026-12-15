// M2 - fixed-step campaign. No platform calls in the simulation or renderer.
typedef unsigned short Ch;
typedef unsigned int Color;
#include "data.h"
#define PX(i) cells[i][0]
#define PY(i) cells[i][1]
#define SITE(i) cells[i][3]
#define LAND(i) cells[i][2]
#define INF 99999
#define WHITE 0xfff3d4
#define GOLD 0xffd375
#define INK 0x102a2a
#define MUTED 0xbdd3bf
#define BLUE 0x1f5484
#define RED 0xa83424
typedef struct {int pos,men,mp,attacked,dest,wait,stop;} Unit;
typedef struct {int magic,round,result,loss; Unit u[4];int guard[SITES],side[SITES];} State;
static State game;
#define U(i) game.u[i]
static int gallery,opponent=-1,sel,mx,my,zoom,camX,camY,age,toastTime,impact,impactAt,showGrid,showHelp;
static Ch message[180],tmp[240];
static int min(int a,int b){return a<b?a:b;}
static int max(int a,int b){return a>b?a:b;}
static int clamp(int a,int low,int high){return max(low,min(high,a));}
static int absn(int a){return a<0?-a:a;}
static int sq(int a){return a*a;}
static int len(const Ch *p){int n=0;while(p[n])n++;return n;}
static void add(Ch *s,const Ch *p){int i=len(s);while(*p&&i<168)s[i++]=*p++;s[i]=0;}
static void num(Ch *s,int n){Ch t[18];int i=0;do{t[i++]=48+n%10;n/=10;}while(n);while(i){Ch l[2]={t[--i],0};add(s,l);}}
static void say(const Ch *s){message[0]=0;add(message,s);toastTime=115;}
static int siteType(int p){int j=SITE(p);return j<0?0:bases[j][1];}
static int field(int p){for(int i=2;i<4;i++)if(U(i).men&&U(i).pos==p)return i;return -1;}
static int hostile(int p){return field(p)>=0||(SITE(p)>=0&&game.side[SITE(p)]!=1);}
static int defense(int p){int f=field(p);return f>=0?U(f).men:SITE(p)>=0?game.guard[SITE(p)]:0;}
static int damage(int i,int p){int pct=field(p)>=0?RULE_power:siteType(p)==2?RULE_gatePower:RULE_siegePower;return min(defense(p),max(1,U(i).men*pct/100));}
static int loss(int i,int p){return min(U(i).men,(defense(p)*RULE_attrition+99)/100);}
static int charge(int p,int k){
 int n=adj[p][k];if(n<0||!costs[p][k])return INF;
 if(field(n)>=0)return RULE_field;
 if(hostile(n))return RULE_attack;
 return siteType(n)==2?RULE_gate:costs[p][k];
}
static int busy(int i,int p){return SITE(p)<0&&U(1-i).men&&U(1-i).pos==p;}
static int dist[COUNT],prev[COUNT],visited[COUNT],path[COUNT],steps[COUNT];
static int route(int i,int target){
 if(target<0||target>=COUNT||!LAND(target)||!U(i).men||busy(i,target))return -1;
 int start=U(i).pos;if(start==target)return 0;
 for(int j=0;j<COUNT;j++){dist[j]=INF;visited[j]=0;}
 dist[start]=0;
 for(;;){
  int p=-1,low=INF;
  for(int j=0;j<COUNT;j++)if(!visited[j]&&dist[j]<low){low=dist[j];p=j;}
  if(p<0)return -1;
  if(p==target)break;
  visited[p]=1;if(hostile(p))continue;
  for(int k=0;k<6;k++){
   int n=adj[p][k],cost=charge(p,k);if(cost>=INF||(busy(i,p)&&hostile(n)))continue;
   if(dist[p]+cost<dist[n]){dist[n]=dist[p]+cost;prev[n]=p;}
  }
 }
 int n=0;for(int p=target;p!=start;p=prev[p])n++;
 for(int p=target,k=n-1;p!=start;p=prev[p],k--){path[k]=p;steps[k]=dist[p]-dist[prev[p]];}
 return n;
}
static int wonCount(void){int n=0;for(int i=0;i<3;i++)n+=game.side[goals[i]]==1;return n;}
static void resetGame(void){
 game=(State){.magic=0x4d313132,.round=1};
 for(int i=0;i<4;i++)U(i)=(Unit){troops[i][0],troops[i][1],troops[i][2],0,-1,0,0};
 for(int j=0;j<SITES;j++){game.guard[j]=bases[j][3];game.side[j]=bases[j][2];}
 zoom=462;camX=659;camY=160;gallery=0;opponent=-1;sel=-1;impact=0;showGrid=showHelp=0;
 say(L"左键选中蓝色军队，右键点敌军、城关或地面");
}
static void halt(int i){U(i).dest=-1;U(i).wait=U(i).stop=0;}
static int canPay(int i,int n){
 if(n<1)return 0;
 int k=(n>1&&busy(i,path[0]))?1:0;
 return U(i).mp>=steps[0]+(k?steps[1]:0)&&!(hostile(path[k])&&U(i).attacked);
}
static void order(int i,int p){
 if(game.result||showHelp)return;
 if(i<0||!U(i).men){say(L"先左键选择一支蓝色军队");return;}
 int n=route(i,p);
 if(n<0){
  say(p>=0&&busy(i,p)?L"此处已有友军驻扎":p>=0&&!LAND(p)?L"此地不可通行，陆军无法穿越水域、密林或山脉":L"道路被阻断，先攻下沿途的敌军或据点");return;
 }
 if(!n){halt(i);say(L"已停止行军");return;}
 U(i).dest=p;U(i).stop=0;U(i).wait=0;
 if(!canPay(i,n)){say(L"命令已保留，下回合自动继续。按 S 可取消");return;}
 say(generals[i]);add(message,hostile(p)?L" 进攻 ":L" 行军 ");
 if(field(p)>=0)add(message,generals[field(p)]);else if(SITE(p)>=0)add(message,names[SITE(p)]);else add(message,types[cells[p][4]]);
 add(message,L"    ");num(message,dist[p]);add(message,L" MP");
}
static void fight(int i,int p){
 Unit *a=&U(i);int j=SITE(p),f=field(p),hit=damage(i,p),dead=loss(i,p);
 int *def=f>=0?&U(f).men:&game.guard[j];
 *def-=hit;a->men-=dead;game.loss+=dead;a->attacked=1;
 int win=*def==0&&a->men>0;
 if(win){a->pos=p;if(f<0){game.side[j]=1;if(siteType(p)==2)a->mp=0;}}
 impactAt=p;impact=26;opponent=f;halt(i);
 say(generals[i]);add(message,win?(f>=0?L" 击退 ":L" 攻占 "):L" 交战 ");
 add(message,f>=0?generals[f]:names[j]);add(message,L"    我方损失 ");num(message,dead);
 add(message,L"    敌军余 ");num(message,*def);
 if(!a->men&&sel==i)sel=U(1-i).men?1-i:-1;
 if(wonCount()==3)game.result=1;
 else if(!U(0).men&&!U(1).men)game.result=-1;
}
static void advance(int i){
 Unit *a=&U(i);if(!a->men||a->dest<0||game.result)return;
 int n=route(i,a->dest);
 if(n<=0){halt(i);return;}
 if(!canPay(i,n)){a->wait=0;return;}
 int p=path[0];a->mp-=steps[0];a->wait=0;
 if(hostile(p)){fight(i,p);return;}
 a->pos=p;
 if(busy(i,p)&&n>1){a->pos=p=path[1];a->mp-=steps[1];}
 if(p==a->dest||a->stop)halt(i);
}
static void tick(void){
 if(showHelp||game.result||gallery)return;
 age++;if(toastTime)toastTime--;if(impact)impact--;
 for(int i=0;i<2;i++)if(U(i).dest>=0&&U(i).men){
  int n=route(i,U(i).dest);
  if(n<=0){halt(i);continue;}
  if(canPay(i,n)&&++U(i).wait>=43)advance(i);
 }
}
static void nextRound(void){
 if(game.result||showHelp)return;
 for(int i=0;i<2;i++)if(U(i).wait>0||(U(i).men&&busy(i,U(i).pos))){say(L"部队正在移动，等候抵达或按 S 停军");return;}
 if(game.round>=LAST){game.result=-1;return;}
 game.round++;
 for(int j=0;j<SITES;j++)if(game.side[j]!=1&&game.guard[j]){
  if(game.guard[j]<bases[j][3])game.guard[j]=min(bases[j][3],game.guard[j]+RULE_recover);
  else if(j==goals[2])game.guard[j]+=RULE_reinforce;
 }
 for(int i=0;i<2;i++){
  Unit *a=&U(i);if(a->men&&siteType(a->pos)==1&&a->mp==troops[i][2])a->men=min(troops[i][1],a->men+RULE_rest);
  a->mp=troops[i][2];a->attacked=0;
 }
 say(L"移动点与进攻次数已恢复，未完成的命令自动继续");
}
static int valid(State *s){
 if(s->magic!=0x4d313132||s->round<1||s->round>LAST||s->result< -1||s->result>1)return 0;
 for(int i=0;i<4;i++){
  Unit a=s->u[i];
  if(a.pos<0||a.pos>=COUNT||!LAND(a.pos)||a.men<0||a.men>troops[i][1]||a.mp<0||a.mp>troops[i][2]||a.dest< -1||a.dest>=COUNT||a.wait<0||a.wait>42)return 0;
 }
 for(int j=0;j<SITES;j++)if(s->guard[j]<0||s->guard[j]>100000||s->side[j]<0||s->side[j]>3)return 0;
 return 1;
}
#define SW 1360
#define SH 820
#define TOP 60
#define BOT 662
extern const Color mapPixels[],soldiers[];
extern const unsigned char letters[];
static Color pix[SW*SH];
static int glyphIndex[65536];
static Color blend(Color a,Color b,int t){
 unsigned u=256-t;
 return ((((a&0xff00ff)*u+(b&0xff00ff)*t)>>8)&0xff00ff)|((((a&0xff00)*u+(b&0xff00)*t)>>8)&0xff00);
}
static void put(int x,int y,Color c,int t){if((unsigned)x<SW&&(unsigned)y<SH)pix[y*SW+x]=blend(pix[y*SW+x],c,t);}
static void box(int x,int y,int w,int h,Color c,int t){
 for(int j=max(y,0);j<min(y+h,SH);j++)for(int i=max(x,0);i<min(x+w,SW);i++)put(i,j,c,t);
}
static void ring(int x,int y,int r,int ry,int width,Color c){
 for(int j=-ry;j<=ry;j++)for(int i=-r;i<=r;i++){
 int d=sq(i)*sq(ry)+sq(j)*sq(r);
 if(d<=sq(r)*sq(ry)&&d>=sq(r-width)*sq(ry))put(x+i,y+j,c,250);}
}
static void line(int x,int y,int a,int b,Color col,int t){
 int n=max(absn(a-x),absn(b-y));if(n>0)for(int j=0;j<=n;j++)box(x+j*(a-x)/n,y+j*(b-y)/n,2,2,col,t);
}
static int width(const Ch *s,int h){int n=0;while(*s)n+=*s++<128?h*57/100:h;return n;}
static void label(int x,int y,const Ch *s,int h,Color col){
 for(;*s;s++){
 int k=glyphIndex[*s],dx=*s<128?h*57/100:h,off=(k/32)*32768+(k%32)*32;
 for(int j=0;j<h;j++)for(int i=0;i<h;i++){
 int a=letters[off+((j*32+16)/h)*1024+(i*32+16)/h];if(a)put(x+i-(h-dx)/2,y+j,col,a);}
 x+=dx;}
}
static void center(int x,int y,const Ch *s,int h,Color c){label(x-width(s,h)/2,y,s,h,c);}
#include "space.h"
static void left(int x,int y){
 if(gallery){gallery=0;return;}
 if(showHelp){showHelp=0;return;}
 if(!clean&&y<TOP&&x>890&&x<1040){gallery=1;return;}
 if(game.result)return;
 if(!clean&&y>=BOT&&x>1188){nextRound();return;}
 int i=unitAt(x,y);if(!clean&&y>=BOT&&x<648)i=x<324?0:1;
 if(i>=0&&i<2&&U(i).men){sel=i;toastTime=0;return;}
 if(i<0&&y>TOP&&y<BOT)sel=-1;
}
static void right(int x,int y){if(gallery)return;int p=cellAt(x,y);if(p>=0)order(sel,p);}
static void cancel(void){
 if(sel<0)return;
 if(busy(sel,U(sel).pos)){U(sel).stop=1;return;}
 halt(sel);say(L"已取消军令");
}
#include "art.h"
#include "models.h"

#include "world.h"

static void overlay(void){
 int p=cellAt(mx,my);
 if(!clean){
 for(int j=0;j<SITES;j++){
 int a,b;project(plus(cell(bases[j][0]),V3(0,16,0)),&a,&b);
 if(a<0||a>=SW||b<TOP||b>=BOT)continue;
 box(a-37,b-14,74,28,game.side[j]==1?BLUE:game.side[j]==2?RED:INK,256);
 rim(a-37,b-14,74,28,BRASS);center(a,b-12,names[j],19,WHITE);}
 for(int i=0;i<4;i++)if(U(i).men){
 int a,b;position(i,&a,&b);b-=clamp(zoom*15/100,22,220)+10;
 if(a<0||a>=SW||b<TOP||b>=BOT)continue;
 box(a-51,b-13,102,27,i<2?BLUE:RED,256);rim(a-51,b-13,102,27,i==sel?GOLD:BRASS);
 tmp[0]=0;add(tmp,generals[i]);add(tmp,L" ");num(tmp,U(i).men);center(a,b-11,tmp,18,WHITE);}
 hud(p);}
 if(gallery){roster();return;}
 if(game.result||showHelp){
 box(0,0,SW,SH,0x071817,133);box(330,196,700,412,GOLD,256);box(332,198,696,408,INK,256);
 if(game.result){
 center(680,264,game.result>0?L"蜀道已通 · 大捷":L"入蜀未竟",39,GOLD);
 tmp[0]=0;add(tmp,L"第 ");num(tmp,game.round);add(tmp,L" 回合   已占 ");num(tmp,wonCount());add(tmp,L" / 3   累计损失 ");num(tmp,game.loss);
 center(680,367,tmp,24,WHITE);center(680,485,L"按 R 重新出征",21,MUTED);}
 else{
 center(680,228,L"入蜀军令",31,GOLD);
 center(680,292,L"七回合内夺取剑门关、梓潼和成都。",22,WHITE);
 center(680,338,L"左键选队，右键移动或进攻。王平与吴懿是独立野战队。",20,WHITE);
 center(680,379,L"每轮限攻一次，野战 20 MP，攻城或攻关 30 MP。",20,WHITE);
 center(680,419,L"夺关后停军。跨回合自动续行，按 S 停止，按回车结束回合。",19,WHITE);
 center(680,461,L"方向键移图，空格查看全图，F5 存档，F9 读档，R 重开。",19,WHITE);
 center(680,540,L"Q E 旋转    W D 俯仰    H 隐藏界面    Esc 返回",20,GOLD);}
 }
}
static void render(void){
 camera();scene(clean?-1:cellAt(mx,my));
 if(clean&&!showHelp&&!gallery&&!game.result)return;
 for(int i=0;i<SW*SH;i++)pix[i]=0;
 overlay();
 for(int i=0;i<SW*SH;i++){
 Color k=pix[i];if(k)pix[i]=0xff000000|(k>>16)|((k&255)<<16)|(k&65280);}
 glEnable(3553);tex(2,SW,SH,6408,pix);
 for(int i=0;i<6;i++){
 int x=i==1||i==2||i==4,y=i==2||i>=4;
 buf[count++]=(Pt){2*x-1,1-2*y,0,1,1,1,1,1,x,y};}
 flush();glDisable(3553);
}
static void initialize(void){
 for(int i=0;glyphs[i];i++)glyphIndex[glyphs[i]]=i;
 clean=0;for(int j=0;j<4;j++)facing[j]=V3(0,0,0);resetGame();yaw=3.44f;pitch=.59f;camera();
}
#ifndef TEST
#include "win.h"
#else
#include <assert.h>
#include <stdio.h>
#include "demo.h"
#endif
