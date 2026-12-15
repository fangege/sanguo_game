// One active encounter pauses both orders. State 1 is a choice, state 2 a report.
typedef struct {int i,p,f,cost,back,chance,before,def,win,lost,hit,fallen,foeFallen,ownMask,foeMask,plan;} Contact;
static Contact battle;
static int adjacent(int p,int q){for(int k=0;k<6;k++)if(adj[p][k]==q)return 1;return 0;}
static int first(int mask){return mask&1?0:mask&2?1:2;}
static int number(int mask){return (mask&1)+((mask>>1)&1)+((mask>>2)&1);}
static const Ch *leader(int i){return officers[i][first(U(i).alive?U(i).alive:starting[i])];}
static unsigned roll(int n){
 unsigned x=game.rng;x^=x<<13;x^=x>>17;x^=x<<5;game.rng=x;return x%n;
}
static int withdrawal(int i,int p){
 int a=U(i).pos,best=-1,score=0;
 for(int k=0;k<6;k++){
  int q=adj[a][k];if(q<0||!costs[a][k]||!LAND(q)||hostile(q)||busy(i,q))continue;
  int dot=(PX(a)-PX(p))*(PX(q)-PX(a))+(PY(a)-PY(p))*(PY(q)-PY(a));
  if(dot>score){score=dot;best=q;}
 }
 return best;
}
static int ready(void){return !U(battle.i).attacked&&U(battle.i).mp>=battle.cost;}
static void contact(int i,int p){
 int f=field(p),d=defense(p),a=U(i).men*(100+9*(number(U(i).alive)-1));
 int power=d*(f>=0?100+9*(number(U(f).alive)-1):siteType(p)==2?142:120);
 battle=(Contact){.i=i,.p=p,.f=f,.before=U(i).men,.def=d,.cost=f>=0?RULE_field:RULE_attack,
 .back=withdrawal(i,p),.chance=clamp(100*a/(a+power),6,96),.ownMask=U(i).alive,.foeMask=f>=0?U(f).alive:1};
 // Pick the least costly stance for heavy resistance, pursue when superior.
 battle.plan=f<0?2:battle.chance>=65?1:0;
 halt(i);sel=i;modal=1;toastTime=0;
}
static int casualty(int mask,int risk){
 if((int)roll(100)>=risk)return 0;
 int pick=roll(number(mask));
 for(int b=1;b<=4;b*=2)if((mask&b)&&pick--==0)return b;
 return 0;
}
static void resolve(void){
 if(modal!=1||!ready())return;
 Contact *c=&battle;int i=c->i,p=c->p,f=c->f,j=SITE(p);
 Unit *a=&U(i);a->mp-=c->cost;a->attacked=1;
 c->win=(int)roll(100)<c->chance;
 int small=10+roll(18),large=37+roll(32);
 if(c->plan==2){small+=4;large-=6;}
 if(c->plan==0){small-=3;large-=9;}
 c->lost=min(a->men-c->win,max(1,(c->win?c->def*small:a->men*large)/100));
 c->hit=c->win?c->def:min(c->def-1,max(0,c->before*small/100));
 c->fallen=casualty(a->alive,c->win?3:23);
 if(c->win&&a->alive==c->fallen)c->fallen=0;
 c->foeFallen=casualty(c->foeMask,c->win?32:3);
 if(!c->win&&c->foeFallen==c->foeMask)c->foeFallen=0;
 a->alive&=~c->fallen;if(!a->alive)c->lost=a->men;
 a->men-=c->lost;game.loss+=c->lost;
 if(f>=0){U(f).alive&=~c->foeFallen;U(f).men-=c->hit;}
 else game.guard[j]-=c->hit;
 if(c->win){a->pos=p;if(f<0){game.side[j]=1;if(siteType(p)==2)a->mp=0;}}
 if(!a->men)sel=U(1-i).men?1-i:-1;
 if(wonCount()==3)game.result=1;
 else if(!U(0).men&&!U(1).men)game.result=-1;
 modal=2;
}
static void choose(int x,int y){
 if(modal==2){if(y>=530&&y<591&&x>=568&&x<792)modal=0;return;}
 if(y<530||y>=591)return;
 int i=battle.i;
 if(x>=324&&x<548){
  modal=0;
  if(battle.back<0){say(L"后路受阻，已停止行军");return;}
  retUnit=i;retFrom=U(i).pos;U(i).pos=battle.back;retTime=30;
  say(L"已撤离接触区域");return;
 }
 if(x>=568&&x<792){
  if(ready())resolve();
  else {U(i).dest=battle.p;modal=0;say(L"下回合再次询问是否交战");}
 }
}
