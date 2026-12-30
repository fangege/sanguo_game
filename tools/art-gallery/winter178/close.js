// Resolve the encounter first, including a late save or payment at exactly 02:00.
function finishDay178(){
 if(s.end||s.t<1560)return false
 if(W.night(s))return nightGate()
 stop169();cancelWalk();goalKey=''
 save('.before')
 const [next,msg]=W.act(s,'daybreak')
 s=next
 clock=0;z.act.reset();sync();z.paint();refresh();save('.morning')
 if(s.end)panel('end')
 else {close();note(msg)}
 return true
}
