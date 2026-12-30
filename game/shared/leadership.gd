extends RefCounted
# Morale is transient. Do not change army campaign morale, troop limits or auto odds.
const START=70.
const Corps=preload("res://game/corps.gd")
static func effective(data):
	return 0 if data.get("injured",false) else clampi(data.get("lead",70),0,120)

static func points(lead,primary,relief):
	return maxf(0.,mini(120,lead)-40)*.2*(.25 if relief else 1. if primary else .5)

static func bonus(lead,direct,rank=0):
	var base=clampi(lead-40,0,80)*(1. if direct else .5)
	var k=clampi(rank,0,4) if direct else 0
	return Vector2(Corps.ATTACK[k]+base*.4,Corps.DEFENSE[k]+base*.3)

static func adjust(value,delta,lead=0):
	var loss_scale=1.-clampi(lead-40,0,80)*.005
	return clampf(value+delta*(loss_scale if delta<0 else 1.),0.,100.)

static func percent(value):
	if value>=90:return 10
	if value>=70:return 0
	if value>=50:return -10
	if value>=30:return -20
	if value>0:return -35
	return -100

static func factor(value):
	return 1.+percent(value)*.01

static func tint(value):
	return Color("74edd2") if value>=70 else Color("ffcb64") if value>=50 else Color("ff7466")
