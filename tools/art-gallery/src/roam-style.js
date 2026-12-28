export const sheet=`
.view-surface:has(.cs-life:not([hidden]))~.top,.view-surface:has(.cs-life:not([hidden]))~.wall-eras,.view-surface:has(.cs-life:not([hidden]))~.foot,.view-surface:has(.cs-life:not([hidden]))~.side,body:has(#land .cs-life:not([hidden]))>header,body:has(#land .cs-life:not([hidden]))>footer{display:none!important}
.cs-life{position:absolute;inset:0;pointer-events:none;z-index:6;color:#fff4d4;font:13px/1.5 system-ui,sans-serif;container-type:size;text-align:left;user-select:none;--jade:#12332fee;--brass:#f1ce84;--edge:1px solid #f5d89445}
.cs-life *{box-sizing:border-box}
.cs-life button,.cs-life select,.cs-life input{pointer-events:auto;font:inherit;color:inherit;cursor:pointer;touch-action:manipulation;white-space:nowrap;letter-spacing:0;border-radius:6px;border:var(--edge);background:#193b36f2;padding:6px 10px;min-height:32px}
.cs-life button:hover,.cs-life button:active,.cs-life button.chosen{color:#162e2a;background:#ffe1a4}
.cs-life .bar,.cs-life .pad,.cs-life .task,.cs-life .hint,.cs-life .actions,.cs-life .book,.cs-life .toast{position:absolute}
.cs-life .bar,.cs-life .actions,.cs-life .task{display:flex;align-items:center;gap:5px}
.cs-life .bar{top:12px;left:12px;right:12px}
.cs-life canvas.local-map{display:block;position:absolute;left:13px;top:66px;width:118px!important;height:118px!important;border-radius:50%;border:2px solid #e5d2a3;box-shadow:0 2px 6px #15190f66;opacity:.94;pointer-events:none}
.cs-life .seal{font:600 19px serif;letter-spacing:2px;color:var(--brass)}
.cs-life .stamp,.cs-life .task,.cs-life .book,.cs-life .toast{background:var(--jade);border:var(--edge);border-radius:10px;padding:8px 13px;box-shadow:0 3px 12px #0b211f29}
.cs-life .stamp{margin-right:auto;display:flex;gap:12px;align-items:center;font-variant-numeric:tabular-nums}
.cs-life .task{left:12px;bottom:15px;flex-direction:column;align-items:flex-start;max-width:48%;gap:1px}
.cs-life .task strong{color:var(--brass);font-size:15px}
.cs-life .hint{left:50%;transform:translateX(-50%);top:66px;background:#102921bb;padding:4px 12px;border-radius:24px;white-space:nowrap}
.cs-life .actions{right:12px;bottom:15px;max-width:50%;justify-content:flex-end;flex-wrap:wrap}
.cs-life .actions button[hidden]{display:none}
@container(max-width:570px){.cs-life .actions{max-width:calc(100% - 112px)}}
.cs-life .actions button{min-height:40px}
.cs-life .actions button:last-child{background:#ffdf9f;color:#19352e;font-weight:bold}
.cs-life.indoors canvas.local-map,.cs-life:has(.book:not([hidden])) canvas.local-map{display:none}
.cs-life .book{z-index:2;pointer-events:auto;top:58px;right:12px;max-height:calc(100% - 70px);overflow:auto;width:min(365px,94%);padding:14px;touch-action:pan-y}
.cs-life .book h3{margin:0 0 7px;font:600 18px serif;color:var(--brass);letter-spacing:2px}
.cs-life .book section{display:flex;gap:5px;flex-wrap:wrap;margin:7px 0 13px}
.cs-life .book select,.cs-life .book input{width:100%;accent-color:#e4b760}
.cs-life .book select{background:#284e45}
.cs-life .book small{color:#d7dfcd;font-size:12px;line-height:1.75;letter-spacing:0}
.cs-life .toast{left:50%;bottom:87px;width:max-content;max-width:81%;transform:translateX(-50%);color:var(--brass);text-align:center}
.cs-life .pad{display:none;pointer-events:auto;width:95px;height:95px;left:16px;bottom:14px;border:1px solid #fcf1d48a;border-radius:50%;background:#10292155;touch-action:none}
.cs-life .pad i{position:absolute;left:30px;top:30px;width:33px;height:33px;border-radius:50%;background:#f8dfaed9;border:1px solid #fff}
@media(pointer:coarse){.cs-life .pad{display:block}.cs-life .task{bottom:118px}}
@container(max-width:570px) or (max-height:430px){
 .cs-life canvas.local-map{left:auto;top:48px;right:9px;width:72px!important;height:72px!important}
 .cs-life{font-size:12px}.cs-life .bar{top:6px;left:5px;right:5px;gap:3px}
 .cs-life .stamp{gap:4px;padding:6px}.cs-life .seal{display:none}
 .cs-life .task{bottom:auto;top:46px;left:6px;padding:4px 9px;max-width:95%}
 .cs-life .task strong{font-size:12px}
 .cs-life .task span,.cs-life .hint{display:none}
 .cs-life.country .task span{display:block;font-size:10px}
 .cs-life .pad{display:block;width:82px;height:82px;left:9px;bottom:10px}
 .cs-life .pad i{top:23px;left:23px}
 .cs-life .actions{right:8px;bottom:9px}
 .cs-life button{padding:4px 7px;font-size:12px}
 .cs-life .book{top:45px;right:5px;max-height:calc(100% - 50px)}
 .cs-life .toast{bottom:58px}
}
`
