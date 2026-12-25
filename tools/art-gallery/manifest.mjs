import fs from 'node:fs'
import crypto from 'node:crypto'
const manifest={}
for(const f of new Set(['index.html.gz','gallery.js.gz',...JSON.parse(fs.readFileSync('catalog.json')).map(m=>(m.model||m.id)+'.glb.gz')])){const bytes=fs.readFileSync('out/'+f);manifest['/_private/'+f]={hash:crypto.createHash('sha256').update(bytes).digest('hex').slice(0,32),size:bytes.length}}
fs.writeFileSync('out/manifest.json',JSON.stringify(manifest))
