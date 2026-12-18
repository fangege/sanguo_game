extends RefCounted
# Presentation data consumed by Warfield and Frontier. No simulation or AI.
const SPAN=14.5
var units=[]
var factions
var siege
var post
var gate
var gate_max
var barrier
func lane(p):
	return clampf(roundf(p.y/29.)*29.,-29.,29.)
func middle(id):
	return 0. if not id else signf(id)*(6.+(absi(id)-.5)*SPAN)
class Fighter:
	var id:int
	var side:int
	var branch=0
	var role=0
	var allied=false
	var hero=""
