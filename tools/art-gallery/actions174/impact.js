  drops.count=0
  if(ani?.a&&id==='water'&&u>.23&&u<.91){
   const rim=gear.pail.localToWorld(root.position.clone().set(0,-.164,.162))
   const [x,d]=ani.a.p
   for(let i=0;i<30;i++){
    const t=(i/30+u*6)%1,emit=u-.16*t
    if(emit<.23||emit>.75)continue
    const landing=grid(x-.64+1.29*ease(emit,.23,.75),d+.24*Math.sin(emit*18),.14)
    const p=rim.clone().lerp(landing,t)
    p.y+=.082*t*(1-t)*.36
    p.x+=.004*t*Math.sin(i*8)
    p.z+=.005*t*Math.cos(i*3)
    lay(drops,p,.029,.045,.029,i%3?0x6fd5f5:0xe1fdff)
   }
   for(let i=0;i<10&&u>.38;i++){
    const t=(u*6+i*.37)%1
    const p=grid(x-.64+1.29*ease(u,.39,.91)+.21*t*Math.sin(i*8),d+.24*Math.sin((u-.16)*18)+.18*t*Math.cos(i*8),.14+.51*t*(1-t))
    lay(drops,p,.028,.034,.028,0xc0f3ff)
   }
  }else if(ani?.a&&u>=.48&&u<.96){
   const {p,id:k}=ani.a,t=(u-.48)/.48
   const hard=k==='rock',chop=k==='wood',soil=k==='field',gather=W.forage(k)||id==='log'
   const cols=hard?[0x8d9799,0xdde5dd,0xffe1a5]:chop?[0x965732,0xffce87,0xe6af66]:
    soil?[0x704124,0xa17345,0xa7a248]:k==='fish'?[0x99d5ef,0xf3fff9]:[0x75a336,0xd7dc73,0xffdb7d]
   for(let i=0;i<(gather?7:20);i++){
    const a=i*2.4,r=(.17+(i%5)*.096)*t
    const y=(hard?.4:chop?.32:.12)*(1-t)+t*(1-t)*(gather?.67:.75+.22*(i%6))
    const size=(hard?.101:gather?.046:.073)*(1-t*t)
    lay(chips,grid(p[0]+Math.sin(a)*r,p[1]+Math.cos(a)*r,y),size,size*(hard?.88:.39),size*(chop?1.67:.86),cols[i%3],i+8*t,a,4*t)
   }
  }
  flush(drops)
