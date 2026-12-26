export const atlasStyle=`
.cs-life canvas.local-map{cursor:zoom-in;pointer-events:auto}
.cs-life .direction{display:flex;position:absolute;top:194px;left:12px;align-items:center;gap:6px;max-width:80%;background:#102e2bec;border-radius:20px;box-shadow:0 2px 6px #15190f44;font-size:12px}
.cs-life .direction b{display:inline-block;color:#ffbf7e;font-size:17px;line-height:1}
.cs-life .direction[hidden],.cs-life .atlas[hidden]{display:none}
.cs-life .atlas{position:absolute;inset:0;z-index:10;display:grid;grid-template-columns:clamp(182px,20%,258px) minmax(0,1fr);grid-template-rows:auto minmax(0,1fr) auto;overflow:hidden;background:#11332f;color:#fcecc7;pointer-events:auto;isolation:isolate;line-height:1.4;touch-action:none}
.cs-life .atlas-top,.cs-life .atlas-foot{display:flex;align-items:center;gap:9px;grid-column:1/-1;padding:10px 15px;background:#102e2b}
.cs-life .atlas-top{border-bottom:1px solid #d5bb805c}
.cs-life .atlas-top strong{letter-spacing:4px;font:600 22px serif;color:#ffdf9e;white-space:nowrap}
.cs-life .atlas-top i{color:#abd0bd;font-size:12px;font-style:normal;margin-right:auto}
.cs-life .atlas-foot{border-top:1px solid #d5bb805c;min-height:60px}
.cs-life .atlas-foot div{flex:1;min-width:0}
.cs-life .atlas-foot strong{font:600 17px serif;color:#ffdb91}
.cs-life .atlas-foot small{display:block;color:#cadad0;white-space:normal;margin-top:3px}
.cs-life .atlas .primary{color:#163d34;background:#ffdd97;font-weight:600}
.cs-life .atlas button:disabled{opacity:.5;pointer-events:none}
.cs-life .atlas .index{display:flex;min-height:0;flex-direction:column;border-right:1px solid #e6ca82aa;background:linear-gradient(150deg,#1e4840,#0e2927);overflow:hidden}
.cs-life .atlas .index input{width:calc(100% - 20px);padding:8px;margin:10px;color:#fff4d8;background:#092522aa;cursor:text;user-select:text;min-width:0}
.cs-life .atlas input::placeholder{color:#aec6b8}
.cs-life .atlas-list{overflow-y:auto;scrollbar-width:thin;scrollbar-color:#658774 transparent;touch-action:pan-y;flex:1;padding:0 8px 10px;overscroll-behavior:contain}
.cs-life .atlas-list h4{padding:10px 6px 5px;color:#eac67e;border-top:1px solid #e1c78642;letter-spacing:2px;margin:6px 0 0;font:600 13px serif}
.cs-life .atlas-list button{display:flex;align-items:center;justify-content:space-between;width:100%;border:0;background:transparent;text-align:left;padding:7px 6px;color:#ffefd0;gap:5px}
.cs-life .atlas-list button small{color:#b6cfc3;font-size:11px}
.cs-life .atlas-list button:hover,.cs-life .atlas-list button.chosen{background:#e8c78824;color:#ffda8f}
.cs-life .atlas-view{position:relative;overflow:hidden;background:#baaf87;box-shadow:inset 0 0 16px #2c382b66}
.cs-life canvas.fu-map{position:absolute!important;inset:0;width:100%!important;height:100%!important;display:block;touch-action:none;cursor:grab;pointer-events:auto}
.cs-life canvas.fu-map:active{cursor:grabbing}
.cs-life .atlas-controls{position:absolute;right:9px;top:10px;display:grid;gap:4px}
.cs-life .atlas-controls button{font:600 20px system-ui;width:36px;height:36px;padding:0;box-shadow:0 2px 4px #2f231c44}
.cs-life .atlas-key{display:flex;align-items:center;gap:10px;position:absolute;bottom:7px;left:50%;transform:translateX(-50%);white-space:nowrap;border-radius:6px;background:#16332ce6;color:#ffedc5;padding:6px 10px;font-size:12px;pointer-events:none}
.cs-life .atlas-key b{color:#8fd7ff}
.cs-life .atlas-key em{font-style:normal;color:#ffab89}
@container(max-width:355px){
 .cs-life .stamp{font-size:10px;padding:2px}
 .cs-life .bar{gap:2px}
 .cs-life .bar button{font-size:11px;padding:3px}
}
@container(max-height:430px) or (max-width:700px){
 .cs-life .direction{top:124px;right:8px;left:auto;max-width:94%;font-size:11px;padding:4px 7px;min-height:26px}
 .cs-life .atlas{grid-template-columns:144px minmax(0,1fr)}
 .cs-life .atlas-top,.cs-life .atlas-foot{padding:4px 7px;gap:4px}
 .cs-life .atlas-top strong{letter-spacing:1px;font-size:16px}
 .cs-life .atlas-top i,.cs-life .atlas-key{display:none}
 .cs-life .atlas-top strong{margin-right:auto}
 .cs-life .atlas-foot{min-height:45px}
 .cs-life .atlas-foot strong{font-size:14px}
 .cs-life .atlas-foot small{font-size:10px}
 .cs-life .atlas .index input{margin:4px;width:calc(100% - 8px);padding:5px}
 .cs-life .atlas-list{padding:0 4px 6px}
 .cs-life .atlas-list button{padding:4px}
 .cs-life .atlas-controls{top:4px;right:4px}
 .cs-life .atlas-controls button{width:30px;height:30px}
}
@container(max-width:520px){
 .cs-life .atlas{grid-template-columns:minmax(0,1fr);grid-template-rows:auto minmax(0,1fr) auto}
 .cs-life .atlas .index{display:none}
 .cs-life .atlas .index.open{display:flex;position:absolute;left:0;top:42px;width:178px;bottom:53px;z-index:3}
 .cs-life .bar button{padding:3px 5px}
 .cs-life .atlas-foot{flex-wrap:wrap}
 .cs-life .atlas-foot div{flex-basis:100%}
}
@container(max-width:520px) and (min-height:540px){
 .cs-life .atlas{grid-template-rows:auto minmax(0,1.3fr) minmax(0,1fr) auto}
 .cs-life .atlas .index,.cs-life .atlas .index.open{grid-row:3;display:flex;position:static;width:auto;border:0;border-top:1px solid #d5bb805c}
 .cs-life .atlas .atlas-view{grid-row:2}
 .cs-life .atlas .index-toggle{display:none}
 .cs-life .atlas-list{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:2px 6px}
 .cs-life .atlas-list h4{grid-column:1/-1}
}
@container(min-width:521px){.cs-life .atlas .index-toggle{display:none}}
`
