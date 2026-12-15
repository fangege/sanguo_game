const fs=require('fs'),{createCanvas,loadImage}=require('@napi-rs/canvas')
async function make(){
 const faces=await loadImage('art/faces.png')
 function layer(w,h){let canvas=createCanvas(w,h),g=canvas.getContext('2d');g.imageSmoothingQuality='high';return g}
 function write(g,name){let c=g.canvas,b=g.getImageData(0,0,c.width,c.height).data
 for(let i=0;i<b.length;i+=4){let t=b[i];b[i]=b[i+2];b[i+2]=t}
 fs.writeFileSync('out/'+name,Buffer.from(b))}
 let g=layer(1280,320);for(let i=0;i<4;i++)g.drawImage(faces,i%2*627+3,(i>>1)*627+3,621,621,320*i,0,320,320);write(g,'portraits')

}
make().catch(e=>{console.error(e);process.exitCode=1})
