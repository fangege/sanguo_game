 if(id==='hunt194'){
  const total=W.count194(s),sites=W.scatter(s).sites
  const road=sites.map((p,j)=>{
   if(!p||s.found194?.[j])return null
   const d=W.dist(s.pos,p),a=Math.atan2(p[0]-s.pos[0],s.pos[1]-p[1])
   const heading=['北','东北','东','东南','南','西南','西','西北'][(Math.round(a*4/Math.PI)+8)%8]
   return {d,heading,j}
  }).filter(Boolean).sort((a,b)=>a.d-b.d)
  const next=road.slice(0,3).map(({j,d,heading})=>line(W.relics194[j][2],tip(d<1.38?'按 E 开箱':heading+' · '+(d<14?'近在眼前':d<35?'已在附近':d<100?'一段山路':'路远，备好干粮')))).join('')
  const got=W.relics194.map(([, ,place,title,story],j)=>s.found194?.[j]?line(title+tip(place+' · '+story),tip('第 '+s.found194[j]+' 日')):'').join('')
  show('山野寻珍　'+total+' / 24',row(b('四季物候册',':almanac'),soft('行路',':map'))+
    '<div id="chart194"></div>'+tip('红点是你，金圈是最近的旧物。上北下南，地形仅供辨向。')+
    tip('金光藏旧物，青光有珍材。走近按 E，晶石需用镐。山中雨后多菌，河滩偶见明珠。')+
    head('随身行装')+line('采药囊 · 徒手采集少用 1 分钟',total>=3?'已佩带':'寻得 3 件')+
    line('登山履 · 步行耐力提升四分之一',total>=6?'已穿上':'寻得 6 件')+
    (next?head('附近传闻')+tip('方位从你脚下算起，遇水记得绕行。')+next:say('二十四处山水，皆有足迹。'))+
    (got?head('拾得旧物')+got:''))
  const chart=document.createElement('canvas')
  chart.width=560;chart.height=180;chart.style.cssText='display:block;width:100%;max-width:560px;margin:6px auto;border:1px solid #bf985c;border-radius:8px'
  chart.setAttribute('aria-label','寻珍方位图，红点是自己，金色虚圈是最近旧物的大致方位')
  const g=chart.getContext('2d'),nearest=road[0],anchor=nearest&&sites[nearest.j]
  const radius=Math.max(24,Math.min(600,(nearest?.d||240)*1.25)),scale=74/radius
  const to=(x,z)=>[280+(x-s.pos[0])*scale,90+(z-s.pos[1])*scale]
  g.fillStyle='#efe2c1';g.fillRect(0,0,560,180)
  const shades=['#9bbab2','#e1d7ac','#d4ce9f','#b8c195','#9cac85','#809776']
  for(let u=0;u<560;u+=4)for(let v=0;v<180;v+=4){
   const x=s.pos[0]+(u-280)/scale,d=s.pos[1]+(v-90)/scale
   if(x<2||d<2||x>1150||d>1078)continue
   const h=z.f.base(x,d)
   g.fillStyle=shades[h<=.001?0:h<.2?1:h<.5?2:h<.9?3:h<1.6?4:5]
   g.fillRect(u,v,4,4)
  }
  g.font='bold 14px sans-serif';g.fillStyle='#453c27'
  for(const key of ['town','home','city','school','tomb','temple','office','dock',...Object.keys(hamlet167)]){
   const [u,v]=to(...W.xy(key))
   if(u<5||v<14||u>510||v>175||Math.hypot(u-280,v-90)<19)continue
   if((chart.labels??=[]).some(([x,d])=>Math.abs(u-x)<85&&Math.abs(v-d)<20))continue
   chart.labels.push([u,v]);g.fillRect(u-2,v-2,5,5);g.fillText(name(key),u+6,v+5)
  }
  if(anchor){
   const [u,v]=to(...anchor)
   g.strokeStyle='#8c5021';g.lineWidth=2;g.setLineDash([4,3]);g.beginPath();g.arc(u,v,14,0,Math.PI*2);g.stroke()
   g.fillStyle='#ffcb5066';g.fill();g.setLineDash([])
  }
  g.beginPath();g.arc(280,90,6,0,Math.PI*2);g.fillStyle='#a02d1e';g.fill();g.lineWidth=2;g.strokeStyle='#fff7da';g.stroke()
  g.fillStyle='#30251c';g.fillText('↑ 北',12,22)
  $('paper').querySelector('#chart194').append(chart)
  return true
 }
