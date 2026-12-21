extends RefCounted

# Opening population in people. These are scenario balance values, not census data.
# Unlisted towns start as villages. Only new campaigns read this table.
const OPENING={
	"190":{
		"n7":153000,"n5":122400,"cd":107100,
		"n14":91960,"jl":86240,"xy":80080,"wc":64240,"n18":77440,"n28":69520,"wj":77880,"sc":75680,"n12":65120,
		"n13":39375,"n10":41250,"n19":44250,"n3":38625,"cs":47625,"n17":40500,
		"n20":37800,"n21":31200,"n11":43200,"hz":44400,"n8":39600,"jy":43800,"kj":45000,"n9":41400,"gl":37200,"n4":39000,"n15":46800,"n26":33000
	},
	"196":{
		"n5":110700,"n14":107100,"cd":108900,
		"n8":79640,"jy":69080,"jl":88440,"xy":84040,"sc":81400,"wj":80960,"n18":75680,"n12":64680,"n28":69960,
		"n9":43125,"n3":40500,"hz":45375,"n17":42750,"cs":46875,"wc":38625,
		"n20":40800,"n21":33000,"n7":39000,"n10":45600,"n11":42000,"n13":44400,"n15":46800,"n19":39600,"n4":38400,"hf":40200,"gl":40800,"kj":45000
	},
	"228":{
		"n7":127800,"cd":114300,"jy":109350,
		"n5":92840,"n14":96360,"n8":89320,"jl":84480,"xy":82280,"sc":76560,"wj":86680,"n18":69960,"n28":73040,
		"hz":47250,"n20":49200,"cs":49875,"n15":49125,"wc":39000,"jz":41625,
		"n21":36600,"n3":44400,"n12":46200,"hf":46800,"n4":43800,"n10":40800,"n13":37200,"n17":40200,"nz":39000,"n9":41400,"n19":42600,"kj":45600
	}
}

static func population(year,c,cap):
	var towns=OPENING[year]
	if towns.has(c.id):return mini(cap,towns[c.id])
	# Stable variation across regions, independent of the player and random seed.
	return mini(cap,19000+int(cap*.025)+(c.p*73)%5500)
