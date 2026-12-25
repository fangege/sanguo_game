// A variant shares one immutable span of an existing GLB. Its own JSON,
// textures and additional mesh data remain byte-exact after reconstruction.
export function assemble(base, delta) {
 const dv=new DataView(delta)
 const cut=dv.getUint32(0,true), offset=dv.getUint32(4,true), length=dv.getUint32(8,true)
 if(cut+12>delta.byteLength || offset+length>base.byteLength)throw Error('Invalid model span')
 const bytes=new Uint8Array(delta.byteLength-12+length)
 bytes.set(new Uint8Array(delta,12,cut))
 bytes.set(new Uint8Array(base,offset,length),cut)
 bytes.set(new Uint8Array(delta,12+cut),cut+length)
 const out=new DataView(bytes.buffer)
 if(out.getUint32(0,true)!==0x46546c67||out.getUint32(8,true)!==bytes.length)throw Error('Invalid reconstructed GLB')
 return bytes.buffer
}

export async function unpackModel(pack,m){
 const inflate=id=>{
  const bytes=Uint8Array.from(atob(pack[id]),c=>c.charCodeAt(0))
  return new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
 }
 const buf=await inflate(m.model||m.id)
 return m.recipeBase?assemble(await inflate(m.recipeBase),buf):buf
}
