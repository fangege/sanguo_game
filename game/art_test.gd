extends RefCounted
const MediumMount=preload("res://game/themes/medium_mount.gd")
func check(g):
	g.begin("shu")
	g.distance=21
	g.zoom=21
	g.camera(1.)
	var w=g.world
	w.update(.0,g.cam.position)
	var pair=w.local_lod.hz
	var town=pair[0].global_position
	assert(pair[1].visible and not pair[2].visible)
	assert(w.staging_area(g.location(g.sim.armies[0])))
	w.update(.1,town+Vector3.UP*75)
	assert(not pair[1].visible and pair[2].visible)
	w.update(.2,town+Vector3.UP*20)
	assert(pair[1].visible and not pair[2].visible)
	var seen={}
	for c in g.sim.cities.values():
		if c.id in w.catalog:continue
		assert(is_finite(w.facing(c)))
		if seen.has(c.type):continue
		seen[c.type]=true
		var m=preload("res://game/citadel.gd").new().make(c.type,c.level,0,true)
		var far=preload("res://game/citadel.gd").new().make(c.type,c.level,0,false)
		assert(m.surface_get_array_len(0)>far.surface_get_array_len(0))
		assert(m.get_aabb().size.y>2 and m.get_aabb().size.is_finite())
		for n in m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:assert(n.is_finite())
	assert(seen.has_all(["city","gate","port"]))
	var riders=w.mounts[0]
	assert(riders.get_child_count()==3)
	for r in riders.get_children():
		if r is MediumMount:
			assert((r.rider is MediumMount.Officer or r.rider.role==5) and (r.banner!=null)==(r.get_index()==0))
			r.animate(0,false)
			assert(r.rider.last_motion.y==0.)
			r.animate(.31,true)
			assert(r.rider.last_motion.y==1.)
			if r.rider is MediumMount.Officer:
				assert(r.rider.mesh.get_meta("model_id")==r.rider.model_id)
			else:assert(r.rider.near_mesh.surface_get_array_index_len(0)>0)
			continue
		assert(r.bones.size()==4 and (r.banner!=null)==(r.get_index()==0))
		r.animate(0,false)
		var i=r.bones[0][0]
		var idle=r.skeleton.get_bone_pose_rotation(i)
		r.animate(.31,true)
		assert(not idle.is_equal_approx(r.skeleton.get_bone_pose_rotation(i)))
		assert(r.cape.get_child(0).mesh.surface_get_array_len(0)>1000)
	print("PASS artwork city port gate LOD formation horse trot cloth")
