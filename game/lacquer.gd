extends RefCounted
# Monochrome emblems on a 24-unit grid. Generated once per distinct size.
const GLYPHS={
"战局":"M4 21V3m0 2Q8 1 13 4T21 4v10q-4 3-9 0t-8 1M8 8l3 2 4-2",
"郡府":"M2 9Q9 7 12 3q3 4 10 6L19 11H5ZM4 18h16M2 21h20M6 11v7m4-7v7m4-7v7m4-7v7",
"连行":"M3 5l8 7-8 7M12 5l8 7-8 7",
"结束回合":"M4 7h10l-3-3m3 3-3 3M20 17H10l3-3m-3 3 3 3M18 6a8 8 0 0 1 2 7M6 18a8 8 0 0 1-2-7",
"帮助":"M10 9a2.7 2.7 0 1 1 4 2.4q-2 1-2 2.6M12 17v.3M12 2a10 10 0 1 0 .01 0Z",
"待命队":"M3 11l3-2 1-4 3 2 4-4 5 2-1 4 3 6-3 2-4-3-2 2 3 5H4q-1-6 5-10M15 9h.5M4 18h9",
"告急":"M3 17h18l-2-3V10a7 7 0 0 0-14 0v4ZM10 20q2 3 4 0M12 1v2M2 9l1-4M22 9l-1-4",
"回看":"M7 3h13v15a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3v-2h11v2a3 3 0 0 0 3 3M7 16V3M10 7h7M10 11h5",
"前线":"M12 5a7 7 0 1 1-.01 0ZM2 12h5m10 0h5M12 2v5m0 10v5M12 10l2 2-2 2-2-2Z",
"军务":"M5 3h14v18H5ZM9 3v18M12 8h4m-4 4h4m-4 4h3",
"分类/3":"M2 12Q12-2 22 12 12 26 2 12ZM12 8a4 4 0 1 0 .01 0Z",
"停止":"M12 2a10 10 0 1 0 .01 0ZM9 8v8m6-8v8",
"驻扎":"M3 20L15 3M21 20L9 3M2 20h20M8 20l4-8 4 8M5 15h14",
"入城":"M3 20V9L1 7q7 0 11-5 4 5 11 5l-2 2v11M3 9h18M8 20v-4a4 4 0 0 1 8 0v4M1 20h22",
"武将":"M6 10V8a6 6 0 0 1 12 0v2M4 11q8-3 16 0M9 11v3l3 3 3-3v-3M7 14l-5 3 1 4h18l1-4-5-3M9 21l-3-4m9 4 3-4M12 2v4",
"军报":"M4 4h16v16H4ZM4 5l8 8 8-8M4 19l6-8m10 8-6-8M9 16h6",
"全图":"M2 6l7-3 6 3 7-3v15l-7 3-6-3-7 3ZM9 3v15m6-12v15M5 11l2-1m10 3 2-1",
"金":"M12 3a9 9 0 1 0 .01 0ZM9 9h6v6H9Z",
"粮":"M12 22V6l-2-2 2-3 2 3-2 3M12 12Q5 12 5 6q6 1 7 6Zm0 0q7 0 7-6-6 1-7 6ZM12 19q-8 0-8-6 6 1 8 6Zm0 0q8 0 8-6-6 1-8 6Z",
"收起":"M5 15l7-7 7 7","展开":"M5 9l7 7 7-7","关闭":"M5 5l14 14M5 19L19 5",
"上一页":"M15 5l-7 7 7 7","下一页":"M9 5l7 7-7 7",
"敌情":"M3 13l3-7h12l3 7-3 5H6ZM9 10h6m-6 4h6M12 3v3m0 12v3",
"出征":"M5 20L20 5m-9 0h9v9M4 14l6 6",
"保存":"M4 4h13l3 3v13H4ZM8 4v6h8V4M8 20v-6h8v6",
"补给":"M3 7l9-4 9 4v10l-9 4-9-4ZM3 7l9 4 9-4M12 11v10"
}
var cache={}
var pack={}
func source(key,w,h):
	var base='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" '%[w,h]
	if GLYPHS.has(key):
		return base+'viewBox="0 0 24 24"><path d="'+GLYPHS[key]+'" fill="none" stroke="white" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>'
	var svg=base+'>'
	var shades={
		"rail":["#172b32","#0a161e"],"panel":["#1c343b","#0e1d25"],"pane":["#182e36","#0c1a22"],
		"normal":["#354951","#263942"],"jade":["#29615e","#19403f"],"select":["#376860","#244849"],
		"primary":["#c14e35","#85291f"],"quiet":["#223740","#192c34"],"key":["#ffffff","#dceaf2"],
		"banner":["#9c3a29","#63231a"],"chip":["#ffffff","#f2eada"],"tip":["#263a42","#13242d"]
	}
	if pack and pack.mode!=0 and key not in ["key","chip"]:
		var kind="primary" if key in ["banner","primary"] else "active" if key in ["jade","select"] else "button" if key=="normal" else "panel"
		shades[key]=["#"+pack[kind][0],"#"+pack[kind][1]]
	var c=shades[key]
	var flat=key in ["rail","pane"]
	var accent=key in ["primary","banner"]
	var radius=0 if flat else 4 if key in ["key","chip"] else 9 if key in ["panel","tip"] else 6
	if pack and pack.mode==3:
		return svg+'<rect width="%d" height="%d" fill="%s"/><path d="M0 2 H%d M2 0 V%d" stroke="%s" stroke-width="3"/><path d="M0 %d H%d V0" fill="none" stroke="#091733" stroke-width="3"/></svg>'%[w,h,c[0],w,h,"#"+pack.edge,h-2,w-2]
	if pack and pack.mode in [2,4]:radius=2
	svg+='<defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="'+c[0]+'"/><stop offset="1" stop-color="'+c[1]+'"/></linearGradient></defs>'
	svg+='<rect x="0" y="0" width="%d" height="%d" rx="%d" fill="url(#a)"/>'%[w,h,radius]
	if pack and pack.mode==4 and key not in ["key","chip"] and w>=25 and h>=18:
		# Chiselled stone panels, burnished brass rails and inlaid cabochons.
		svg+='<defs><linearGradient id="metal" x1="0" x2="1" y1="0" y2=".22"><stop offset="0" stop-color="#80522f"/><stop offset=".24" stop-color="#ffe6aa"/><stop offset=".48" stop-color="#966135"/><stop offset=".79" stop-color="#f8d087"/><stop offset="1" stop-color="#68442b"/></linearGradient></defs>'
		if key in ["panel","rail","pane","tip"]:
			for j in range(9,h,19):
				var x=(j*31)%w
				svg+='<path d="M%d %d l17 -5 13 3 21 -6 15 2 17 -4" stroke="#f4d8ac" stroke-opacity=".068" fill="none"/>'%[x-42,j]
				svg+='<path d="M%d %d l17 -5 13 3 21 -6" stroke="#080e13" stroke-opacity=".34" fill="none"/>'%[x-42,j+1]
			if w>140 and h>54:
				for x in [9,w-9]:
					for j in range(28,h-24,24):
						svg+='<path d="M%d %d l4 5 -4 5 -4 -5 Z" fill="#141b25" stroke="#ba9052" stroke-width=".8" opacity=".58"/>'%[x,j]
		else:
			for j in range(4,h-3,4):
				svg+='<path d="M5 %d h%d" stroke="#ffe8b5" stroke-width=".6" stroke-opacity=".095"/>'%[j,w-10]
		svg+='<rect x="4" y="4" width="%d" height="%d" rx="1" stroke="url(#metal)" stroke-width="1.3" fill="none"/>'%[w-8,h-8]
		if w>=140 and h>=36:
			svg+='<path d="M%d 2 l9 5 9 -5 -9 1 Z" fill="#ffda91"/>'%[w/2-9]
		svg+='<rect x="1" y="1" width="%d" height="%d" rx="3" stroke="#251811" stroke-width="2" fill="none"/>'%[w-2,h-2]
		svg+='<path d="M3 %d V3 H%d" fill="none" stroke="#f5c77a" stroke-width="1.6" stroke-opacity=".72"/>'%[h-4,w-4]
		svg+='<path d="M3 %d H%d V3" fill="none" stroke="#754d2c" stroke-width="2"/>'%[h-3,w-3]
		for x in [0,w]:
			for y in [0,h]:
				svg+='<g transform="translate(%d %d) scale(%d %d)"><path d="M1 1 H13 L9 5 L5 9 L1 13 Z" fill="url(#metal)" stroke="#fcd682" stroke-width=".8"/><circle cx="4" cy="4" r="1.65" fill="#225155"/><circle cx="3.6" cy="3.5" r=".8" fill="#ffdc86"/></g>'%[x,y,1 if x==0 else -1,1 if y==0 else -1]
		return svg+'</svg>'
	if key in ["pane","panel","rail"] or accent:
		var n=6 if accent else 10
		var span=minf(w,330)
		for j in n:
			var y=h-1-j*3
			svg+='<path d="M%d %d q%d -29 %d -13 t%d -7 t%d -2" fill="none" stroke="#e7ca91" stroke-width="0.8" stroke-opacity="0.09"/>'%[w-span,y,span*.19,span*.33,span*.34,span*.315]
	if accent:
		svg+='<rect x="2.5" y="2.5" width="%d" height="%d" rx="4" stroke="#efbd76" stroke-opacity=".68" fill="none"/>'%[w-5,h-5]
	elif key not in ["key","chip","quiet"] and not flat:
		svg+='<path d="M8 .7H%d" stroke="white" stroke-opacity=".15"/>'%(w-8)
	return svg+'</svg>'
func get_skin(key,w,h):
	var id="%s-%d-%d"%[key,w,h]
	if not cache.has(id):
		var img=Image.new()
		var ok=img.load_svg_from_string(source(key,w,h),2.0 if w<380 else 1.0)
		assert(ok==OK,id)
		cache[id]=ImageTexture.create_from_image(img)
	return cache[id]
