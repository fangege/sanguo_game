import subprocess,sys
from pathlib import Path
src=[*Path("game").rglob("*.gd"),*Path("data").glob("*.json")]
chars=''.join(sorted(set(''.join(f.read_text() for f in src)+''.join(map(chr,range(32,127))))))
subprocess.run(['pyftsubset',sys.argv[1] if len(sys.argv)>1 else '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc','--font-number=2','--text='+chars,'--output-file=art/ui.otf','--name-IDs=*'],check=True)
