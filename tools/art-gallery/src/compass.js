import {byways} from './byways.js'
import {ridgeways} from './ridgeways.js'
import {banks} from './county.js'
import {lanes} from './villages.js'
import {gates,dist} from './walk.js'
import {sites,east,west} from './life.js'
import {eras} from './linxiang.js'
export function compass(ui,geo,district){
 const chart=document.createElement('canvas')
 chart.width=chart.height=240;chart.className='local-map';chart.setAttribute('aria-label','附近街巷，北向上')
 ui.append(chart)
 const c=chart.getContext('2d')
 const region=document.createElement('canvas')
 region.width=region.height=320
 const paper=region.getContext('2d')
 let center
 function atlas([x,z]){
  center=[x,z]
  const tile=paper.createImageData(80,80)
  for(let i=0;i<6400;i++){
   const h=geo.base(Math.min(1152,x+(i%80-40)*.61),Math.min(1080,z+(Math.floor(i/80)-40)*.61))
   tile.data.set(h<0?[42,118,134,255]:h>1?[72,94,67,255]:[61,83,70,255],i*4)
  }
  const background=document.createElement('canvas')
  background.width=background.height=80;background.getContext('2d').putImageData(tile,0,0)
  paper.drawImage(background,0,0,320,320)
  paper.save();paper.translate(160,160);paper.scale(320/48.8,320/48.8);paper.translate(-x,-z)
  function path(ps,color,w){
   paper.beginPath();paper.moveTo(ps[0][0],ps[0][1])
   for(const p of ps.slice(1))paper.lineTo(p[0],p[1])
   paper.strokeStyle=color;paper.lineWidth=w;paper.stroke()
  }
  for(const [a,b,u,v,r] of district.streets)path([[a,b],[u,v]],'#c5b98d',r*1.6)
  for(const arr of [geo.hill,...ridgeways,...geo.trip.roads,...geo.trip.piers])path(arr,'#ffe0a2',.53)
  for(const ps of byways)path(ps,'#ecc587',.37)
  for(const ps of lanes)path(ps,'#e6c690',.65)
  const ring=eras[0].ring
  path([...ring,ring[0]],'#262e27',.93)
  paper.setLineDash([1.13,.77]);path([east,west],'#a2e3e3',.31);path(banks,'#a2e3e3',.31)
  for(const g of gates){paper.fillStyle='#ffdc86';paper.fillRect(g.p[0]-.58,g.p[1]-.58,1.16,1.16)}
  paper.restore()
 }
 return (focus,angle,poses,marker)=>{
  const [x,z]=focus,k=320/48.8
  if(!center||dist(focus,center)>5.6)atlas(focus)
  c.drawImage(region,k*(center[0]-x)-40,k*(center[1]-z)-40)
  c.fillStyle='#fae1ac'
  for(const a of poses)if(!a.inside&&dist(a.p,focus)<17){
   c.beginPath();c.arc(120+k*(a.p[0]-x),120+k*(a.p[1]-z),2.6,0,Math.PI*2);c.fill()
  }
  c.textAlign='center';c.font='bold 20px serif';c.lineWidth=5;c.strokeStyle='#243628'
  const tags=[]
  for(const [n,p] of [...sites.slice(0,16),...sites.slice(25)]){
   const d=dist(focus,p)
   if(d<3||d>13||tags.some(q=>dist(q,p)<8))continue
   const a=120+k*(p[0]-x),b=120+k*(p[1]-z)
   c.strokeText(n,a,b);c.fillText(n,a,b);tags.push(p)
  }
  if(marker){
   const {point,steps}=marker
   c.save();c.lineWidth=4;c.lineCap='round'
   for(const {a,b,boat} of steps){
    if(Math.min(a[0],b[0])>x+20||Math.max(a[0],b[0])<x-20||Math.min(a[1],b[1])>z+20||Math.max(a[1],b[1])<z-20)continue
    c.strokeStyle=boat?'#9ae8ff':'#fe7149';c.setLineDash(boat?[6,5]:[])
    c.beginPath();c.moveTo(120+k*(a[0]-x),120+k*(a[1]-z));c.lineTo(120+k*(b[0]-x),120+k*(b[1]-z));c.stroke()
   }
   c.restore()
   marker=point
   const f=Math.min(k,102/Math.max(.01,dist(marker,focus)))
   const a=120+f*(marker[0]-x),b=120+f*(marker[1]-z)
   if(!steps.length){c.strokeStyle='#ffdc87';c.lineWidth=3;c.setLineDash([6,5]);c.beginPath();c.moveTo(120,120);c.lineTo(a,b);c.stroke();c.setLineDash([])}
   c.save();c.translate(a,b);c.rotate(Math.PI/4);c.fillStyle='#be3926';c.fillRect(-7,-7,14,14);c.strokeRect(-7,-7,14,14);c.restore()
   c.fillStyle='#fae1ac';c.strokeStyle='#243628'
  }
  c.fillText('北',120,25)
  c.save();c.translate(120,120);c.rotate(-angle);c.beginPath()
  c.moveTo(0,-17);c.lineTo(11,11);c.lineTo(0,6);c.lineTo(-11,11);c.closePath()
  c.stroke();c.fillStyle='#ffad64';c.fill();c.restore()
 }
}
