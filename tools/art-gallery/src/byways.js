import {ridgeways,rounded} from './ridgeways.js'
import {roads} from './county.js'
import {links} from './links.js'

// Join real vertices, including rounded bends. The path, map, sign, spawn
// and destination all share the same waypoint. The first 54 IDs stay fixed.
function fork(name,way,from,via,to,kind,side=1){
 const near=([x,z])=>way.reduce((a,b)=>Math.hypot(a[0]-x,a[1]-z)<Math.hypot(b[0]-x,b[1]-z)?a:b)
 const p=via[1]
 const path=[...rounded([near(from),via[0],p]),...rounded([p,via[2],near(to)]).slice(1)]
 const angle=Math.atan2(via[2][0]-via[0][0],via[2][1]-via[0][1])
 const dx=Math.cos(angle)*side,dz=-Math.sin(angle)*side
 return {name,p,kind,path,dx,dz,bearing:Math.atan2(-dx,-dz)}
}
export const forks=[
 fork('西岭听松台',ridgeways[1],[394,642],[[401,646],[401,654],[392,657]],[386,650],'look',-1),
 fork('松间猎棚',ridgeways[2],[438,696],[[435,689],[422,692],[417,701]],[426,706],'camp'),
 fork('云坡牧场',ridgeways[3],[658,154],[[675,150],[680,141],[682,130]],[670,122],'pasture'),
 fork('茶山小筑',ridgeways[4],[900,791],[[910,798],[916,809],[912,820]],[894,830],'tea'),
 fork('芦湾渔棚',links[3],[603,346],[[592,343],[585,335],[587,326]],[595,319],'fish',-1),
 fork('稻香驿',roads[7],[802,674],[[814,664],[832,660],[851,667]],[886,687],'rice')
]
export const byways=forks.map(f=>f.path)
export const scenic=forks.map(f=>[f.name,f.p])
export function junction(p){
 return forks.find(f=>[f.path[0],f.path.at(-1)].some(([x,z])=>Math.hypot(p[0]-x,p[1]-z)<3.2))
}
