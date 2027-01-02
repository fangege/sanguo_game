function goal196(){
 const i=W.step196(s),e=s.estate196
 return ['庄园 · '+W.titles196[i],['回竹溪见娘','回家翻父亲的旧账','跟娘挑一盘好谷','到沈家田庄查契','在沈家查兑粮簿','去新桥路口找周婶','丰年米行 · 核对木牌','家仓备木料 2、石料 1','回家分谷，安排口粮','往钱箱存够 60 文','回家与娘对账','向沈家账房问价','收一格自种的庄稼','家仓扩至 48 格','木料 3、石料 1',!e.pig?'买头猪仔 · 45 文':e.feeds===5?'猪贩上门 · 可以出栏':(e.last===s.day?'明天再喂':'喂猪')+' · '+e.feeds+'/5','沈家赎田 · '+Math.min(s.cash,300)+'/300 文','收获沈家西南的西田','带新契回家见娘','庄园篇已完成 · 翻账回顾'][i]]
}
function go196(west){
 const p=west?W.west196:[W.pen196[0],W.pen196[1]+1.08],base=west?'manor':'home'
 if(W.dist(s.pos,p)>25)return walk(base)
 if(W.dist(s.pos,p)<.64)return west?close():panel('estate196')
 const path=routes.plan(s,'wild',p)
 if(!path||W.dist(path.at(1).p,p)>.72)return note('先走到大路上再试')
 cancelWalk();trip=me().path=path;path.hidden195=west?'西田':'猪圈';me().travel=0;goalKey='';close()
}
function journal196(){
 const i=W.step196(s),e=s.estate196,m=W.mill196,home=near('home'),atPen=home||W.byPen196(s)
 const act=(t,k)=>hot(t,'estate196 '+k),go=k=>b('去'+name(k),':walk-'+k)
 const local=(k,...buttons)=>row(...(near(k)?buttons:[go(k)]))
 const farm=()=>row(hot('选种与农事',':farm189'),b('去家田',':walk-field'),e.west?b('前往西田',':west196'):'')
 const need=(logs,rock,fee)=>tip('家仓木料 '+st('log')+'/'+logs+(rock?'　石料 '+st('rock')+'/'+rock:'')+(fee?'　随身 '+s.cash+'/'+fee+' 文':'')+'　从布包把材料放入家仓')+row(b('布包与家仓',':bag'),go('log'),rock?go('rock'):'')
 const pigs=()=>{
  const text=!e.pig?'猪圈空着，乡邻愿送猪仔上门。':e.feeds===5?'猪贩已到，愿出 125 文。':(e.last===s.day?'今日已喂，明天再来。':'每天喂一份，漏喂只暂停生长。')+'　已喂 '+e.feeds+' / 5 天'
  const foods=W.fodder196.filter(k=>st(k)+num(k)>0)
  return tip(text+'　累计出栏 '+e.sales+' 头')+
   (!atPen?row(go('home')):!e.pig?row(act('买猪仔 · 45 文','pig')):e.feeds===5?row(act('出栏 · 收 125 文','sell')):e.last!==s.day?
    (foods.length?row(...foods.map(k=>act('喂'+W.items[k][0]+' × 1 · '+(st(k)?'家仓':'布包'),'feed_'+k))):tip('家仓或布包里备蔬菜、作物或大米。可到米行买冬菜。')):'')+
   row(soft('到圈旁',':pen196'),soft('去米行',':to192 '+m.i),home?soft('回屋歇息',':home'):'')
 }
 const checkCrop=west=>{
  const beds=west?s.farm.slice(36):s.farm.slice(0,36),live=beds.filter(c=>c.crop&&!c.dead),ripe=live.filter(W.ready189).length
  const days=live.length?Math.min(...live.map(c=>c.days-c.age)):0
  return tip((west?'西田共 12 格，水缸在田西北角。娘只照料家旁三块。':'娘每天最多浇家旁三块地。')+
   '已种 '+live.length+' 格，'+(ripe?'可收 '+ripe+' 格，靠近按 E 收取。':days?'最快还要 '+days+' 个浇过水的夜晚。':'用锄翻地，从农事册拿当季种子，靠近按 E 播种。'))+farm()
 }
 const page=[
  ()=>local('home',hot('进屋见娘',':home')),
  ()=>say('娘说，你爹卖田后，每年仍有一斗谷送进门。可他走的那年，账上写了「已领」，家里却没收到。')+local('home',hot('翻开父亲旧账','chest')),
  ()=>say('「卖田的银钱早结清了。这谷是沈家给娘的工钱。来，帮娘挑一盘能下地的。」')+local('home',act('轻飘的空壳','thin'),act('带霉斑的谷','mould'),act('沉实饱满的谷','full')),
  ()=>say('「每年春天，沈家都请娘去选种。你拿半页旧契去问问，工钱究竟是谁领的？」')+local('manor',hot('核对田界','deed')),
  ()=>say('契背露出「乙十」和半枚米斗印。账房把兑粮簿翻到秋收那天，朱印旁挨着两枚手印。')+local('manor',act('对照工钱与代领人','book')),
  ()=>say('周婶先领自家的工钱，又替娘领了一斗谷。车夫说，她在新桥路口给你留了话。')+local('road',act('取周婶的回帖和存根','stub')),
  ()=>say('「那夜雨大，你爹怕谷受潮，托我送去丰年米行。」契背与存根合起来是乙十七。娘记得，袋口系着双结。')+
   tip('东屯渡 · 丰年米行　08:00 至 18:00　先腾一格家仓，收父亲订的木料。')+
   (W.counter192(s)!==m?row(hot('去丰年米行',':to192 '+m.i)):!W.open192(s,m)?row(b('等到开市',':wait')):row(act('甲十七 · 双结三斗','three'),act('乙十九 · 单结寄米','single'),act('乙十七 · 双结一斗','double'))),
  ()=>say('「你爹多付了两文，偏要搁上层。他怕返潮。」父亲订的木料已入仓，先把漏雨的瓦缝补好。')+local('home',hot('补屋顶 · 一小时','repair'))+need(2,1),
  ()=>say('娘把接雨的盆拿去洗菜，又拿来两个空布袋。「一个放米，一个留种，你来分。」')+tip('米行送入家仓。现有口粮 '+W.rice(s)+' 份，早稻留到夏季下种。')+local('home',act('碾米 6 份','rice'),act('米、种各 3 份','half'),act('留种 6 份','seed')),
  ()=>say('「先留点应急的钱。往后再有一场雨，咱们也不用卖田了。」')+tip('钱箱 '+s.savings+' / 60 文　存够即可，仍归你用。卖收成、山货或领工都算。')+local('home',hot('存入差额 '+(60-s.savings)+' 文','coins in '+(60-s.savings)),b('打开钱箱',':vault'))+row(go('manor'),go('town')),
  ()=>say('旧账上，卖田那天只有两笔支出。一笔换了米，一笔给你做赴考的盘缠。娘把笔递了过来。')+local('home',act('在新账本上写下自己的名字','sign')),
  ()=>say('「今日，娘的谷已取回。明日，去问西田。」带着旧契，请沈家账房开个价。')+local('manor',act('商量买回西田','ask')),
  ()=>say('「三百文，还是你爹当年卖田的价。什么时候来都行。」娘说，先把家里的田种好。')+checkCrop(false),
  ()=>say('第一茬庄稼收下来了。娘把粮袋垒到床脚，笑着让你赶紧收拾西厢。')+local('home',hot('扩至 48 格 · 120 文','extend'),b('取存款',':vault'))+need(6,0,120),
  ()=>say('「菜吃不完，还能养头猪。西墙外头背风，就搭在那里吧。」')+local('home',act('搭圈 · 一小时','pen'))+need(3,1),
  ()=>pigs(),
  ()=>say('娘把卖猪的钱和庄稼钱放在一处。「去吧，到了沈家，记得把新契看仔细。」')+tip('赎价 300 文　随身 '+s.cash+' 文　钱箱 '+s.savings+' 文')+local('manor',hot('核对新契',':confirm196'))+row(home?b('去钱箱取钱',':vault'):go('home'),go('town')),
  ()=>say('东到沈家西院，西到东屯渡集。田界一寸没变，新契上写的是你的名字。种下第一垄，收成后回家。')+checkCrop(true),
  ()=>say('西田收了第一茬。娘在家里等你，带新契回去，和她一起把这笔账结清。')+local('home',act('把田契交给娘','close')),
  ()=>say('娘把新契放在旧契上头。「往年从这块田回来，手上只有一斗谷。今年，你想留多少种？」')+tip('庄园篇已完成。收粮单上，太平街的卖价高出一截。娘让你下回进城时去看看。')+farm()
 ]
 const extra=i!==15&&e.pen?head('西墙猪圈')+pigs():''
 const trail=['旧账','选种','田契','兑粮','存根','木牌','修屋','分谷','存钱','落笔','问价','收成','扩仓','搭圈','出栏','赎田','西田收成','归家']
 const flags=[s.read,e.sieve,s.deed,e.book,e.stub,e.ticket,s.roof,e.grain,e.saved,e.signed,e.asked,e.picked,s.size>=48,e.pen,e.sales,e.west,e.westPick,e.closed]
 show(W.titles196[i],'<section class="estate196"><div class="milestones">'+trail.map((n,j)=>'<span class="'+(flags[j]?'done':j+1===i?'current':'')+'">'+n+'</span>').join('')+'</div>'+
  page[i]()+head('自家庄园　·　'+(e.west?'四':'三')+'块地')+tip('家仓 '+W.slots(s.store)+' / '+s.size+' 格　钱箱 '+s.savings+' 文　'+(s.roof?'屋已修好':'屋顶漏雨')+(e.asked&&!e.west?'　西田赎价 300 文':''))+
  row(b('家书与支线',':book'),b('行路',':map'),b('布包',':bag'),b('农事',':farm189'),home?soft('回屋',':home'):'')+extra+'</section>',
  '庄园主线　／　'+(i<=10?'一斗谷':'旧田新主')+'　·　'+flags.filter(Boolean).length+' / 18　'+W.time(s.t)+'　'+money())
}
