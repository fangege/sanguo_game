// Model tied bundles as straw sheaves, not full cylinders.
function sheaf179(add,x,y,z,scale){
 const put=(id,a,b,d,w,h,l,c,r=0,t=0,yaw=0)=>add(id,x+a*scale,y+b*scale,z+d*scale,w*scale,h*scale,l*scale,c,r,t,yaw)
 put(2,0,.279,0,.59,.782,.59,0xb88b3c)
 for(let j=0;j<49;j++){
  const a=j*2.4,r=.235*Math.sqrt(j/49)
  put(2,r*Math.sin(a),.708,r*Math.cos(a),.035,.215+.116*Math.cos(j*4.13),.036,j%2?0xe0b04d:0xbe8b37,0,.179,a)
 }
 for(let j=0;j<23;j++){
  const a=j*2.4,h=.72+.14*Math.sin(j*1.46)
  put(2,.247*Math.sin(a),h*.5,.247*Math.cos(a),.089,h,.092,[0xdab35b,0xb88538,0xe4ba65,0xc99846][j%4],0,-.106,a)
 }
 for(const b of [.26,.29,.54])put(2,0,b,0,.691,.034,.691,0x704222)
}
function wood179(add,x,y,z,level=3){
 if(level===3)for(let side of [-1,1])add(0,x,y-.061,z+side*.424,.77,.153,.11,0x523422)
 for(let row=0;row<level;row++)for(let j=0;j<level-row;j++){
  const a=x+(j-(level-row-1)*.5)*.217,b=y+.115+row*.187,l=1.34+.14*Math.cos(j*2.4+row)
  add(2,a,b,z,.228,l,.228,j%2?0x653a25:0x77502b,0,Math.PI/2)
  for(const side of [-1,1]){
   add(2,a,b,z+side*l*.502,.191,.012,.191,0xc9945a,0,Math.PI/2)
   add(2,a,b,z+side*l*.508,.105,.009,.105,0xa66f3e,0,Math.PI/2)
  }
 }
}
function lantern179(add){
 const timber=0x674529
 add(2,0,.1,0,.36,.23,.36,0x726b59)
 add(0,0,.57,0,.11,.95,.11,timber)
 add(0,0,1.05,0,.396,.064,.396,timber)
 add(2,0,1.25,0,.37,.35,.37,0xe4552a)
 for(const a of [-1,1])for(const b of [-1,1])add(0,a*.165,1.25,b*.165,.024,.36,.024,timber)
 add(0,0,1.45,0,.481,.056,.481,0x394442)
 add(3,0,1.56,0,.607,.196,.607,0x4e5e59)
 add(2,0,1.67,0,.093,.115,.093,0xb88536)
}
