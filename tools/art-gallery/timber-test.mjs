// Usage: node timber-test.mjs /path/to/previous/HEX-049.glb
import assert from 'node:assert/strict'
import fs from 'node:fs'
import {inflateSync,gunzipSync} from 'node:zlib'
function glb(bytes){
 const end=20+bytes.readUInt32LE(12)
 return [JSON.parse(bytes.subarray(20,end)),bytes.subarray(end+8)]
}
const [prior,bin]=glb(fs.readFileSync(process.argv[2]))
const next=fs.readFileSync('assets/HEX-049.glb')
assert(gunzipSync(fs.readFileSync('out/HEX-049.glb.gz')).equals(next))
const [g,data]=glb(next)
assert(bin.subarray(0,prior.buffers[0].byteLength).equals(data.subarray(0,prior.buffers[0].byteLength)))
for(const key of ['animations','nodes','skins','scenes'])assert.deepEqual(g[key],prior[key])
const prim=g.meshes[0].primitives[0]
const a=prim.attributes
assert.equal(g.accessors[a.TEXCOORD_0].count,g.accessors[a.POSITION].count)
delete a.TEXCOORD_0
assert.deepEqual(g.meshes,prior.meshes)
for(let i=0;i<g.materials.length;i++)if(i!==prim.material)assert.deepEqual(g.materials[i],prior.materials[i])
const mat=g.materials[prim.material],p=mat.pbrMetallicRoughness
assert(mat.extras.vertexDyeDetail)
assert.deepEqual([p.baseColorTexture.index,p.metallicRoughnessTexture.index,mat.normalTexture.index],[0,1,2])
assert.equal(p.roughnessFactor,1)
for(const [i,img] of g.images.entries()){
 const view=g.bufferViews[img.bufferView]
 const bytes=data.subarray(view.byteOffset,view.byteOffset+view.byteLength)
 assert.equal(bytes.toString('ascii',37,41),'IDAT')
 const raw=inflateSync(bytes.subarray(41,41+bytes.readUInt32BE(33)))
 const stride=1+512*(i===2?3:1)
 assert.equal(raw.length,256*stride)
 for(let y=0;y<256;y++){
  const row=raw.subarray(y*stride+1,(y+1)*stride)
  if(y<16)assert(row.every((b,x)=>b===(i===2?[128,128,255][x%3]:i===1?120:255)))
  else if(i===1)assert(row.every(b=>b>=219&&b<=250))
 }
}
console.log('PASS HEX-049 geometry, skin, animations, material mask, neutral strip and packaged GLB')
