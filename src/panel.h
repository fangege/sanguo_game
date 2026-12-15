static void listNames(int i,int mask){
 tmp[0]=0;
 if(i<0){add(tmp,captains[SITE(battle.p)]);return;}
 for(int k=0;k<3;k++)if(mask&(1<<k)){if(tmp[0])add(tmp,L"  ");add(tmp,officers[i][k]);}
}
static void actionButton(int x,const Ch *title,Color color,int enabled){
 int hot=enabled&&mx>=x&&mx<x+224&&my>=530&&my<591;
 shade(x,530,224,61,hot?blend(color,WHITE,47):color,blend(color,DARK,152));
 frameGold(x,530,224,61,enabled?hot?GOLD:BRASS:0x506068);
 center(x+112,544,title,24,enabled?WHITE:0x899393);
}
static void panel(void){
 Contact c=battle;
 shade(282,159,796,466,0x203642,0x0a151c);frameGold(282,159,796,466,BRASS);
 center(680,183,modal==1?(c.f>=0?L"两 军 相 遇":L"兵 临 城 下"):c.win?L"战 报    ·    大 捷":L"战 报    ·    失 利",32,GOLD);
 for(int side=0;side<2;side++){
 int x=324+side*380,i=side?c.f:c.i,mask=side?c.foeMask:c.ownMask,dead=side?c.foeFallen:c.fallen;
 int total=side?c.def:c.before,lost=side?c.hit:c.lost;
 shade(x,245,332,190,side?0x592b24:0x1c4264,SLATE);rim(x,245,332,190,side?0xac6343:0x5087a4);
 if(i>=0&&(mask&1))portrait(i,x+12,258,86);
 else center(x+55,278,i<0?(siteType(c.p)==2?L"关":L"城"):L"将",40,GOLD);
 frameGold(x+10,256,90,90,BRASS);
 label(x+115,259,i<0?names[SITE(c.p)]:side?L"敌方部队":L"我方部队",20,WHITE);
 listNames(i,mask);label(x+115,294,tmp,min(22,205/max(1,len(tmp))),GOLD);
 tmp[0]=0;add(tmp,L"兵力  ");num(tmp,total);
 if(modal==2){add(tmp,L"  →  ");num(tmp,total-lost);}
 label(x+15,355,tmp,20,WHITE);
 if(modal==1){
  label(x+15,395,i<0?L"据险防守":side?L"野外驻军":L"等待军令",18,MUTED);
 }else{
  tmp[0]=0;add(tmp,L"损失 ");num(tmp,lost);add(tmp,L"    阵亡  ");
  add(tmp,!dead?L"无":i<0?captains[SITE(c.p)]:officers[i][first(dead)]);
  label(x+15,395,tmp,18,dead?0xffb188:MUTED);
 }}
 center(680,319,L"对",21,GOLD);
 if(modal==1){
 tmp[0]=0;add(tmp,L"预计胜率  ");num(tmp,c.chance);add(tmp,L"%      交战消耗  ");num(tmp,c.cost);add(tmp,L" MP");
 center(680,450,tmp,21,WHITE);
 center(680,489,!ready()?L"本回合无法进攻，可撤退或等到下一回合":c.back<0?L"后路受阻，撤退将取消进攻并原地停军":L"撤退将后退一格。自动战斗中主将可能阵亡。",17,MUTED);
 actionButton(324,L"撤退",0x284e62,1);actionButton(568,ready()?L"自动战斗":L"下回合再战",0x9a3b26,1);
 actionButton(812,L"手动战斗",0x334047,0);
 }else{
 center(680,459,c.win?(c.f<0?L"已占领据点":L"敌军溃散，已进驻战场"):U(c.i).men?L"进攻受挫，部队留守原地":L"我方部队已溃散",21,WHITE);
 center(680,493,c.plan==2?L"我军稳步攻城    ·    损失包含溃散兵员":c.plan?L"我军乘势突击    ·    损失包含溃散兵员":L"我军谨慎接战    ·    损失包含溃散兵员",16,MUTED);
 actionButton(568,L"返回地图",0x28516b,1);
 }
}
