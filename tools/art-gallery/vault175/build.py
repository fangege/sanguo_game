"""Upgrade a verified private V1.74.0 file without including its assets here."""
from pathlib import Path
import sys,json,hashlib
root=Path(__file__).resolve().parent
def snippet(k):return (root/(k+'.js')).read_text().rstrip()
origin='2f3aac9ef8b575b88768fa75ac3c9d02d87ac04c463f971e1cc56033ba080fb0'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.74.0')
    lines=body.split('\n')
    changes={}
    def line(i,t):changes[i]=t
    def sub(i,a,b):
        old=changes.get(i,lines[i-1])
        if old.count(a)!=1:raise ValueError((i,a))
        changes[i]=old.replace(a,b)
    def before(i,txt):line(i,txt+'\n'+changes.get(i,lines[i-1]))
    before(12,"  if(!Number.isSafeInteger(s.savings)||s.savings<0)s.savings=0")
    sub(391,'cash:s.cash,','cash:s.cash,savings:s.savings,')
    sub(464,'全部铜钱','全部随身铜钱')
    sub(502,'Number.isInteger(n)&&n>0&&n<1000',"Number.isSafeInteger(n)&&n>0&&(op==='coins'||n<1000)")
    before(512,snippet('vault'))
    sub(685,'if(s.cash!==start)',"if(op!=='coins'&&s.cash!==start)")
    sub(1993,'return x?.rev===159','return x?.rev===159&&Number.isSafeInteger(x.cash)&&x.cash>=0&&(x.savings===undefined||Number.isSafeInteger(x.savings)&&x.savings>=0&&Number.isSafeInteger(x.cash+x.savings))')
    sub(2049,'你只有','随身只有')
    sub(2049,'钱会丢光','随身钱会丢光')
    sub(2050,'交出全部 ','交出随身 ')
    sub(2328,"id==='jar'&&!home","(id==='jar'||id==='vault')&&!home")
    sub(2331,"let jar=", "let vault=id==='vault',jar=")
    sub(2344,"jar?'':'current'","jar||vault?'':'current'")
    sub(2344,"+'</div>'"," +button(icon('cash')+'钱箱',':vault',vault?'current':'')+'</div>'")
    before(2345,snippet('panel'))
    before(2387,snippet('controls'))
    before(2555,(root/'vault.css').read_text().rstrip())
    sub(2638,"'家仓　米 '","'钱箱 '+s.savings+' 文　·　家仓　米 '")
    sub(2642,"b('查看米缸','jar')","b('查看米缸','jar'),b('钱箱',':vault')")
    sub(2675,"case 'bag':","case 'vault':case 'bag':")
    sub(2696,"tip('精力 '","tip('随身 '+money()+'　钱箱 '+s.savings+' 文　精力 '")
    sub(2696,"+d.cash+'文'","+'随身 '+d.cash+' 文'+(Number.isSafeInteger(d.savings)?'　钱箱 '+d.savings+' 文':'')")
    sub(2700,"line('冬末余钱',money())","line('冬末余钱',(s.cash+s.savings)+' 文'+tip('随身 '+money()+'　钱箱 '+s.savings+' 文'))")
    before(3138,"  if(e.target?.id==='coinCount'&&e.key!=='Escape'){e.stopImmediatePropagation();return}")
    edits=sorted(changes.items())
    for i,line_text in edits:lines[i-1]=line_text
    return (text[:start]+'\n'.join(lines)+text[end:]).replace('V1.74.0','V1.75.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
