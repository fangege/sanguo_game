// Cost is the price at the shop, never a resale quote.
const kits192={
 ax1:['铁斧',180,'axe',10,5],ax2:['钢斧',680,'axe',5,3],ax3:['精钢斧',2200,'axe',3,2],
 saw192:['双齿木锯',460,'axe',12,4,'每棵树多收 1 份木料'],
 pk1:['铁镐',220,'pick',12,5],pk2:['钢镐',800,'pick',6,3],pk3:['精钢镐',2600,'pick',3,2],
 hoe1:['铁锄',96,'hoe',0,1,'一次翻 1 垄'],hoe2:['钢锄',480,'hoe',0,1,'一次翻整亩 3 垄'],
 can1:['大水桶',80,'pail',0,1,'可装 6 垄水，每次浇 1 垄'],can2:['铁皮洒水壶',360,'pail',0,1,'可装 12 垄水，每次至多浇 2 垄'],
 sc1:['镰刀',120,'knife',0,0,'收获同垄所有成熟作物，仍可割草'],
 sc2:['精钢镰刀',580,'knife',0,0,'收获同亩所有成熟作物，仍可割草'],
 drill192:['木耧播种器',800,'seedbag',0,0,'拿种子时播一垄，自动跳过已种格'],
 line192:['青竹钓竿',320,'rod',20,4,'在芦苇塘垂钓']
}
const bites192={
 bun192:['笋丁包',15,24,3],cake192:['葱油饼',18,30,4],noodle192:['长沙米粉',26,44,2],
 tea192:['山泉擂茶',16,26,2],dry192:['烘鱼干',22,36,8],lotus192:['荷叶糯米鸡',32,55,3]
}
// Each keeper has a specific stand, speciality, bid list and greeting.
const stores192=[
 ['town','丰年米行','贺伯','粮','grain','rice wood veg egg bowl bun192','crop5 crop10','两人一日两份米，柴记得另备。',0xa4422c],
 ['town','春禾种铺','罗穗','种','seed','manure humus ash *','crop0 crop15 crop16','看天时下种，误了农时可惜。',0x397c51],
 ['town','田顺农具','唐老三','农','farm','hoe1 can1 sc1 hoe2 can2 drill192','bamboo','三垄正好一亩，试试这把钢锄。',0x236f73],
 ['posthorse','高桥铁作','雷师傅','铁','smith','ax1 pk1 ax2 pk2','rock','钢刃要过三遍水，手上才省力。',0x86342a],
 ['posthorse','驿路脚店','蒋嫂','食','inn','rice wood veg bowl cake192 eggs','crop1 crop11','赶路辛苦，带块葱油饼吧。',0x9b6227],
 ['posthorse','长途行栈','冯九','货','supply','log dryFruit chips189 milk189 mat184','log thatch','走长路，干粮最经放。',0x365679],
 ['eastfair','青篓菜行','田春','菜','veg','rice wood veg egg crop0 crop16 crop18','crop6 crop7 crop9','清早送到的好菜，多给你些钱。',0x44784c],
 ['eastfair','石磨粉馆','彭娘子','粉','noodle','bowl noodle192 greens tofu189 milk189','crop14 crop13','石磨磨浆，现烫米粉。',0xb45231],
 ['eastfair','蜜园果铺','夏桃','果','fruit','fruit berry pear honey sweet jam189','crop4 crop8 grape','刚摘的瓜果，我这里收得高。',0xaa4856],
 ['wan','麓溪木作','周木生','木','carpenter','log wood saw192 sc2 fence184 basket184','bamboo branch','换上木锯，多带一份木料回去。',0x9c5e28],
 ['wan','松风茶坊','顾清','茶','tea','rice veg bowl tea192 roastTea brew cake','teaLeaf osmanthus','上山前，喝碗新打的擂茶。',0x357571],
 ['wan','百草山行','石兰','药','herb','herb ear dryCap yam chestnut','herb winterCap autumnCap summerCap springCap','山菌、草药，挑好的留下。',0x585587],
 ['nport','湘江鱼市','江七','鱼','fish','fish clam dry192 soup','fish clam lotus','鲜鱼按尾收，河蚌按个算。',0x286680],
 ['nport','柳湾渔具','何篙','渔','tackle','line192 reed bamboo basket184','reed bamboo','竿子轻，收线也快。',0x33685a],
 ['nport','北埠货栈','邓掌柜','仓','depot','rice wood veg bowl log mat184 thatch','log fence184','码头修船，正缺一批木料。',0x926137],
 ['city','锦记布庄','苏锦','布','cloth','pack16 pack24 pack32','flowerWine fruitWine','扩布包，第二道起要等三个时辰。',0x95415d],
 ['city','百炼精工','鲁铁心','锻','fine','ax3 pk3 sc2','rock','精钢开刃，省下工夫早些归家。',0x374865],
 ['city','太平酒楼','许大厨','酒','diner','rice wood veg egg bowl lotus192 mushRice pumpCake189 flowerWine','fish crop12 crop4','荷叶裹着糯米鸡，趁热吃。',0xa43a2e]
].map(([town,title,who,sign,kind,stock,want,say,paint],i)=>({i,town,title,who,sign,kind,stock:stock.split(' '),want:want.split(' '),say,paint}))
const packs192={pack16:[16,180],pack24:[24,520],pack32:[32,1100]}
