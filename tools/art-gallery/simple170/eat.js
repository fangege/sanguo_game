  case 'cook':
   check(cook(s,true),s.me?'饭桌上还有饭':'家仓需要米和柴')
   msg=s.me.dish+'已做好';break
  case 'snack':
   take(s.bag,'fruit',1,undefined,batch)
   {const gain=Math.min(5,100-s.power);s.power+=gain;msg='冬果 · 精力 +'+gain}
   break
  case 'eat':case 'pack':{
   if(op==='eat'&&k){
    check(Object.hasOwn(dishes,k),'请选一道饭菜')
    take(s.bag,k,1,undefined,batch)
    msg=serve(s,dishes[k])
   }else{
    here('home');check(s.me?.n,'饭桌上没有饭了')
    const recipe=recipes[dishKey(s.me)]
    if(op==='pack'){
     give(s.bag,recipe[2],s.me.n);msg=recipe[0]+' × '+s.me.n+' 已放入背包';s.me=null
    }else{
     msg=serve(s,recipe)
     if(!--s.me.n)s.me=null
    }
   }
   if(op==='eat'&&home)s.both=true
   break}
