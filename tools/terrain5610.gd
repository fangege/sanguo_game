extends SceneTree
const T=preload("res://game/shared/terrain.gd")
const B=preload("res://game/hex/board.gd")
func _initialize():
 call_deferred("run")
func run():
 var s=preload("res://game/strategy/campaign.gd").new()
 var counts=[0,0,0,0,0,0]
 for p in s.cells.size():counts[s.terrain_at(p)]+=1
 assert(counts.slice(0,4).min()>0)
 for t in 4:
  var scores=[]
  for k in 7:
   var mix=[0,0,0,0,0,0,0]
   mix[k]=10
   scores.append(T.score(mix,t))
  assert(scores[4]>scores[5] and scores[5]>scores[0] and scores[0]>scores[6])
  assert(T.WATER>scores[4]/T.ROAD)
  assert(is_equal_approx(T.score([10,0,0,0,10,0,0],t),scores[0]))
  print("TERRAIN ",T.NAMES[t]," ",scores)
 for y in ["190","196","228"]:
  s.reset("wei",y)
  var req=s.encounter.build(s,true)
  for kind in 4:
   req.ground=kind
   req.ground_seed=177
   req.waterway=false
   var b=B.new(req)
   assert(b.land.values().has(T.NAMES[kind]))
   assert(not b.land.values().has("浅河"))
   assert(b.land==B.new(req).land)
   for u in b.units.values():assert(b.land[u.p]!="山峰")
   var n=0
   while b.winner<0 and n<2000:
    b.brain.step(b)
    n+=1
   assert(b.winner>=0)
   print("BATTLE ",y," ",T.NAMES[kind]," turns ",b.turn," steps ",n)
  req.waterway=true
  assert(B.new(req).land.values().has("浅河"))
  for a in s.armies.values():
   assert(is_equal_approx(s.sailing(a),26.4))
   var targets=s.links[a.p].filter(func(p):return s.legal(p) and not s.hostile(p))
   if targets:
    var r=s.path(a.p,targets[0],a.side,s.march_mix(a))
    assert(r)
 # Render-resource smoke: newly generated marsh has no river material.
 var req=s.encounter.build(s,true)
 req.ground=3
 req.ground_seed=177
 req.waterway=false
 var b=B.new(req)
 var stage=preload("res://game/hex/stage.gd").new()
 root.add_child(stage)
 stage.setup(b)
 var scene=preload("res://game/hex/scene.gd").new()
 scene.stage=stage
 scene.reset(b)
 stage.update_units(scene)
 assert(stage.terrain.river==null and stage.terrain.wetland.size()>0)
 stage.free()
 print("PASS terrain5610 ",counts)
 quit()
