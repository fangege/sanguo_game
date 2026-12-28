extends SceneTree
func _initialize():
 var s=load("res://game/strategy/campaign.gd").new()
 for year in ["legacy","190","196","228"]:
  for side in s.eras.campaigns[year].starts:
   s.reset(side,year)
   print(year," ",side," ",s.armies[0].men+s.armies[1].men," ",s.economy.funds[side]," ",s.cities[s.home()].pool.size())
 print(s.economy.rules.ai)
 quit()
