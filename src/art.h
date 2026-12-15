// M1.2 renderer. Atlas dimensions and origins are defined by tools/make.cjs.
extern const Color portraits[];
#define BRASS 0xb79057
#define SLATE 0x111d24
#define DARK 0x0c171c
static Color sample(const Color *s,int stride,int u,int v){
 return blend(blend(s[0],s[1],u),blend(s[stride],s[stride+1],u),v);
}
static void portrait(int i,int x,int y,int n){
 for(int j=0;j<n;j++)for(int k=0;k<n;k++){
 int u=(2*k+1)*159*256/n,v=(2*j+1)*159*256/n;
 pix[(y+j)*SW+x+k]=sample(portraits+i*320+(v>>8)*1280+(u>>8),1280,u&255,v&255);
 }}
static void shade(int x,int y,int w,int h,Color top,Color bot){
 for(int j=0;j<h;j++)box(x,y+j,w,1,blend(top,bot,j*255/h),256);
}
static void rim(int x,int y,int w,int h,Color c){
 box(x,y,w,1,c,256);box(x,y+h-1,w,1,c,256);box(x,y,1,h,c,256);box(x+w-1,y,1,h,c,256);
}
static void frameGold(int x,int y,int w,int h,Color c){
 rim(x,y,w,h,c);rim(x+3,y+3,w-6,h-6,blend(c,SLATE,130));
 for(int a=-1;a<=1;a+=2)for(int b=-1;b<=1;b+=2){
 int l=a<0?x:x+w-1,t=b<0?y:y+h-1;
 box(l-(a>0?11:0),t-(b>0?1:0),12,2,c,256);box(l-(a>0?1:0),t-(b>0?11:0),2,12,c,256);
 box(l-a*5-1,t-b*5-1,3,3,c,256);}
}
static void roster(void){
 box(0,0,SW,SH,0x090f13,195);
 shade(32,116,1296,565,0x192a31,0x0c161c);frameGold(32,116,1296,565,BRASS);
 center(680,143,L"蜀 道 风 云    ·    出 阵 武 将",33,GOLD);
 for(int i=0;i<4;i++){
 int x=60+315*i;
 portrait(i,x,210,292);frameGold(x-4,206,300,300,BRASS);
 shade(x,502,292,46,i<2?0x244569:0x702e22,SLATE);
 center(x+146,507,generals[i],30,WHITE);
 if(!(U(i).alive&1))center(x+145,350,L"阵亡",32,0xff9475);
 tmp[0]=0;add(tmp,i<2?L"魏军    ":L"蜀军    ");num(tmp,U(i).men);add(tmp,L" 兵");
 center(x+146,562,tmp,20,GOLD);
 tmp[0]=0;for(int k=0;k<3;k++)if(U(i).alive&(1<<k)){add(tmp,officers[i][k]);add(tmp,L" ");}
 center(x+146,595,tmp,min(18,286/max(1,len(tmp))),WHITE);}
 center(680,626,L"Tab  或单击返回战场",19,MUTED);
}
static void hud(int p){
 shade(0,0,SW,TOP,0x29343a,0x0f191f);box(0,TOP-3,SW,2,BRASS,256);
 box(24,10,38,38,0x982e25,256);rim(26,12,34,34,GOLD);
 center(43,11,L"戰",30,WHITE);label(78,9,L"三国乱世",34,GOLD);label(239,16,L"剑门入蜀",22,WHITE);
 tmp[0]=0;add(tmp,L"第 ");num(tmp,game.round);add(tmp,L" / ");num(tmp,LAST);add(tmp,L" 回合");
 label(370,16,tmp,21,WHITE);
 for(int j=0;j<3;j++){
 int k=goals[j];int x=523+113*j;
 shade(x,13,96,32,game.side[k]==1?BLUE:0x73352a,SLATE);rim(x,13,96,32,BRASS);
 center(x+48,16,names[k],21,WHITE);if(j<2)label(x+97,19,L"·",21,GOLD);}
 label(914,17,L"武将录  Tab",19,GOLD);label(1050,17,L"F1 帮助     F5 存档     F9 读档",18,MUTED);
 shade(0,BOT,SW,SH-BOT,0x213039,DARK);box(0,BOT,SW,2,BRASS,256);
 for(int i=0;i<2;i++){
 int x=14+317*i,b=BOT+13;
 shade(x,b,308,132,i==sel?0x32485b:0x1f303c,0x0a1119);
 frameGold(x,b,308,132,i==sel?GOLD:0x79664c);
 if(U(i).alive&1)portrait(i,x+6,b+6,120);else center(x+65,b+43,U(i).men?leader(i):L"败退",27,GOLD);
 int l=x+140;
 tmp[0]=0;
 for(int k=0;k<3;k++)if(U(i).alive&(1<<k)){if(tmp[0])add(tmp,L" ");add(tmp,officers[i][k]);}
 label(l,b+12,U(i).men?tmp:L"部队溃散",min(24,154/max(1,len(tmp))),WHITE);
 tmp[0]=0;num(tmp,U(i).men);add(tmp,L" 兵");label(l,b+50,tmp,20,GOLD);
 tmp[0]=0;num(tmp,U(i).mp);add(tmp,L"/");num(tmp,troops[i][2]);add(tmp,L" MP");
 label(l,b+81,tmp,16,WHITE);label(l+99,b+81,U(i).men?(U(i).attacked?L"已攻":U(i).dest>=0?L"行军":L"待命"):L"败退",16,MUTED);
 box(l,b+108,150,6,0x303d4c,256);box(l,b+108,150*U(i).mp/troops[i][2],6,0x76c6d9,256);}
 int f=p<0?-1:field(p),j=p<0?-1:SITE(p),l=666;
 int face=f>=0&&(U(f).alive&1)?f:-1;
 if(face>=0){
 portrait(face,l,BOT+21,116);frameGold(l-4,BOT+17,124,124,BRASS);l+=135;}
 if(p>=0){
 tmp[0]=0;add(tmp,f>=0?leader(f):j>=0?names[j]:types[cells[p][4]]);
 if(hostile(p)){add(tmp,L"    敌军 ");num(tmp,defense(p));}
 label(l,BOT+18,tmp,24,GOLD);
 if(sel>=0&&p!=U(sel).pos){
 int n=route(sel,p);tmp[0]=0;
 if(n>0){add(tmp,hostile(p)?L"右键接敌    ":L"右键移动    ");num(tmp,dist[p]);add(tmp,L" MP");
 if(dist[p]>U(sel).mp||(hostile(p)&&U(sel).attacked))add(tmp,L"    跨回合");}
 else add(tmp,L"无法通行");
 label(l,BOT+58,tmp,20,WHITE);
 if(n>0&&hostile(p)){
 label(l,BOT+96,L"接近后选择撤退或自动战斗",18,MUTED);}
 else label(l,BOT+99,L"S 停军    G 网格    空格全图",17,MUTED);
 }else label(l,BOT+67,sel<0?L"左键选中蓝色军队，右键下令":L"移动鼠标查看路线和敌情",19,WHITE);
 }else{
 label(l,BOT+19,L"汉中出征    ·    七回合夺取三城关",21,GOLD);
 label(l,BOT+63,L"左键选队    右键移动或进攻",20,WHITE);
 label(l,BOT+103,L"中键拖图    滚轮缩放    空格全图",17,MUTED);}
 shade(1192,BOT+38,151,81,0x994332,0x521f19);frameGold(1192,BOT+38,151,81,BRASS);
 center(1267,BOT+50,L"结束回合",23,WHITE);center(1267,BOT+83,L"ENTER",16,GOLD);
 if(toastTime&&!game.result){
 int w=width(message,20)+44;box((SW-w)/2,BOT-50,w,38,DARK,223);rim((SW-w)/2,BOT-50,w,38,BRASS);center(SW/2,BOT-43,message,20,WHITE);}
}
