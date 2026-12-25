// Run from the project root before exporting or baking MAP-135.
import {grain} from './grain.mjs'
import {writeFileSync} from 'node:fs'
writeFileSync('game/themes/medium_surface.bin',grain())
