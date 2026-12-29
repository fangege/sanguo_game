{
 const which=new URLSearchParams(location.search).get("hall")
 if(which==='kaifu'||which==='lushan'){
  let stage=which==='kaifu'?10:9
  document.title=(stage===10?'古开福寺':'麓山寺')+' · 长沙府 V1.61.0'
  let host=document.createElement('main')
  host.style.cssText='position:fixed;inset:0;width:100%;height:100%;z-index:1000;background:#212421'
  document.body.replaceChildren(host)
  let v=tr(host,{},null,stage)
  v.init();v.show()
  let menu=host.querySelector('.kf select')
  menu.value='hall0';menu.dispatchEvent(new Event('change'))
  let link=document.createElement('button')
  link.textContent='返回馆藏'
  link.onclick=()=>location.assign('/#'+(stage===10?'SCENE-003':'SCENE-005'))
  host.querySelector('.kt').append(link)
  return
 }
}
