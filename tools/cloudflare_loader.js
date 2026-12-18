// Restore the Godot response in order. Fetch up to three pieces ahead.
const sgManifest = MANIFEST;
async function sgPart(path) {
  const digest = path.split('/').pop().split('.')[0];
  for (let attempt=0;attempt<3;attempt++) {
    const abort=new AbortController();
    const deadline=setTimeout(()=>abort.abort(),60000);
    try {
      const r=await fetch(path,{cache:attempt?'reload':'default',signal:abort.signal});
      if (!r.ok) throw Error('HTTP '+r.status);
      const data=await r.arrayBuffer();
      const hash=await crypto.subtle.digest('SHA-256',data);
      if(Array.from(new Uint8Array(hash),x=>x.toString(16).padStart(2,'0')).join('')!==digest)
        throw Error('资源校验失败');
      return new Uint8Array(data);
    } catch(err) {
      if(attempt===2)throw Error('游戏资源加载失败，请检查网络后刷新页面。'+err.message);
      await new Promise(resolve=>setTimeout(resolve,500*(attempt+1)));
    } finally {clearTimeout(deadline)}
  }
}
async function sgFetch(file) {
  const parts=sgManifest[file];
  if(!parts)return fetch(file);
  if(!globalThis.DecompressionStream || !globalThis.crypto?.subtle)
    throw Error('请使用支持解压的新版浏览器，通过 HTTPS 打开游戏。');
  let next=0;
  const buffer=[];
  let stream=new ReadableStream({
    async pull(c){
      while (buffer.length<3 && next<parts.length)
        buffer.push(sgPart(parts[next++]).catch(error=>({error})));
      const data=await buffer.shift();
      if(data.error)throw data.error;
      c.enqueue(data);
      if(!buffer.length)c.close();
    }
  });
  const wasm=file.endsWith('.wasm');
  if(wasm)stream=stream.pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream,{headers:{'Content-Type':wasm?'application/wasm':'application/octet-stream'}});
}
