// Interpretive access deck. The burial itself remains sealed in the reconstruction.
export const deck=1.72,landing=-5,run=27,top=landing-run
export const level=z=>deck+(16-deck)*Math.max(0,Math.min(1,(landing-z)/run))
export function clear(x,z){
 const a=Math.abs(x)
 if(z<landing)return a<=1.05&&z>=top-3.5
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
 if(y>16.26)return false
 const a=Math.abs(x),d=Math.abs(z)
 if(y<level(z)+.22||a<2.63&&d<3.56&&y<2.65)return true
 if(z<landing&&a<1.33)return false
 for(let j=1;j<rings.length;j+=2){
  const [w,b,h]=rings[j-1],[u,v,k]=rings[j]
  if(y<=k+.16){
   const t=(y-.16-h)/(k-h)
   return a>w+t*(u-w)-.19||d>b+t*(v-b)-.19
  }
 }
 return false
}
export function station(x,z){
 if(z<landing-.01)return ['北侧墓道',0,0]
 if(Math.abs(z)>3.66&&Math.abs(x)<2.8)return z<0?['北边箱',2,2]:['南边箱',2,4]
 return x>0?['东边箱',2,3]:['西边箱',2,5]
}
