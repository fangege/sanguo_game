function nightGate(){
 if(!active||showing||inside||me().ride)return false
 const mode=W.night(s)
 if(!mode)return false
 stop169();cancelWalk();goalKey='';view=mode
 const attack=mode==='bandit'
 const loss=Number(s.rescue?.lost)||0
 $('note').hidden=true
 $('veil').hidden=false
 $('veil').className='scene172 '+mode
 $('paper').innerHTML='<div class="caption172"><b>'+(attack?'拦路强盗':'娘')+'</b>'+
  '<span>'+(attack?W.wildPlace(s.pos):'竹溪老宅')+'　·　'+W.time(s.t)+'</span></div>'+
  (attack?'<p>站住！把身上的钱都交出来，就放你走。</p>'+
   '<small>你还没练过武，打不过他。战败会丢掉所有钱，次日才在家醒来。</small>'+
   row(hot(s.cash?'交出全部 '+money():'给他看空钱袋',':pay172'),b('战斗',':fight172')):
   '<p>可算醒了！昨夜你遇上了强盗，幸亏有好心人把你抬回家。往后天黑了，早些回来吧。</p>'+
   '<small>昨夜战败　·　'+(loss?'丢了 '+loss+' 文':'身上没有钱')+'　·　行囊还在</small>'+
   row(b('娘，我记住了',':awake172')))
 refresh();z.stageNight?.(s,mode);z.paint();z.draw()
 return true
}
function answerNight(code){
 if(view==='rescue'){
  if(code!==':awake172')return
  delete s.rescue;z.stageNight?.(s,'');refresh();close();z.paint();z.draw()
  return
 }
 if(code!==':pay172'&&code!==':fight172')return
 const fight=code===':fight172'
 const [next,msg]=W.act(s,fight?'fight':'pay')
 function finishNight(){
  busy=null;z.clash=0;z.stageNight?.(s,'')
  $('cinema').hidden=true
  s=next
  if(s.rescue){land();save('.morning');nightGate();return}
  refresh();close();z.paint();z.draw()
  if(s.t>=1560)panel('late')
  note(msg)
 }
 if(!fight)return finishNight()
 // Freeze travel and the clock during the brief, non-interactive exchange.
 const len=860
 z.clash=performance.now()
 busy={hand:true,id:'duel',t:z.clash,len,timer:setTimeout(finishNight,len)}
 $('veil').hidden=true;view=''
 $('cinema').className='duel172'
 $('cinema').innerHTML='<strong>不敌强盗，眼前一黑……</strong>'
 $('cinema').hidden=false;z.draw()
}
