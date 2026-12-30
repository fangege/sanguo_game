 // Keep the old patrol keys intact. The outermost districts have no cut-off.
 const outer178=[
  ['西北山口','麓北荒岭','捞刀河北野','北岸荒坡','东北林地','东陲北山'],
  ['西山荒径','河西北坡','开福郊野','城东北野','浏阳河北野','东陲林道'],
  ['西岭山道','岳麓郊野','城外田野','东郊旷野','竹溪郊野','东陲荒野'],
  ['西南山口','河西南岭','城南荒地','南郊山野','茶岭荒坡','东南荒野']
 ]
 const refugeRadius={home:6,field:4,city:26,town:9,road:3.5,manor:6,school:6,peak:6,temple:8,dock:6}
 const patrolNames=[...dangerAreas.map(a=>a[0]),'新桥野径',...outer178.flat()]
 const walls178=[[567,509],[606,511],[607,555],[606,608],[596,623],[555,624],[558,596],[556,564],[560,540]]
 function insideCity178(x,z){
  if(x<555||x>607||z<509||z>624)return false
  let inside=false
  for(let i=0,j=walls178.length-1;i<walls178.length;j=i++){
   const [a,b]=walls178[j],[c,d]=walls178[i]
   if((b>z)!==(d>z)&&x<(c-a)*(z-b)/(d-b)+a)inside=!inside
  }
  return inside
 }
 function wildPlace(p){
  const [x,d]=p
  if(room167(p)||insideCity178(x,d))return ''
  for(const k of refuges){
   const [,a,b]=spots[k],r=refugeRadius[k]||(hamlet167[k]?9:5)
   if((x-a)**2+(d-b)**2<r*r)return ''
  }
  if(Math.abs(x-919)<=13&&Math.abs(d-696)<=9)return ''
  let site='',best=Infinity
  for(const [name,u,v,r] of dangerAreas){
   const sq=(x-u)**2+(d-v)**2
   if(sq<=r*r&&sq<best){best=sq;site=name}
  }
  if(site)return site
  if(x>845&&x<905&&Math.abs(d-589-(x-920)*.404)<6)return '新桥野径'
  const row=d<355?0:d<530?1:d<710?2:3
  const col=x<350?0:x<533?1:x<685?2:x<826?3:x<980?4:5
  return outer178[row][col]
 }
