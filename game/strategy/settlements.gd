extends RefCounted

# Opening population in thousands. These are scenario balance values, not census data.
# Unlisted towns start as villages. Only new campaigns read this table.
const OPENING={
	"190":{
		"n7":340,"n5":272,"cd":238,
		"n14":209,"jl":196,"xy":182,"wc":146,"n18":176,"n28":158,"wj":177,"sc":172,"n12":148,
		"n13":105,"n10":110,"n19":118,"n3":103,"cs":127,"n17":108,
		"n20":63,"n21":52,"n11":72,"hz":74,"n8":66,"jy":73,"kj":75,"n9":69,"gl":62,"n4":65,"n15":78,"n26":55
	},
	"196":{
		"n5":246,"n14":238,"cd":242,
		"n8":181,"jy":157,"jl":201,"xy":191,"sc":185,"wj":184,"n18":172,"n12":147,"n28":159,
		"n9":115,"n3":108,"hz":121,"n17":114,"cs":125,"wc":103,
		"n20":68,"n21":55,"n7":65,"n10":76,"n11":70,"n13":74,"n15":78,"n19":66,"n4":64,"hf":67,"gl":68,"kj":75
	},
	"228":{
		"n7":284,"cd":254,"jy":243,
		"n5":211,"n14":219,"n8":203,"jl":192,"xy":187,"sc":174,"wj":197,"n18":159,"n28":166,
		"hz":126,"n20":82,"cs":133,"n15":131,"wc":104,"jz":111,
		"n21":61,"n3":74,"n12":77,"hf":78,"n4":73,"n10":68,"n13":62,"n17":67,"nz":65,"n9":69,"n19":71,"kj":76
	}
}

static func population(year,c,cap):
	var towns=OPENING[year]
	if towns.has(c.id):return mini(cap,1000*towns[c.id])
	# Stable variation across regions, independent of the player and random seed.
	return mini(cap,14000+int(cap*.025)+(c.p*73)%4800)
