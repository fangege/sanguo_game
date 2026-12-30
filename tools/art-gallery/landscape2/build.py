from pathlib import Path
import sys
s=Path(sys.argv[1]).read_text()
def sub(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a))
 s=s.replace(a,b)
sub('window.startCounty=false;window.ZXgrove=false;', 'window.startCounty=false;window.startBanks=true;window.ZXgrove=true;')
sub('tree177:solid177.forest,', '''tree177(x,d,size,old,edge,pine){
  solid177.forest(x,d,size,old,edge)
  if(!pine&&Math.abs(x-820)<39&&Math.abs(d-555)<32)(window.__ice.localTrees2??=[]).push([x,d,size,old,edge])
 },''')
sub('tree177?.(M,T,S.size,H!=null,S.verge)','tree177?.(M,T,S.size,H!=null,S.verge,S.pine)')
sub("key='changsha-zhuxi-P1'","key='changsha-zhuxi-landscape2-preview'")
sub('>竹溪归乡</strong><div role="status"', '>浏阳河两岸</strong><div role="status"')
sub('function seasons(T,z,W){',Path(__file__).with_name('garden.js').read_text()+'\nfunction seasons(T,z,W){')
sub("byRiver?'东屯渡与陈家渡 · 浏阳河两岸'","byRiver?'东屯渡 · 浏阳河两岸'")
sub("o.render(s,r),p?.annotate()","window.__land2?.(h),o.render(s,r),p?.annotate()")
sub("solid177.install(z.f);z.f.solid177=solid177.hit;land()", """solid177.install(z.f);z.f.solid177=solid177.hit;land()
 const landArt=liuyang2(T,z)
 window.__land2=sky=>{landArt.tick(s,sky,newArt,env.weather,showing)}""")
start=s.index('const banksShots=');end=s.index('let banksView=',start)
s=s[:start]+"""let newArt=true,walking2=false
const banksShots=[
 ['春江渡口','','',[821.6,560.84],[824.55,552.37,2.49],[821.14,4.52,564.55]],
 ['东屯渡','','',[806,555.93],[805.84,552.63,.88],[804.32,2.31,559.81]],
 ['沿河稻田','','',[801.67,563.9],[807.01,555.44,1.14],[796.23,5.75,570.63]],
 ['两岸全景','','',[824.7,555.12],[824.38,553.01,1.09],[817.71,12.85,578.81]]
]
"""+s[end:]
sub('month=district167||banksView?2:0','month=district167?2:0')
sub("banksView?'浏阳河两岸':villageView?", "banksView?'浏阳河 · 两岸':villageView?")
sub("</b><small>长沙府　·　选景 ▾</small>","</b><small>长沙府　·　环境美术 2.0 ▾</small>")
sub("'<div class=\"zhHint\">拖动环看　·　滚轮拉近　·　← → 换景</div>'","""'<div class="zhHint">拖动环看　·　滚轮拉近　·　← → 换景　·　B 对比</div>'""")
sub("button('district',district167===4?", """(banksView?button('compare2',newArt?'看原版':'看新版'):button('district',district167===4?""")
sub(":'看府城')+button('clean'",":'看府城'))+button('clean'")
sub("button('play','进入游戏 '+arrow)","button('play',(banksView?'实地漫游 ':'进入游戏 ')+arrow)")
sub("if(k==='play')return leave()", """if(k==='compare2')return compare2()
 if(k==='play')return banksView?walk2():leave()""")
sub('function galleryKey(e){',"""function compare2(){newArt=!newArt;z.weather([0,1,2,1][climate]);aim()}
function walk2(){
 walking2=true;z.hero.visible=true;showing=false;active=true;view='';sheet.hidden=true;app.classList.remove('zhView');$('zx').hidden=false
 s.pos=shot===3?[819,555.21]:shots[shot][3].slice()
 s.t=days[hour];s.tint=month;s.sky=climate;s.met=true;land()
 const p=me(),c=shots[shot][4]
 p.bearing=Math.atan2(s.pos[0]-c[0],s.pos[1]-c[1])+(shot===0?.178:0);p.yaw=p.bearing+Math.PI;p.pitch=.177;p.zoom=.272
 close();refresh();z.paint();z.draw()
 const exit=document.createElement('button');exit.id='walkExit';exit.textContent='返回选景 · Esc'
 exit.style.cssText='position:fixed;top:17%;right:2%;padding:9px 14px;border:1px solid #fff9;border-radius:20px;background:#1f4946df;color:#fff4d8;z-index:500;font-size:13px'
 exit.onclick=back2;document.body.appendChild(exit)
 note('WASD 移动 · 拖动转向 · 漫游不写入存档')
}
function back2(){
 document.getElementById('walkExit')?.remove();walking2=false;view='';$('veil').hidden=true
 s=keep.s;view=keep.view;active=keep.active;z.clear();sheet.classList.remove('zhClean');exhibit()
}
window.addEventListener('keydown',e=>{if(walking2&&e.key==='Escape'&&!view){e.stopImmediatePropagation();back2()}},true)
function galleryKey(e){
 if(e.key.toLowerCase()==='b'&&banksView&&!e.repeat){e.stopImmediatePropagation();return compare2()}
 if(e.key==='Escape'&&banksView){e.stopImmediatePropagation();sheet.classList.remove('zhClean');return}""")
sub("function save(slot=''){if(!active)return;", "function save(slot=''){if(window.startBanks||!active)return;")
sub("if(showing)look();if(z.clash)", """if(showing)look();if(walking2){z.camera.fov=49;z.camera.updateProjectionMatrix()}if(z.clash)""")

sub("document.title=(district167?", "document.title='长沙府 · 环境美术 2.0 · '+(district167?")
Path(sys.argv[2]).write_text(s)
