import {buildRooms} from './lodgings.js'
import {bridges} from './county.js'
import {villages} from './villages.js'
// Place houses before decorating their courtyards. The door positions come
// from the actual mesh bounds in walk.js. Preserve the original farm IDs.
export function farmsteads({trade,base,box,draw,grove,markTree}){
 buildRooms({trade,base,box})
 grove([[674.4,570.4,1.58],[679.97,568,1.34],[686.16,568.9,1.72],[692.3,569.8,1.56],[675.4,566.05,1.26],[682,565.85,1.6],[690,566.3,1.42],[691.8,574.15,1.24],[675.1,574.09,1.77]])
 for(let k=0;k<6;k++)trade(104,675.6+k*2.7,566.92,0,.62)
 trade(103,675.35,571.25,0,.42);trade(93,678.48,570.98,.17,.41)
 trade(98,681.74,570.69,-.27,.45);trade(97,684.84,570.79,.07,.45)
 trade(100,685.84,570.54,-.48,.46);trade(110,687.25,570.85,-.56,.38)
 trade(107,690.34,570.94,1.57,.41);trade(73,686.28,574.24,2.95,.43)
 for(let k=0;k<3;k++)trade(115,685.23+.82*k,574.84,0,.35)

 for(const [x,z,id,yaw] of [[594.7,277.6,38,.14],[597,277.1,39,-.07],[601.5,277,38,.06],[603.8,277.5,39,-.18],[601.8,234,77,-.21],[596.5,234,74,.12]])trade(id,x,z,yaw,.35)
 trade(103,596,281,.36,.38);trade(97,602,281,.14,.4);trade(104,601,237,.25,.35)
 grove([[594,281.6,1.28],[604,282,1.34],[595.4,237,1.38],[602.6,237.8,1.41]])
 for(const deck of bridges(base))for(const [j,[x,z,y]] of deck.entries()){
  box(x,z,y-.005,1.32,.12,.246,j%3?0x885738:0x9e7048)
  for(const a of [-.61,.61]){
   box(x+a,z,y+.029,.055,.067,.256,0x603824)
   if(j%4===0)box(x+a,z,y-.083,.097,2.96,.11,0x593623)
  }
 }
 trade(73,681.11,573.84,.12,.43);trade(98,681.85,573.21,0,.4)
 trade(110,680.06,574.98,-.53,.39);trade(107,684.34,573.18,-.34,.4)
 trade(80,609.48,588.18,.2,.39);trade(109,610.1,588.69,.2,.4)
 for(const v of villages){
  const put=(n,x,z,a=0,s=.35,y)=>trade(n,v.x+x,v.z+z,a,s,y)
  const trees=ps=>grove(ps.map(([x,z,r])=>[x+v.x,z+v.z,r]))
  const half=Math.PI*.5
  for(const [x,z,id,yaw] of v.homes)put(id,x,z,yaw)
  if(v.name==='东屯渡'){
   for(let j=0;j<3;j++)for(let k=0;k<3;k++)put(28,-7.42+j*2.23,1.98+k*1.52,Math.PI*(j%2))
   for(let j=0;j<3;j++)for(let k=0;k<3;k++)put(29,4.04+j*1.57,2.14+k*1.22)
   for(let j=0;j<3;j++){put(33,2.39,1.76+1.8*j,half);put(32,-7.59+j*1.81,.96)}
   put(34,2.46,2.21);put(59,2.39,4.29,0,.33)
   put(42,8.35,-2.12,-.17);put(35,7.44,-1);put(35,8.32,-.81)
   put(36,-.14,-3.29);put(37,-5.58,3.4,.33)
   put(56,10.48,-.98,1.13)
   // Bank and floating raft stay on their respective sides of the waterline.
   put(60,14.18,.12,-half,.35,.006);trade(60,832.13,555.12,half,.35,.006);trade(82,834.77,553.51,-half)
   trees([[-8.37,-2.43],[-4.65,-4.76],[1,-5.06],[4.56,-2.75,1.7],[8.6,2.52],[10.61,4.28]])
  }else if(v.name==='鸭子铺'){
   put(46,-8.32,.9,half,.41);put(16,3.99,-1.62);put(17,1.22,-1.46);put(27,-5.02,1.74,.35)
   put(45,-.93,-1.63);put(43,8.03,-3.23,-.25);put(47,7.91,1.21,.2)
   for(let k=0;k<3;k++){
    for(let i=0;i<4;i++)put(30,-6.83+1.47*i,2.72+k*1.13)
    for(let i=0;i<3;i++)put(30,2.78+1.46*i,1.87+k*1.17)
    put(44,-1.58,k*1.28+2.03,half);put(31,6.85,k*1.38+2,half)
   }
   put(72,-3.81,-.86,-1);put(69,1.46,1.17);put(69,1.13,.91)
   trees([[-7.57,-3.93],[-4.56,-4.39],[-.47,-3.75,1.73],[4.55,-4.78],[8.1,3.48],[-8.26,3.29]])
  }else if(v.shed){
   const f=v.flip
   put(v.shed,5.72*f,3.54,-.22*f,.43)
   put(v.produce,4.22*f,2.22,.13*f,.41)
   put(103,7.65*f,.96);put(89,2.32*f,1.56)
   put(83,-1.92*f,-1.24);put(107,-7.68*f,-.84)
   put(106,8.52,-.72);put(104,-2.17*f,4.54,Math.PI/2)
   for(let j=0;j<3;j++)for(let k=0;k<2;k++)
    put(v.plot,-f*(2.84+j*2.28),2.48+k*1.78,.045*(j-1))
   trees([[-8.23,-3.52],[-4.3,-4.47],[.1,-4.8],[4.63,-3.92],[8.46,-3.28],[7.98*f,4.93],[-7.69*f,4.93]])
  }else{
   put(45,-2.78,-.9);put(47,4.8,2.48,-.5);put(44,3.21,2.01,-.35)
   for(let j=0;j<3;j++){put(31,-4.54+j*1.37,2.08,.06);put(30,-4.55+j*1.46,3.46);put(44,-4.61+j*1.21,4.22)}
   for(let i=0;i<8;i++)box(v.x+2.36,v.z+1.87+.136*(i%4),base(v.x+2.36,v.z+2)+.007+.011*Math.floor(i/4),1.26,.136,.13,i%2?0x9a6d41:0x684425,.053)
   for(const [u,w,r] of [[-5.88,-1.48,1],[-3.25,-3.95,.8],[.8,-2.64,1.18],[4.02,-4.03,.86],[-5.85,3.83,.78],[2.34,4.28,.9]]){
    const x=v.x+u,z=v.z+w,y=base(x,z)
    markTree(x,z,y,r,5,true)
    box(x,z,y+.093*r,.14,2.23*r,.14,0x68452d)
    for(let i=0;i<5;i++){
     const a=(.98-i*.134)*r
     draw('Leaves',x,z,y+(.124+i*.048)*r,a,r*.91,a,2*i,[0x214633,0x275437,0x316445,0x3f7546,0x537e42][i])
    }
   }
   trees([[-6.19,-3.51],[-2.94,-4.16],[5.72,4.23],[4.3,-3.94]])
  }
 }
 // The old pond remains the source of the irrigation water at Ehu.
 for(const [x,z,a] of [[923.8,697.52,.84],[924.4,697.94,.39],[925.33,698.47,1.2],[925.94,697.33,.75],[926.71,699.37,-.76]]){
  trade(71,x,z,a,.326,base(x,z)+.007)
 }
 for(let i=0;i<4;i++)trade(44,927.06,696.83+i*1.18,1.48,.33)
}
