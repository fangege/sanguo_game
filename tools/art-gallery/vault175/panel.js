  if(vault){
   const balance=(art,name,n)=>'<div class="reserve">'+icon(art)+'<div>'+name+'<strong>'+n+' 文</strong></div></div>'
   const action=(title,dir,amount,all=false)=>button(title,(all?'whole ':'part ')+dir,all?'':'main',amount?'':'disabled')
   const row=(dir,n)=>'<div class="transfer">'+(dir==='in'?
     action('存入 →',dir,n)+action('全存',dir,n,true):
     action('← 取出',dir,n)+action('全取',dir,n,true))+'</div>'
   veil.className='zxChest';veil.hidden=false
   paper.innerHTML='<div class="chestWrap vault" role="dialog" aria-label="家中钱箱">'+
    '<div class="mast"><strong>家中钱箱</strong>'+tabs+button('×',':close','cross','aria-label="关闭"')+'</div>'+
    '<div class="vaultBody" aria-live="polite">'+balance('bag','随身钱袋',s.cash)+balance('store','家中钱箱',s.savings)+
    '<div class="coinAmount">'+icon('cash')+'<label>金额 <input id="coinCount" type="text" inputmode="numeric" pattern="[0-9]*" maxlength="16" autocomplete="off" placeholder="输入文数"> 文</label>'+
    [10,50,100].map(n=>button(n+'','preset '+n)).join('')+'</div>'+
    row('in',s.cash)+row('out',s.savings)+'</div>'+
    '<div class="vaultHint">出门只花随身钱，强盗抢不走家里的钱。</div></div>'
   paper.scrollTop=0
   return
  }
