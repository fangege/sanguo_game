extends Node3D
const Form=preload("res://game/sculpt.gd")
const Rank=preload("res://game/themes/medium.gd")
const Officer=preload("res://game/themes/gallery_rider.gd")
var rider
var banner
var phase
var detail=false

func build(hero,chief,dye):
	phase=abs(hero.hash()%570)*.01
	rider=Officer.new()
	if not rider.build(hero,dye):
		rider.free()
		rider=Rank.new()
		if not rider.build(5,[Vector3.ZERO],1.08,dye):
			rider.free()
			return false
	add_child(rider)
	if chief:
		var pole=Form.new()
		pole.bar(Vector3(-.43,1.6,-.58),Vector3(-.62,1.72,-.64),.05,"613e29")
		pole.bar(Vector3(-.62,1.67,-.64),Vector3(-.62,4.1,-.64),.035,"613e29")
		pole.bar(Vector3(-.62,4.08,-.64),Vector3(-.62,4.39,-.64),.085,"ecc279",.005)
		pole.add(self)
		banner=Node3D.new()
		add_child(banner)
		banner.position=Vector3(-.62,4.08,-.64)
		var silk=Form.new()
		for i in 10:
			for j in 10:
				var a=Vector3(-.127*i,-.126*j,0)
				var u=Vector3(-.127,0,0)
				var v=Vector3(0,-.126,0)
				var edge=i in [0,9] or j in [0,9] or abs(i-4.5)+abs(j-4.5)==3
				silk.quad(a,a+v,a+u+v,a+u,"ecc279" if edge else dye)
		silk.add(banner,"silk",preload("res://game/silk.gdshader"))
	return true

func animate(t,walking,action="",progress=0.):
	if rider is Officer:
		rider.pose(detail,t+phase,1. if walking else 0.,0.,0.,action,progress)
	else:
		rider.pose(detail,t+phase,1. if walking else 0.,0.,0.)
	if banner:banner.rotation.y=.33+.27*sin(t*4.+phase)
