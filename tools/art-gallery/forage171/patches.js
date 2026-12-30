 // Keep indices 0 and 1 at the original orchard and roadside for old saves.
 const plots={
  fruit:[[935.48,580.4],[936.52,580.4],
   [916.2,586.06],[896.9,578.32],[875.9,569.68],[853.38,560.94],
   [930.7,579.9],[906.05,588.35],[859.2,575.8],[845.5,545.8],
   [800.7,561.4],[465.7,627.9]],
  wild:[[913.48,590.4],[914.52,590.4],
   [918.35,587.94],[902.8,582.62],[881.5,574.4],[864.3,567.77],[847.91,559.53],
   [926.43,592.1],[930.5,575.64],[915.3,577.7],[907.1,590.8],
   [866.12,572.7],[839.4,546.07],[809.27,563.3],[462.1,630.12],[454.04,620.21]]
 }
 const forage=k=>k==='fruit'||k==='wild'
 function nearby(s,k,reach=32){
  if(!forage(k))return []
  const list=[]
  plots[k].forEach((p,j)=>{
   if(!spent(s,k,j)&&zone(p[0])===zone(s.pos[0])&&dist(s.pos,p)<=reach)list.push(p)
  })
  return list.sort((a,b)=>dist(s.pos,a)-dist(s.pos,b))
 }
 const tradeGoods=['wood','rock','fruit','wild','fish','log']
 function saleQty(s,k){
  const keep=s.lock&&['rice','wood','veg'].includes(k)?Math.max(0,(k==='wood'?2:4)-count(s.store,k)):0
  return Math.max(0,count(s.bag,k)-keep)
 }
 function quote(s,keys=tradeGoods){return keys.reduce((v,k)=>v+saleQty(s,k)*price(s,k),0)}
 function yieldLabel(s,id){
  const amount=nodes[id][3]
  return items[id][0]+' × '+amount+' · '+price(s,id)*amount+' 文'
 }
