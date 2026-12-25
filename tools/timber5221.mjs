// Deterministic, directional material maps, not an external art dependency.
// Row 0..15 is neutral for the non-timber islands of the original mesh.
import {deflateSync,crc32} from 'node:zlib'
const W=512,H=256,S=W*H
let state=5221049
function random(){
  state=(Math.imul(1664525,state)+1013904223)>>>0
  return state/4294967296
}
const table=Float32Array.from({length:65536},()=>2*random()-1)
const value=(x,y)=>table[(x&255)+((y&255)<<8)]
const smooth=t=>t*t*(3-2*t)
const lerp=(a,b,f)=>a+f*(b-a)
function noise(x,y){
 const i=Math.floor(x),j=Math.floor(y),u=smooth(x-i),v=smooth(y-j)
 return lerp(lerp(value(i,j),value(i+1,j),u),lerp(value(i,j+1),value(i+1,j+1),u),v)
}
const byte=x=>Math.max(0,Math.min(255,Math.round(x)))
const shade=Buffer.alloc(S,255), surface=Buffer.alloc(S,120), relief=new Float32Array(S)
const knots=[[98,67,13,4],[327,173,17,6],[243,118,11,4],[151,216,16,5],[398,46,11,4],[465,115,13,5]]
for(let y=16;y<H;y++)for(let x=0;x<W;x++){
 const i=x+W*y
 let t=y+3.7*noise(x/119,y/38)+1.25*noise(x/46,y/24)+.47*noise(x/16,y/10)
 let marks=0
 for(const [cx,cy,w,h] of knots){
  const u=(x-cx)/w,v=(y-cy)/h,r=u*u+v*v
  if(r>36)continue
  t-=v*h*.86*Math.exp(-r*.21)
  marks+=Math.exp(-r*2)*73+Math.cos(10*Math.sqrt(r))*Math.exp(-r*.53)*30
 }
 const grain=noise(x/65,t/2.9), bands=noise(x/139,t/9)
 const rings=Math.pow(.5+.5*Math.cos(t*1.48+1.8*grain),6)
 const pores=Math.max(0,noise(x/16,t*1.26)-.42)*noise(x/73,t*.4)
 const splits=Math.max(0,noise(x/52,t*.83)-.57)*235
 const fleck=noise(x/1.6,y*1.21)
 const fiber=noise(x/14,t*1.37)
 const p=grain*21+bands*17+rings*26+fiber*16+fleck*11+marks+splits+pores*55
 shade[i]=byte(211-p)
 surface[i]=Math.min(250,Math.max(219,byte(232+p*.22+fiber*9)))
 relief[i]=p
}
const normals=Buffer.alloc(S*3)
for(let i=0;i<S;i++){
 const x=i%W,y=Math.floor(i/W)
 const a=x&&x<W-1?(relief[i+1]-relief[i-1])*.0028:0
 const b=y>16&&y<H-1?(relief[i+W]-relief[i-W])*.0042:0
 const scale=127/Math.hypot(a,b,1)
 normals[i*3]=byte(128+a*scale);normals[i*3+1]=byte(128-b*scale);normals[i*3+2]=byte(128+scale)
}
function u32(n){const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
function chunk(type,data){
 const content=Buffer.concat([Buffer.from(type),data])
 return Buffer.concat([u32(data.length),content,u32(crc32(content))])
}
function png(pixels,channels){
 const lines=[]
 for(let y=0;y<H;y++)lines.push(Buffer.from([0]),pixels.subarray(y*W*channels,(y+1)*W*channels))
 return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
  chunk('IHDR',Buffer.concat([u32(W),u32(H),Buffer.from([8,channels===1?0:2,0,0,0])])),
  chunk('IDAT',deflateSync(Buffer.concat(lines),{level:9})),chunk('IEND',Buffer.alloc(0))])
}
for(const b of [png(shade,1),png(surface,1),png(normals,3)])process.stdout.write(Buffer.concat([u32(b.length),b]))
