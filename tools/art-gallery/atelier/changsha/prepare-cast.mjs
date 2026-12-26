import {statSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
const output=statSync('out/cast.json',{throwIfNoEntry:false})?.mtimeMs||0
const dir='atelier/changsha/'
if(['cast.py','villager.py'].some(f=>statSync(dir+f).mtimeMs>output)){
 execFileSync(process.env.BLENDER||'blender',['-b','--factory-startup','--python-exit-code','1','-P',dir+'cast.py'],{stdio:'inherit'})
}
