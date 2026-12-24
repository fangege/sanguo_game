function installSoundLink() {
  const host = document.querySelector('#app header .sub')
  if (!host) return false
  // Existing paired browsers can still receive the earlier compiled model bundle.
  const title=host.closest('header').querySelector('strong')
  if(title)title.textContent='三国资源馆'
  const link=document.createElement('a')
  link.href='/sounds'
  link.textContent='音效馆'
  link.style.cssText='color:#f3d99e;letter-spacing:2px;text-underline-offset:5px;white-space:nowrap'
  const style=document.createElement('style')
  style.textContent='@media(max-width:580px){#app header .private{display:none}#app header{gap:6px}#app header strong{font-size:16px;white-space:nowrap}#app header .seal{display:none}}'
  document.head.append(style)
  host.after(link)
  return true
}
if (!installSoundLink()) {
  const observer=new MutationObserver(()=>{ if (installSoundLink()) observer.disconnect() })
  observer.observe(document.querySelector('#app'),{childList:true,subtree:true})
}
