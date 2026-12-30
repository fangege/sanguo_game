const fs=require('node:fs'),assert=require('node:assert/strict')
const html=fs.readFileSync(process.argv[2],'utf8')
const js=html.split('</script><script>')[1].split('</script>')[0]
new Function(js)
const model=Buffer.from(html.match(/<script id="clay187"[^>]+>([^<]+)</)[1],'base64')
assert.equal(model.toString('ascii',0,4),'glTF')
assert.equal(model.readUInt32LE(8),model.length)
const gltf=JSON.parse(model.toString('utf8',20,20+model.readUInt32LE(12)))
assert.deepEqual(gltf.nodes.map(x=>x.name),['Clay187','Near187','Middle187'])
assert.equal(gltf.materials[1].normalTexture.index,2)
assert.deepEqual(gltf.materials[1].pbrMetallicRoughness.baseColorFactor,[.625,.655,.7,1])
const select=new Function(js.slice(js.indexOf('function selectClay187('),js.indexOf('function farClay187('))+';return selectClay187')()
const houses=JSON.parse(js.split('const county167=')[1].split('\n')[0].replace(/;$/,'')).houses
const chosen=select(houses)
const homes=houses.filter(([k])=>k>=302&&k<=305)
assert.equal(homes.length,153)
assert.equal(chosen.size,119)
for(const row of houses){
 if(row[0]===303)assert(chosen.has(row))
 if(![302,303,304].includes(row[0]))assert(!chosen.has(row))
}
for(const tag of new Set(homes.map(q=>q[7]))){
 const h=homes.filter(q=>q[7]===tag)
 assert(h.filter(q=>chosen.has(q)).length>h.length/2)
}
assert.deepEqual([...select(houses)],[...chosen])
console.log('PASS: model, selection, preserved special buildings, county majority',chosen.size,homes.length)
