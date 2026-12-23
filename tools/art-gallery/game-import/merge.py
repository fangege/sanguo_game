"""Recreate private asset archive from fixed V1.2 catalog. Run from gallery root."""
import json, shutil, sys
from pathlib import Path
exported=Path(sys.argv[1])
catalog=json.loads(Path('catalog.json').read_text())
original=json.loads(Path('game-import/entries.json').read_text())
by_id={r['id']:{'model':x['id']} for x in catalog for r in x.get('references',[])}
for record in original:
    asset=by_id[record['id']]['model']
    source=exported/(record['model']+'.glb')
    destination=Path('assets')/(asset+'.glb')
    if destination.exists() and destination.read_bytes()!=source.read_bytes():
        raise ValueError(f'Shared model {asset} differs for {record["id"]}')
    shutil.copyfile(source,destination)
print('Verified all mapped game models')
