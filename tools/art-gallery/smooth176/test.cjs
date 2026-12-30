// Exercise the actual ground scheduler against flat and wet cells.
const {readFileSync}=require('node:fs'),assert=require('node:assert/strict')
const source=readFileSync(process.argv[2],'utf8')
const body=source.slice(source.indexOf(' // A 5x5 window of stable'),source.indexOf(' const air=batch(poly,145'))
let calls=0,clock=0
const f={clear166:()=>false,floor(x,z){calls++;return z<539?null:.1},afloat:(x,z)=>x<566,track:()=>null}
const makeMesh=()=>({count:0,instanceMatrix:{array:new Float32Array(2400*16),count:2400},instanceColor:{array:new Float32Array(2400*3)}})
const buffers=Array.from({length:4},makeMesh)
const put=a=>({toArray:(arr,at)=>arr.set(a,at)})
const lay=(m,p,w,h,d,c)=>{m.setMatrixAt(m.count,put([...p,w,h,d]));m.setColorAt(m.count++,put([c,0,0]))}
const api=new Function('f','lay','ground','stems','leaves','rocks','performance',`
 const leaf={},dyes=[[1,2,3],[4,5,6]],T={vec:p=>p},unit=.082,pi=Math.PI,grid=(...p)=>p,flush=()=>{}
 ${body}
 return {fill,size:()=>cells.size,left:()=>pending.length}`)(f,lay,...buffers,{now:()=>clock+=.01})
function snapshot(){return buffers.map(o=>Array.from(o.instanceMatrix.array.slice(0,o.count*16)))}
function settle(x,z,yr=0){
 let ticks=0
 do{
  calls=0;api.fill(x,z,yr);ticks++
  if(ticks>1)assert(calls<=72)
  assert(api.size()<=64&&ticks<40)
 }while(api.left())
 return ticks
}
settle(574,550)
const before=snapshot()
assert(before[0].length>0)
settle(574,550);assert.equal(calls,0)
calls=0;api.fill(580,550,0)
assert(calls>0&&calls<=72&&api.left()>0)
assert.deepEqual(snapshot(),before)
assert(settle(580,550)>1)
assert.notDeepEqual(snapshot(),before)
settle(574,550);assert.equal(calls,0)
assert.deepEqual(snapshot(),before)
for(let i=0;i<43;i++)settle(574+i*6,550+i*6)
settle(574,550);assert.deepEqual(snapshot(),before)
settle(574,550,1);assert(calls>0)
settle(450,520);assert(snapshot().every(a=>!a.length))
console.log('PASS stable cells, time slicing, no partial swaps, return path, bounded cache, season and water')
