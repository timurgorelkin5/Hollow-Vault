extends "res://RefugeUI101.gd"
## Permanent archive overlay, isolated from combat, map, hero choice, controls
## and the existing run record files.
const Meta110=preload("res://Meta110.gd")
const Archive110=preload("res://MetaArchive110.gd")
const Inventory110=preload("res://MetaInventory110.gd")
const META_BUTTON110=Rect2(342,6,90,23)
const META_RECORD110=Rect2(469,309,124,28)
var meta110
var archive110
var inventory110
var meta_open110:bool=false
var meta_from_records110:bool=false
var notice_bit110:int=-1
var notice_age110:float=0.
func _init(host,controls):
	super(host,controls)
	var enabled=persist_enabled and not (OS.get_cmdline_user_args().has("--qa-meta110"))
	meta110=Meta110.new(enabled)
	archive110=Archive110.new(host,controls,meta110)
	inventory110=Inventory110.new(host,controls,meta110,archive110)
func prepare_meta_run110(hero_id:int)->bool:
	return meta110!=null and meta110.prepare_native(game.core,hero_id)
func begin_meta_run110()->bool:
	return meta110!=null and meta110.begin(game.core,game.state)
func observe(dt:float):
	if meta110!=null and not game.menu and game.core!=null and game.state.size()>=35:
		meta110.observe(game.core,game.state,dt)
	super.observe(dt)
func _home():
	if meta110!=null:meta110.abandon()
	meta_open110=false;meta_from_records110=false
	super._home()
func archive_open110()->bool:return meta_open110
func _wide110()->bool:
	if not game.menu or game.hub05==null:return false
	var hub=game.hub05
	if hub.loading or hub.card>=0:return false
	return not hub.has_method("locked101") or not hub.locked101()
func _can_open110(from_records:bool=false)->bool:
	return _wide110() and not settings_open and (from_records or not records_open)
func _open110(from_records:bool=false)->bool:
	if meta_open110:return true
	if not _can_open110(from_records):return false
	meta_from_records110=from_records;meta_open110=true
	records_open=false
	archive110.reset()
	game.hub05.velocity=Vector2.ZERO
	input.suppress_until_release()
	return true
func _close110():
	meta_open110=false
	records_open=meta_from_records110
	meta_from_records110=false
	input.suppress_until_release()
func _event_local110(event:InputEvent)->Vector2:
	if event is InputEventMouse:
		var world=game.get_global_transform_with_canvas().affine_inverse()*event.position
		# Inventory/archive/control buttons are painted with the inverse camera.
		# Convert event world coordinates back to logical fixed HUD coordinates.
		return game.camera110.world_to_screen(world) if game.camera110!=null else world
	return game.camera110.ui_mouse() if game.camera110!=null else game.get_local_mouse_position()
func finish_meta_on_exit110():
	if meta110!=null:meta110.abandon();meta110.flush()
func _weapon_name(id:int)->String:
	if id>=17 and id<=20:return Meta110.FALLBACK_NAMES[id-17]
	return super._weapon_name(id)
func open_inventory():
	var was=inventory_open
	super.open_inventory()
	if not was and inventory_open:inventory110.reset()
func draw_inventory():
	inventory110.draw(stats)
func handle_input(event:InputEvent)->bool:
	if inventory_open:
		var cmd=input.event_command(event)
		if cmd=="mute":change_setting(1);return true
		if cmd=="fullscreen":change_setting(2);return true
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:cmd="wheel_up"
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:cmd="wheel_down"
		if not inventory110.command(cmd,_event_local110(event)):close_inventory()
		return true
	var journal=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_J
	if meta_open110:
		if journal:_close110();return true
		var cmd=input.event_command(event)
		if cmd=="mute":change_setting(1);return true
		if cmd=="fullscreen":change_setting(2);return true
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:cmd="wheel_up"
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:cmd="wheel_down"
		if cmd.begins_with("select_"):
			var n=int(cmd.substr(7))-1
			if n>=0 and n<5:archive110.set_tab(n)
			return true
		if not archive110.command(cmd,_event_local110(event)):_close110()
		return true
	if journal and _can_open110(records_open):return _open110(records_open)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and _can_open110():
		if META_BUTTON110.has_point(_event_local110(event)):
			input.event_command(event);return _open110()
	if records_open and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and _can_open110(true):
		if META_RECORD110.has_point(_event_local110(event)):
			input.event_command(event);return _open110(true)
	return super.handle_input(event)
func _record_page_input09(cmd:String)->bool:
	# Two inherited run history tabs remain; going past either edge with a
	# gamepad/keyboard reaches the permanent journal, with explicit return.
	if _can_open110(true):
		if (cmd=="right" and record_mode09==1) or (cmd=="left" and record_mode09==0):
			return _open110(true)
		if cmd=="click" and _hit(META_RECORD110):return _open110(true)
	return super._record_page_input09(cmd)
func draw_records():
	super.draw_records()
	if game.menu:
		_button(META_RECORD110,"Летопись ["+(input.hint("right" if record_mode09==1 else "left") if input.pad_connected1225() else OS.get_keycode_string(KEY_J))+"]")
func draw_menu_additions():
	if meta_open110:
		archive110.draw()
		return
	super.draw_menu_additions()
	if _can_open110():
		_button(META_BUTTON110,"Летопись" if input.pad_connected1225() else "Летопись ["+OS.get_keycode_string(KEY_J)+"]")
func _can_show_notice110()->bool:
	if meta_open110 or settings_open or records_open:return false
	if game.menu:return _wide110()
	if not state_ready() or game.paused or game.expanded or inventory_open or is_terminal() or in_corridor():return false
	# Never put an unlock popup on top of a live fight/boss or a map.
	return game.state[13]>0. and game.state[10]!=4.
func tick_meta110(dt:float):
	if meta110==null:return
	if not _can_show_notice110():return
	if notice_bit110<0:
		notice_bit110=meta110.pop_notification()
		if notice_bit110>=0:notice_age110=3.0
	elif notice_age110<=0.:
		notice_bit110=-1
	else:notice_age110=maxf(0.,notice_age110-clampf(dt,0.,.1))
func draw_overlay():
	super.draw_overlay()
	if notice_bit110<0 or notice_age110<=0. or not _can_show_notice110():return
	var alpha=minf(1.,minf((3.-notice_age110)/.16,notice_age110/.25))
	if alpha<=.001:return
	var r=Rect2(432,270,190,28)
	Theme101.panel(game,r,Color.WHITE,4,alpha)
	game.draw_rect(Rect2(434,274,2,20),Color(GOLD,alpha))
	_text("Открытие • следующий поход",442,281,9,Color(GOLD,alpha),174)
	_text(Meta110.FALLBACK_NAMES[notice_bit110],442,292,10,Color(INK,alpha),174)


