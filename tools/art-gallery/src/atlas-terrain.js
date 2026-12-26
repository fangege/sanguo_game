// Rasterise the actual terraced walk surface once. No external tile server,
// second coordinate table or camera-dependent ray casts are required.
import {stepX,stepZ} from './walk.js'
export const extent=[416,406,520,301]
export function relief(g,scale=3){
 const [x0,z0,w,h]=extent,W=w*scale,H=h*scale
 const p=g.attributes.position,ix=g.index.array
 const X=new Float32Array(p.count),Z=new Float32Array(p.count)
 for(let i=0;i<p.count;i++){
  X[i]=(p.getX(i)/stepX+576-x0)*scale-.5
  Z[i]=(p.getZ(i)/stepZ+540-z0)*scale-.5
 }
 const a=new Float32Array(W*H).fill(-1)
 for(let k=0;k<ix.length;k+=3){
  const i=ix[k],j=ix[k+1],l=ix[k+2]
  const x=X[i],z=Z[i],top=Math.max(0,Math.ceil(Math.min(z,Z[j],Z[l]))),bottom=Math.min(H-1,Math.floor(Math.max(z,Z[j],Z[l])))
  const left=Math.max(0,Math.ceil(Math.min(x,X[j],X[l]))),right=Math.min(W-1,Math.floor(Math.max(x,X[j],X[l])))
  if(left>right||top>bottom)continue
  const dx=X[j]-x,dz=Z[j]-z,u=X[l]-x,v=Z[l]-z,det=dx*v-dz*u
  if(!det)continue
  const y=p.getY(i),b=p.getY(j)-y,c=p.getY(l)-y
  for(let t=top;t<=bottom;t++)for(let r=left;r<=right;r++){
   const m=((r-x)*v-(t-z)*u)/det,n=(dx*(t-z)-dz*(r-x))/det
   if(m>=-1e-5&&n>=-1e-5&&m+n<=1.00001)a[t*W+r]=y+m*b+n*c
  }
 }
 return {W,H,a}
}
export function terrain(g){
 const {W,H,a}=relief(g),canvas=document.createElement('canvas')
 canvas.width=W;canvas.height=H
 const ctx=canvas.getContext('2d'),im=ctx.createImageData(W,H),out=im.data
 let seed=1873
 for(let i=0;i<a.length;i++){
  const y=a[i],west=a[i-1]??y,north=a[i-W]??y
  seed=(Math.imul(seed,1664525)+1013904223)>>>0
  let r,b,t,d=(seed/4294967296-.5)*12
  if(y<=0){
   const f=Math.min(1,-y*12)
   r=109-f*48;t=173-f*38;b=168-f*27
   if(north>0||west>0||a[i+W]>0||a[i+1]>0)d+=44
  }else{
   const f=Math.min(1,Math.sqrt(y*.57)),q=Math.max(0,Math.min(1,(y-1.6)*.3))
   r=246-f*116-q*61;t=228-f*58-q*45;b=184-f*55-q*27
   d+=Math.max(-29,Math.min(30,(west+north-2*y)*455))
   if(Math.floor(y*4)!==Math.floor(north*4)||Math.floor(y*4)!==Math.floor(west*4))d-=15
  }
  out[4*i]=r+d;out[4*i+1]=t+d;out[4*i+2]=b+d;out[4*i+3]=255
 }
 ctx.putImageData(im,0,0)
 return canvas
}
