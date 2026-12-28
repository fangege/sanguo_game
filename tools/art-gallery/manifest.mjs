import fs from 'node:fs'
import crypto from 'node:crypto'
const manifest={}
for(const f of new Set(['index.html.gz','gallery.js.gz',...JSON.parse(fs.readFileSync('catalog.json')).filter(m=>!m.cast&&!m.procedural).map(m=>(m.model||m.id)+'.glb.gz').flatMap(f=>f==='SCENE-002.glb.gz'?[f+'.1',f+'.2']:[f])])){const bytes=fs.readFileSync('out/'+f);manifest['/_private/'+f]={hash:crypto.createHash('sha256').update(bytes).digest('hex').slice(0,32),size:bytes.length}}
fs.writeFileSync('out/manifest.json',JSON.stringify(manifest))
