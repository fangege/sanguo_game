  if(mode==='vault'&&['whole','part','preset'].includes(op)){
   const field=paper.querySelector('#coinCount')
   if(op==='preset'){field.value=key;return}
   const raw=field.value.trim()
   if(op==='part'&&(!/^\d+$/.test(raw)||!Number.isSafeInteger(Number(raw))||Number(raw)<1)){
    notice('请填写要存取的文数');field.focus();field.select();return
   }
   const amount=op==='whole'?state()[key==='in'?'cash':'savings']:Number(raw)
   return run('coins '+key+' '+amount)
  }
