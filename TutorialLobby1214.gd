extends RefCounted
# Grounded native cel master, exact clock-driven action sequence. Furniture
# and cup are in every independent cel; no bitmap rotation/stretch.
const POS=Vector2(217,82)
const PIVOT=Vector2(48,64)
const CELL=Vector2(96,96)
const SOLID=Rect2(183,59,72,24)
const CLICK=Rect2(183,32,72,55)
const APPROACH=Rect2(179,86,82,33)
const YES=Rect2(254,217,62,20)
const NO=Rect2(324,217,62,20)
const MODES=["seated","sip","place","stand_up","standing","sit","retrieve"]
var frames:Dictionary={}
var mode:String="seated"
var zoom_age:float=0.
var age:float=0.0
var rest_clock:float=0.0
var focus:int=1
var dialog:bool=false
var launch:bool=false
var pending_start:bool=false
var near:bool=false
var game
func _init(host):
	game=host
	for id in MODES:
		var path="res://Artwork/TutorialMaster1214/master_%s.png"%id
		if not ResourceLoader.exists(path):continue
		var loaded=load(path)
		if loaded is Texture2D and loaded.get_size()==Vector2(1152,96):frames[id]=loaded
func ready()->bool:return frames.size()==MODES.size()
func reset():
	mode="seated";age=0.0;rest_clock=0.0;focus=1;dialog=false;launch=false;near=false;pending_start=false
func busy()->bool:return dialog or launch or pending_start or mode in ["place","stand_up","sit","retrieve"]
func advance(dt:float):
	if not ready() or launch:return
	var delta=clampf(dt,0.,1.0/12.0)
	age+=delta
	if busy():zoom_age+=delta
	if dialog:return
	if mode in ["seated","sip"]:
		rest_clock+=delta
		if mode=="seated" and rest_clock>=4.5:mode="sip";age=0.
		elif mode=="sip" and age>=1.0:
			mode="place" if pending_start else "seated";pending_start=false;age=0.;rest_clock=0.
	elif age>=1.0:
		match mode:
			"place":mode="stand_up";age=0.
			"stand_up":mode="standing";age=0.;dialog=true;focus=1
			"sit":mode="retrieve";age=0.
			"retrieve":mode="seated";age=0.;rest_clock=0.
func start()->bool:
	if not ready() or not near or busy():return false
	zoom_age=0.
	if mode=="sip":pending_start=true;focus=1;return true
	mode="place";age=0.;rest_clock=0.;dialog=false;focus=1
	return true
func cancel():
	if not dialog:return
	dialog=false;mode="sit";age=0.;focus=1
func accept():
	if not dialog:return
	dialog=false;launch=true;mode="standing";age=0.
func frame_index()->int:
	if mode in ["seated","standing"]:return posmod(floori(age*12.0),12)
	return clampi(floori(age*12.0),0,11)
func draw_actor():
	if not ready():return
	game.draw_texture_rect_region(frames[mode],Rect2(POS-PIVOT,CELL),Rect2(frame_index()*96,0,96,96))
func click(p:Vector2)->bool:
	if dialog:
		if YES.has_point(p):focus=0;accept()
		elif NO.has_point(p):focus=1;cancel()
		return true
	if busy():return true
	if near and CLICK.has_point(p):return start()
	return false
func command(cmd:String)->bool:
	if not busy():return false
	if not dialog:return true
	if cmd in ["left","right","up","down"]:focus=1-focus
	elif cmd in ["back","cancel_skill","pause"]:cancel()
	elif cmd=="confirm" or cmd=="interact0":
		if focus==0:accept()
		else:cancel()
	return true
func camera_weight()->float:
	if pending_start:return smoothstep(0.,0.65,zoom_age)
	if mode=="place":return smoothstep(0.,0.65,zoom_age)
	if mode=="retrieve":return 1.-smoothstep(.15,1.,age)
	return 1. if busy() else 0.
func draw_modal(hub):
	if not dialog:return
	hub._panel(Rect2(247,192,146,51),Color(.07,.055,.067,.96))
	hub._txt("Пройти обучение?",320,209,11,hub.WARM_INK,138,true)
	hub._button(YES,"Да",focus==0)
	hub._button(NO,"Нет",focus==1)
