function installSoundLink() {
  const host = document.querySelector('#app header .sub')
  if (!host) return false
  const link=document.createElement('a')
  link.href='/sounds'
  link.textContent='音效馆'
  link.style.cssText='color:#f3d99e;letter-spacing:2px;text-underline-offset:5px;white-space:nowrap'
  host.after(link)
  return true
}
if (!installSoundLink()) {
  const observer=new MutationObserver(()=>{ if (installSoundLink()) observer.disconnect() })
  observer.observe(document.querySelector('#app'),{childList:true,subtree:true})
}
