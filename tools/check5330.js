const fs=require("fs"),vm=require("vm"),assert=require('node:assert/strict')
const src=fs.readFileSync("dist/M5.33.0-交互辖区图.html",'utf8')
const nodes={}
for(let [,k] of src.matchAll(/ id="([^"]+)"/g))nodes[k]={style:{},classList:{toggle(){}},opts:[],add(v){this.opts.push(v)},value:""}
nodes.year.value='190'
const paths=[...src.matchAll(/data-p="(\d+)" data-c="(\d+)" d="[^"]+" fill="([^"]+)"/g)].map(([,p,c,fill])=>({dataset:{p,c},fill,getAttribute(a){return this[a]},setAttribute(a,x){this[a]=x}}))
const labels=[...src.matchAll(/<text [^>]*>([^<]+)<\/text>/g)].map(([,textContent])=>({textContent}))
const doc={getElementById:k=>nodes[k],querySelectorAll:q=>paths,querySelector:q=>({style:{},querySelectorAll:q=>labels})}
vm.runInNewContext(src.split('<script>')[1].split('</script>')[0],{document:doc,Option:function(t,x){this.text=t;this.value=x}})
assert.equal(paths.length,1207);assert.equal(nodes.city.opts.length,61)
for(let y of ['190','196','228']){
 nodes.year.value=y;nodes.year.onchange()
 for(let p of paths){nodes.cells.onpointerover({target:p});assert.ok(!nodes.detail.textContent.includes('undefined'));assert.ok(nodes.detail.textContent.includes(y))}
}
nodes.demo.onclick()
assert.equal(new Set(paths.map(p=>p.fill)).size,4)
for(let p of paths.filter(x=>x.dataset.p==x.dataset.c)){
 nodes.cells.onclick({target:p})
 assert.equal(nodes.city.value,p.dataset.c)
 assert.ok(paths.every(z=>z.opacity===(z.dataset.c===p.dataset.c?1:.18)))
 nodes.cells.onclick({target:p})
 assert.equal(nodes.city.value,"")
}
nodes.plus.onclick(); nodes.minus.onclick();nodes.reset.onclick()
console.log('PASS 3621'+' inspections, 61 filters, 4 colors, zoom and reset')
