// Coordinates in survey cells. Paths terminate on the landward side of each dock.
export const banks=[[819.55,555.12],[833.2,555.12]]
export const market=[683,572]
export const deliveries=[[806,555],[795,555],[773,562],[747,561],[727,567],[705,569],market,[663,578],[648,581],[632,581],[616,587],[608.34,590.02]]
export const roads=[
 deliveries,
 [[742,454],[742,462],[742,478],[739,491],[739,506.3],[752,506.3],[762,513],[773,542],[773,562]],
 [[752,506.3],[725,511],[716,517],[706,529],[694,536],[686,544],[663,578]],
 [[619,618],[616,605],[616,587]],
 [[619,618],[619,625],[627,632],[619,649],[608,657],[608,665]],
 [[619,618],[631,618],[645,613],[656,612],[666,615],[677,620],[694,622],[709,620],[724,624],[734,624],[744,624],[758,642],[765,662],[775,662]],
 [[734,624],[745,599],[727,567]],
 [[775,662],[787,664],[795,670],[802,674],[814,677],[825,676],[833,677],[840,679],[848,683],[856,685],[870,684],[877,685],[886,687],[896,692],[909,694],[919,694]],
 [banks[1],[837,550],[843,546],[843,538]],
 [banks[1],[849,556],[850,569],[860,569]],
 [[458,519],[468,519],[482,526],[494,535],[503,537.3]],
 [[503,537.3],[492,546],[477,565],[467,583],[472,604],[479,604]],
 [[484,628],[486,649],[481,664],[481,678],[491,678]],
 [[479,627.05],[484,628]],
 [[491,678],[501,678],[503,677]]
]
export const byBank=([x,z])=>banks.findIndex(([u,v])=>Math.hypot(u-x,v-z)<1.56)
export function sailing(t,side,stop){
 const first=360+side*15,leave=first+30*Math.max(0,Math.ceil((t-first)/30))
 if(!stop&&leave<=1065)return {river:true,side,leave,land:leave+10}
}
export function skiff(t,stop){
 const f=stop||t<355||t>=1075?0:(t-360+30)%30
 const q=Math.min(1,f/10,Math.max(0,(25-f)/10))
 return [822.73+7.13*q,555.12,.001]
}
export function trestle(base){
 const a=base(742,462)+.002,b=base(742,478)+.002
 return Array.from({length:65},(_,i)=>[742,462+i/4,a+(b-a)*i/64+.018*Math.sin(Math.PI*i/64)])
}
export const shipments=[
 {name:'东屯渡',route:deliveries.slice(0,7),cargo:'稻谷',n:6,begin:780,end:864},
 {name:'高桥',route:[[734,624],[745,599],[727,567],[705,569],market],cargo:'青菜',n:4,begin:802,end:882},
 {name:'广济桥',route:[...roads[3],[608.34,590.02]],cargo:'茶叶',n:3,begin:794,end:844}
]
// Render and sample the exact same planks, including both shore ramps.
export function bridges(base){
 return [trestle(base),...[[599,360,381],[599,241,257]].map(([x,start,end])=>{
  const a=base(x,start)+.002,b=base(x,end)+.002,n=4*(end-start)
  return Array.from({length:n+1},(_,i)=>{
   const f=i/n,z=start+i/4
   return [x,z,Math.max(base(x,z)+.002,a+(b-a)*f+.045*Math.sin(Math.PI*f))]
  })
 })]
}
