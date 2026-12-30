   const scale=rand()*.11+.038,height=scale,p=T.vec([X,Z,y+.004*unit])
   // No scenery growing out of roads, active fields, porch steps or riverbanks.
   if((X>634&&X<645&&Z>581&&Z<585)||(X>909&&X<924&&Z>693&&Z<701))continue
   const detail=rand()
   if(!small&&detail>=.16&&detail<=.926&&rand()<.63){
    const a=rand()*pi
    lay(stems,p,height*.83,height*1.12,height*.83,palette[tile.n%2],0,a)
   }
   if(detail<.16){
    lay(rocks,p,scale*1.62,small?.009:scale*.4,scale,rand()<.5?0x938573:0x786b56,0,rand()*pi)
   }else if(detail<.49){
    lay(ground,p,.046+rand()*.102,.025,.089,small?0x967551:palette[tile.n%3],0,rand()*pi)
   }else if(!small&&detail>.926&&Math.hypot(X-923,Z-587)>21){
    const w=.17+rand()*.15
    lay(leaves,p,w,w*1.28,w,season===3?0x998443:season===2?0x9e8b42:0x668c43,0,rand()*pi)
   }
