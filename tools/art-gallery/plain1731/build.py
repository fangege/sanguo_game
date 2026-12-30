"""Remove the patrol overlay from the private V1.73.0 build."""
from pathlib import Path
import hashlib,json,sys
origin='42ba4488f0345c088020f9d8829b336ab88307ab253c94f6656a3adcbca05202'
def patch(text):
    start=text.index('function Winter(){')
    end=text.index(')({scene:lm',start)
    body=text[start:end]
    if hashlib.sha256(body.encode()).hexdigest()!=origin:raise ValueError('Expected original V1.73.0')
    lines=body.split('\n')
    # Legend CSS, map renderer and legend markup. Keep all encounter rules.
    edits=[(i,'') for i in [1922,1923,1924,*range(2515,2549),2895]]
    edits.append((2872,lines[2871].replace('grove:true,riskLayer,','grove:true,')))
    for i,value in edits:lines[i-1]=value
    hook='window.__ice?.riskLayer?.(v);'
    if text[:start].count(hook)!=1:raise ValueError('Unexpected atlas')
    result=(text[:start].replace(hook,'')+'\n'.join(lines)+text[end:]).replace('V1.73.0','V1.73.1')
    if any(k in result for k in ['riskLayer','masks173','patrol173']):raise ValueError('Unexpected overlay')
    return result,edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    result,edits=patch(Path(source).read_bytes().decode())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    else:
        if Path(dest).resolve()==Path(source).resolve():raise ValueError('Choose a new file')
        Path(dest).write_bytes(result.encode())
