import {readFileSync as read} from 'node:fs'
import {createHash} from 'node:crypto'

export function withSound(source) {
  const text = name => read('sound/'+name,'utf8')
  const catalog = JSON.parse(text('catalog.json'))
  const ids = new Set(), clips = {}
  for (const {id,version,sha256,name,category,seconds} of catalog) {
    if (!/^SFX-\d{3,}$/.test(id) || ids.has(id) || !Number.isSafeInteger(version) ||
        version<1 || !name?.trim() || !category?.trim() || !(seconds>0)) throw Error('Invalid sound '+id)
    ids.add(id)
    const file = id+'-v'+version+'.mp3'
    const raw = read('assets/sound/'+file)
    if (raw.length<500 || createHash('sha256').update(raw).digest('hex')!==sha256) throw Error('Check '+file)
    clips['/sounds/file/'+file] = raw.toString('base64')
  }
  const html=text('index.html').replace('/* @css */',()=>text('style.css'))
  const data={catalog,clips,html,app:text('app.js'),nav:text('nav.js')}
  if (!source.includes('// @sound')) throw Error('Missing sound slot')
  return source.replace('// @sound',()=> 'const sound='+JSON.stringify(data))
}
