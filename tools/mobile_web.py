"""Apply the same phone shell to the hosted and standalone exports."""
from pathlib import Path
import re

web = Path("build/web")
path = web / "index.html"
page = path.read_text(encoding="utf8")
page = re.sub(r'("index.pck":)\d+',lambda m:m[1]+str((web/"index.pck").stat().st_size),page)
shell = """
<style id="sg-mobile">
#canvas {touch-action:none}
body {overscroll-behavior:none}
#sg-rotate,#sg-full {display:none}
.phone #sg-full {display:block;position:fixed;right:3px;top:45%;z-index:20;
 color:#ffe9b5;background:#15232cbd;border:1px solid #b59964;border-radius:6px;
 font:22px sans-serif;width:34px;height:42px}
.phone:fullscreen #sg-full {display:none}
@media (orientation:portrait) {
.phone #sg-rotate {display:flex;position:fixed;inset:0;z-index:30;background:radial-gradient(ellipse,#263e44,#0b171c);
 color:#ffde9c;align-items:center;justify-content:center;flex-direction:column;gap:24px;font:20px serif}
#sg-rotate b {font-size:36px;letter-spacing:6px}
#sg-rotate small {color:#d2dbd4;font:15px sans-serif}
}
</style>
<div id="sg-rotate"><b>三国乱世</b>请将手机横过来<small>请开启屏幕自动旋转，横屏继续游戏</small></div>
<button id="sg-full" aria-label="全屏">⛶</button>
<script>
const uiMode=new URLSearchParams(location.search).get('ui');
window.sgPhone=uiMode==='phone'||(uiMode!=='desktop' && navigator.maxTouchPoints>0 &&
 (matchMedia('(pointer: coarse)').matches || Math.min(innerWidth,innerHeight)<700));
if(window.sgPhone){
 document.documentElement.classList.add('phone');
 const full=document.getElementById('sg-full');
 if(!document.fullscreenEnabled)full.hidden=true,full.style.display='none';
 full.onclick=async()=>{try{
  await document.documentElement.requestFullscreen();
  if(screen.orientation?.lock)await screen.orientation.lock('landscape');
 }catch(e){/* Manual rotation remains available. */}};
}
</script>
"""
if 'id="sg-mobile"' not in page:
    assert '<canvas id="canvas"' in page
    page = page.replace("const engine = new Engine(GODOT_CONFIG);","if(window.sgPhone) GODOT_CONFIG.args.push('--phone');\nconst engine = new Engine(GODOT_CONFIG);")
    page = page.replace('<canvas id="canvas"',shell+'<canvas id="canvas"')
path.write_text(page,encoding="utf8")
