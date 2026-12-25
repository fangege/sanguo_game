// Periodic packed relief. Shared between WebGL and the Godot material bake.
// R mineral grain, G directional fibres, B interlaced threads, A leather pores.
export function grain(){
 let seed=5222
 const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 const t=Float32Array.from({length:65536},()=>rand()-.5)
 const mix=(a,b,x)=>a+(b-a)*x
 const smooth=x=>x*x*(3-2*x)
 function n(x,y,w,h){
  const u=x*w,v=y*h,i=Math.floor(u),j=Math.floor(v)
  const at=(a,b)=>t[(a&(w-1))+256*(b&(h-1))]
  return mix(mix(at(i,j),at(i+1,j),smooth(u-i)),mix(at(i,j+1),at(i+1,j+1),smooth(u-i)),smooth(v-j))
 }
 const bytes=new Uint8Array(256*256*4)
 const put=(i,f)=>bytes[i]=Math.min(255,Math.max(0,Math.round(127.5+f*255)))
 for(let y=0;y<256;y++)for(let x=0;x<256;x++){
  const i=4*(256*y+x),u=x/256,v=y/256
  const coarse=n(u,v,8,8),dust=rand()-.5,aggregate=n(u,v,32,32)
  const w=v+.033*n(u,v,4,4)+.008*n(u,v,16,8)
  const streak=n(u,w,8,128),band=n(u,w,4,32)
  const pores=n(u,v,64,64),pit=Math.max(0,.085-Math.abs(pores))
  const a=Math.cos(x*Math.PI*.5+.45*aggregate),b=Math.cos(y*Math.PI*.5+.45*coarse)
  const twill=Math.cos((x+y)*Math.PI*.25)
  put(i,.42*coarse+.4*aggregate+.31*pores+.47*dust-1.65*Math.max(0,-.32-pores))
  put(i+1,.82*streak+.59*band+.19*dust+.2*Math.sin(2*Math.PI*(w*34+band*.55)))
  put(i+2,.22*(a+b)+.18*twill*(a-b)+.14*dust+.22*coarse)
  put(i+3,.4*aggregate+.36*pores+.26*dust-3.8*pit+.05)
 }
 return bytes
}
