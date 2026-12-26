// Export only the static environment. Bake instance colours and transforms for
// importers which don't read EXT_mesh_gpu_instancing or custom instance colours.
import {chromium} from 'playwright'
import {build} from 'esbuild'
import {mkdirSync,writeFileSync} from 'node:fs'
import {doors} from '../../src/thresholds.js'
const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--disable-dev-shm-usage']})
try{
 const page=await browser.newPage()
 const code=await build({stdin:{resolveDir:process.cwd(),contents:`
 import {precinct} from './src/precinct.js'
 import * as T from 'three'
 import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
 import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
 import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
 window.convertRoom=async id=>{
  const room=precinct(id),root=new T.Group()
  root.name=room.title.name
  const transform=new T.Matrix4(),tint=new T.Color()
  for(const item of room.scene.children){
   if(item.isInstancedMesh){
    const pieces=[]
    for(let i=0;i<item.count;i++){
     item.getMatrixAt(i,transform);item.getColorAt(i,tint)
     const g=item.geometry.clone().applyMatrix4(transform)
     const n=g.attributes.position.count,colors=new Float32Array(n*3)
     for(let j=0;j<n;j++)tint.toArray(colors,3*j)
     g.setAttribute('color',new T.BufferAttribute(colors,3))
     pieces.push(g)
    }
    const material=item.material.clone()
    material.vertexColors=true
    const mesh=new T.Mesh(mergeGeometries(pieces),material)
    mesh.name='Architecture_'+root.children.length
    root.add(mesh)
   }else if(item.isMesh&&item.material.map)root.add(item.clone())
  }
  const bytes=await new GLTFExporter().parseAsync(root,{binary:true})
  const gltf=await new GLTFLoader().parseAsync(bytes,'')
  const bounds=new T.Box3().setFromObject(gltf.scene)
  let triangles=0,labels=0
  gltf.scene.traverse(n=>{
   if(!n.isMesh)return
   triangles+=(n.geometry.index?.count??n.geometry.attributes.position.count)/3
   if(n.material.map)labels++
   else if(!n.geometry.attributes.color)throw Error('Missing vertex colours')
  })
  if(triangles<25000||!Number.isFinite(bounds.max.y)||bounds.isEmpty()||id!=='tomb'&&!labels)throw Error('Invalid export: '+id)
  const data=new Uint8Array(bytes)
  let encoded=''
  for(let i=0;i<data.length;i+=24576)encoded+=btoa(String.fromCharCode(...data.subarray(i,i+24576)))
  room.dispose()
  return {encoded,triangles,labels}
 }`},bundle:true,write:false})
 await page.addScriptTag({content:code.outputFiles[0].text})
 mkdirSync('out/precincts',{recursive:true})
 for(const {id,name} of doors){
  const {encoded,triangles,labels}=await page.evaluate(id=>window.convertRoom(id),id)
  const bytes=Buffer.from(encoded,'base64')
  if(bytes.readUInt32LE(8)!==bytes.length)throw Error('Truncated '+name)
  writeFileSync('out/precincts/'+name+'.glb',bytes)
  console.log('PASS',name,bytes.length,'bytes',triangles,'triangles',labels,'plaques')
 }
}finally{await browser.close()}
