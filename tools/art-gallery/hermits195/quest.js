 // Each tale has an outdoor host, a deserted home, and a rock shelter.
 // Progress is independent of inventory and the 24 wilderness chests.
 const tales195=[
  {name:'一盏归灯',base:'home',area:'竹溪西南',who:'采药人 · 陆翁',hut:'篱下药庐',cave:'滴泉洞',sites:[[906.5,593.7],[897,602],[888,604.6]],
   request:'我那徒弟进山救人去了，临走把药方藏在滴泉洞。药庐的案头，留着他认路的歌诀。',paper:'半页药笺',phrase:'松梢先听雨，泉底再生烟，月出药炉前。',runes:'松泉月',keepsake:'止血方',ending:'这字还是写得那么挤。他知道纸贵。这一方，就留给过路人吧。',reward:'识菌诀 · 每次采菌多得 1 份',loot:'herb',tone:0x42d4bc},
  {name:'石中有声',base:'school',area:'岳麓书院外',who:'斫琴人 · 沈叟',hut:'断弦居',cave:'回音窟',sites:[[474.6,617.9],[471.2,645.3],[437.4,653]],
   request:'当年山雨冲断了琴桥，我把琴谱封在石窟里。去旧居找找，那张琴腹上还刻着前三个音。',paper:'桐木残谱',phrase:'月照空山，松风入弦，泉声收尾。',runes:'月松泉',keepsake:'清溪谱',ending:'一张旧谱，也值得走这么远。来，听这一段山间的流水。',reward:'听泉法 · 睡满 5 小时即可恢复全部精力',loot:'crystal194',tone:0x98b9fa},
  {name:'窑火余温',base:'tomb',area:'马王堆南坡',who:'守窑人 · 贺伯',hut:'废窑工舍',cave:'藏砂岩',sites:[[747.6,519.9],[732,522],[723.4,512.4]],
   request:'师父怕洪水，连夜把釉样送进了山洞。工舍的灶台旁，有他留下的开窑记号。',paper:'旧窑签',phrase:'泉水和泥，月下晾坯，松柴烧窑。',runes:'泉月松',keepsake:'青釉样片',ending:'原来是这一抹青。我总记得那晚开窑时，天也刚好亮了。',reward:'辨矿术 · 开采青晶石多得 1 份',loot:'zhi194',tone:0xff9e4b}
 ]
 const site195=(s,i,j)=>dist(s.pos,tales195[i].sites[j])<1.38
 const state195=(s,i)=>s.tales195?.[i]||{}
 const done195=(s,i)=>!!state195(s,i).paid
 const bonus195=(s,k)=>Number((flora[k]?.fungi&&done195(s,0))||(k==='crystal194'&&done195(s,2))||false)
 function valid195(s){
  if(!('tales195' in s))return true
  const obj=v=>v&&typeof v==='object'&&!Array.isArray(v)
  return obj(s.tales195)&&Object.entries(s.tales195).every(([i,v])=>/^[012]$/.test(i)&&obj(v)&&
   Object.entries(v).every(([a,b])=>['met','paper','seal','paid','shelf','vein'].includes(a)&&b===true)&&
   (!v.paid||v.seal&&v.met)&&(!v.seal||v.paper))
 }
 function act195(s,key){
  const [id,kind,answer]=String(key).split('/'),i=Number(id),q=tales195[i]
  check(q&&Number.isInteger(i),'此处没有传闻')
  const j=kind==='talk'?0:kind==='paper'||kind==='shelf'?1:2
  check(site195(s,i,j),'请先走到'+[q.who,q.hut,q.cave][j])
  const h=((s.tales195??={})[i]??={})
  if(kind==='talk'){
   if(h.paid)return q.ending
   h.met=true
   if(!h.seal)return h.paper?'依照旧记，去'+q.cave+'看看。':q.request
   h.paid=true;s.cash+=60
   return q.name+' · '+q.reward
  }
  check(!h[kind],'这处已查看过了')
  if(kind==='paper'){h.paper=true;return q.paper+' · '+q.phrase}
  if(kind==='seal'){
   check(h.paper,'石锁有三道刻痕，先去'+q.hut+'寻找暗记。')
   check(answer===q.runes,'石锁纹丝不动。再读一遍旧记。')
   h.seal=true
   return '找回'+q.keepsake+'，交给'+q.who
  }
  check(kind==='shelf'||kind==='vein','找不到此物')
  const item=kind==='shelf'?'rice':q.loot,n=kind==='shelf'?2:1
  give(s.bag,item,n,items[item][4]?s.day+items[item][4]-1:0)
  h[kind]=true
  return '寻得'+items[item][0]+' × '+n
 }
