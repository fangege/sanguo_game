// Fictional, fully buried passage. No walk graph connects to the surface.
export const deck=1.72,landing=-5,top=-19,spawn=top+2.65
export const level=z=>deck+Math.max(0,landing-z)*.29
export const bend=z=>z<landing?.22*Math.sin((z-landing)*.6):0
export const roof=z=>level(z)+(z<landing?3.23:4.17)
export const lamps=[
 ...[-17.45,-14.16,-10.8,-7.55].map((z,i)=>[bend(z)+(i%2?1:-1)*1.13,z]),
 ...[-1,1].flatMap(s=>[[s*3.83,-4.55],[s*3.94,0],[s*3.83,4.55]])
]
export function clear(x,z){
 const a=Math.abs(x)
 if(z<landing)return Math.abs(x-bend(z))<=.67&&z>=top+.51
 if(lamps.some(([u,v])=>(u-x)**2+(v-z)**2<.43**2))return false
 return a<=3.78&&z<=4.73&&(a>=2.79||Math.abs(z)>=3.7)
}
export function move(pos,dx,dz){
 const n=Math.ceil(Math.hypot(dx,dz)/.06)
 for(let i=0;i<n;i++){
  if(clear(pos.x+dx/n,pos.z))pos.x+=dx/n
  if(clear(pos.x,pos.z+dz/n))pos.z+=dz/n
 }
 pos.y=level(pos.z)
}
export const rings=[[4.12,5.02,0],[4.46,5.48,4.96],[5.21,6.27,4.96],[5.46,6.54,7.85],[6.2,7.22,7.85],[6.47,7.47,10.7],[7.24,8.15,10.7],[7.49,8.43,13.38],[8.26,9.05,13.38],[8.9,9.75,16]]
export function blocked(x,y,z){
 if(y<level(z)+.17||y>roof(z)-.31||z<top+.24)return true
 const a=Math.abs(x),d=Math.abs(z)
 if(z<landing){
  const offset=Math.abs(x-bend(z))
  return offset>1.11||y>roof(z)-.31-.57*offset*offset
 }
 return a>3.99||z>4.91||a<2.63&&d<3.56&&y<2.63
}
export function station(x,z){
 if(z<landing-.01)return ['盗洞',0,0]
 if(Math.abs(z)>3.66&&Math.abs(x)<2.8)return z<0?['北边箱',2,2]:['南边箱',2,4]
 return x>0?['东边箱',2,3]:['西边箱',2,5]
}
