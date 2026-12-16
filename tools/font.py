from pathlib import Path
import subprocess,sys
files=[*Path("game").rglob("*.gd"),*Path("data").glob("*.json")]
chars=''.join(sorted(set(''.join(f.read_text() for f in files)+''.join(map(chr,range(32,127))))))
subprocess.run(['pyftsubset',sys.argv[1] if len(sys.argv)>1 else '/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc','--font-number=2','--text='+chars,'--output-file=art/text.otf','--name-IDs=*'],check=True)
