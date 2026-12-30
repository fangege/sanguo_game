 const intro176=document.createElement('div')
 intro176.id='enter176'
 intro176.style.cssText='position:fixed;inset:0;z-index:10000;display:grid;place-content:center;text-align:center;gap:18px;background:radial-gradient(ellipse at 50% 105%,#436759,#143b35 67%,#102e2b);color:#f3e2b7;font:16px var(--serif,serif);letter-spacing:.16em'
 intro176.innerHTML='<strong style="font-size:clamp(28px,5vw,44px);letter-spacing:.32em;padding-left:.32em">竹溪归乡</strong><div role="status" style="font:14px sans-serif;letter-spacing:.12em;color:#e4d8b2"></div><div style="height:2px;background:#ffebaf26"><div style="height:100%;background:#ecc177;transition:width .3s;width:12%"></div></div>'
 app.append(intro176)
 function progress176(text,width){
  intro176.children[1].textContent=text
  intro176.lastChild.firstChild.style.width=width+'%'
  return new Promise(resolve=>{
   if(document.hidden)return resolve()
   const timer=setTimeout(resolve,90)
   requestAnimationFrame(()=>requestAnimationFrame(()=>{clearTimeout(timer);resolve()}))
  })
 }
 // Begin the main map request while the browser prepares the canvas.
 let first176
 if(!window.pack){
  first176=fetch('/models/SCENE-002.glb').then(res=>res.ok?res.arrayBuffer():null).catch(()=>null)
 }
 window.__ice.boot176=progress176
 window.__ice.first176=()=>{const p=first176;first176=null;return p}
 await progress176('正在载入长沙府',12)
