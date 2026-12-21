extends "res://game/hex/themes/jade.gd"
# The picture is used for the silk borders. All land, figures and crossings remain 3D.
func _init():
	wash_shader=preload("res://game/hex/themes/silk.gdshader")
	sky=Color("ecdfbd")
	sun=Color("ffeed7")
	sun_power=.68
	ambient=.69
	backing=Color("163b39fa")
	side_ink=[Color("104670"),Color("883227")]
	dyes=["1258a9","cd3023"]
	flags=["164c91","b72d1c"]
	grid_tint=Color("51463152")
	move_fill=Color("3b929d35")
	move_line=Color("fff4c5")
	target_line=Color("da3314")
	turn_color=Color("9b3925")
	turn_hover=Color("c24a28")

func decorate(t,ground):
	preload("res://game/hex/themes/scroll_land.gd").new().paint(t,ground)

func light_edges(_h):
	pass

func silk(h,r,row,tint=Color.WHITE):
	var sheet=artwork("scroll")
	if not sheet:return
	var portion=Rect2(.0,.27,1.,.47)
	if r.size.x<500:
		portion=Rect2(.74 if row==3 else .0,.06,.26,.59)
	h.draw_texture_rect_region(sheet,r,Rect2(portion.position*sheet.get_size(),portion.size*sheet.get_size()),Color(1.,.97,.86,.36*tint.a))
	h.draw_rect(r,Color("041d245f"))

func focus(h,ui,p):
	ui.outline(h,p,46,Color("63381f"),7.)
	ui.outline(h,p,46,Color("efab3b"),5.)
	ui.outline(h,p,46,Color("fff9cc"),2.)
	for v in ui.shape(p,46):jewel(h,v,4.)

func fillet(h,a,z):
	h.draw_line(a+Vector2.DOWN*2.,z+Vector2.DOWN*2.,Color("43281c"),2.)
	h.draw_line(a,z,Color("e1bc76"),2.)
	h.draw_line(a-Vector2.DOWN*2.,z-Vector2.DOWN*2.,Color("d8a45c"),.8,true)
