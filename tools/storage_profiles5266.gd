extends SceneTree
func _initialize():
 var s=load("res://game/strategy/campaign.gd").new()
 for year in ["190","196","228"]:
  s.reset("wei" if year=="228" else "ma",year)
  for c in s.cities.values():
   var d=s.corps.db.cities[c.id]
   print(JSON.stringify([year,c.id,c.title,c.type,c.level,d.get("agri"),d.horses,d.iron,d.wood,s.freight.limits(s,c),s.freight.assets(c)]))
 quit()
