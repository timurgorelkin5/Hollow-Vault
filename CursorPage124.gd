extends RefCounted
const C=preload("res://AimCursor121.gd")
const Theme124=preload("res://UITheme101.gd")
var page=false
var selected=2
func open(ui):
	page=true;selected=ui.cursor_style124
func close():page=false
func cell(i:int)->Rect2:
	return Rect2(95+(i%2)*230,69+floori(i/2.0)*108,220,100)
func activate(ui):
	ui.cursor_style124=selected
	ui.apply_settings();ui.save_settings()
func command(ui,event:InputEvent)->bool:
	if not page:return false
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=ui._event_local110(event)
		for i in range(4):
			if cell(i).has_point(p):selected=i;activate(ui);return true
		if Rect2(95,299,450,30).has_point(p):close()
		return true
	var cmd:String=ui.input.event_command(event)
	if cmd in ["back","pause","cancel_skill","settings"]:close();return true
	if cmd=="left":selected=posmod(selected-1,4)
	elif cmd=="right":selected=posmod(selected+1,4)
	elif cmd in ["up","down"]:selected=posmod(selected+2,4)
	elif cmd=="confirm":activate(ui)
	return true
func draw(ui):
	Theme124.pause_shade122(ui.game,.42);Theme124.dark_panel122(ui.game,Rect2(83,17,474,326),3)
	if ui.game.menu:ui._title("ПРИЦЕЛ","ВЫБЕРИ ПИКСЕЛЬНЫЙ КУРСОР")
	else:ui._pause_settings_heading1223("ПРИЦЕЛ","ВЫБЕРИ ПИКСЕЛЬНЫЙ КУРСОР")
	for i in range(4):
		var r=cell(i)
		Theme124.dark_panel122(ui.game,r,1 if selected==i else 4)
		var center=r.position+Vector2(110,36)
		ui.game.draw_texture_rect(C.STYLES[i],Rect2(center-Vector2(26,26),Vector2(52,52)),false)
		ui._text(C.NAMES[i],center.x,r.position.y+72,11,ui.INK,210,true)
		if ui.cursor_style124==i:ui._text("ВЫБРАН",center.x,r.position.y+89,9,ui.JADE if ui.game.menu else Color("#e2d4bd"),205,true)
	if ui.game.menu:ui._button(Rect2(95,299,450,30),"Назад  ["+ui.input.hint("back")+"]")
	else:ui._pause_button122(Rect2(95,299,450,30),"Назад  ["+ui.input.hint("back")+"]",false)
