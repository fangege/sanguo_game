  case 'coins':{
   here('home')
   check(k==='in'||k==='out','请选择存入或取出')
   const deposit=k==='in',from=deposit?'cash':'savings',to=deposit?'savings':'cash'
   check(Number.isSafeInteger(s.cash+s.savings),'钱数有误')
   check(n<=s[from],deposit?'随身的钱不够':'钱箱里的钱不够')
   s[from]-=n;s[to]+=n
   msg=(deposit?'存入钱箱 ':'从钱箱取出 ')+n+' 文'
   break
  }
