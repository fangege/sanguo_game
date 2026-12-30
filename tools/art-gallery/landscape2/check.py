"""Offline gallery regression. Only the temporary copy has a draw-on-demand hook."""
import base64
import os
import sys
import tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright

html = Path(sys.argv[1]).read_text()
assert "window.ZXoffline=true" in html and "window.pack={" in html
draw = "o.render(s,r),p?.annotate()"
assert html.count(draw) == 1
html = html.replace(draw, """(window.paintTest=()=>{
 o.render(s,r)
 return o.domElement.toDataURL('image/png').split(',')[1]
}),p?.annotate()""")
needle = "window.__land2=sky=>"
assert html.count(needle) == 1
html = html.replace(needle, """window.statusTest=()=>({
 pos:me().player.slice(),shot,month,climate,showing,walking2,newArt,
 hero:z.hero.visible,trees:window.__ice.localTrees2?.length
})
 window.__land2=sky=>""")
with tempfile.TemporaryDirectory() as tmp, sync_playwright() as pw:
    path = Path(tmp)/"demo.html"
    path.write_text(html)
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"),
        args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"])
    tab = browser.new_page(viewport={"width":1024,"height":560})
    errors = []
    tab.on("pageerror", lambda e: errors.append(str(e)))
    tab.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    tab.set_default_timeout(180000)
    tab.goto(path.as_uri(),wait_until="domcontentloaded")
    tab.wait_for_function("!!window.paintTest && !!window.statusTest")
    def state():
        tab.wait_for_timeout(145)
        return tab.evaluate("statusTest()")
    def click(key):
        tab.locator('#zhx [data-c="'+key+'"]').click()
    def frame(name):
        if len(sys.argv)<3:
            return
        target=Path(sys.argv[2])
        target.mkdir(parents=True,exist_ok=True)
        data = base64.b64decode(tab.evaluate("paintTest()"))
        assert len(data)>20000
        (target/(name+".png")).write_bytes(data)
        return data
    start = state()
    print("Start",start,flush=True)
    assert start["trees"] and start["showing"] and start["shot"]==0 and start["newArt"]
    current = frame("spring")
    tab.keyboard.press("b")
    old = state()
    assert not old["newArt"] and old["pos"]==start["pos"]
    prev = frame("original")
    assert current is None or prev != current
    click("compare2")
    assert state()["newArt"]
    click("play")
    here=state()
    assert here["walking2"] and here["hero"]
    frame("walk")
    tab.keyboard.down("w")
    tab.wait_for_timeout(420)
    tab.keyboard.up("w")
    assert here["pos"] != state()["pos"]
    tab.keyboard.press("Escape")
    assert state()["showing"] and not state()["walking2"]
    for i in [1,2,3,0]:
        click("cam"+str(i))
        click("yr"+str(i))
        click("air")
        q = state()
        assert q["shot"]==q["climate"]==q["month"]==i
        frame("scene"+str(i))
    tab.keyboard.press("h")
    assert tab.locator("#zhx.zhClean").count()==1
    tab.keyboard.press("h")
    assert not errors, errors[:2]
    print("PASS gallery, A/B, walking, return, seasons and weather",flush=True)
    browser.close()
