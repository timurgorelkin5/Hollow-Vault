extends "res://MetaUI110.gd"
# Tail extension: preserves the previous 9 settings, record files and hub UI.
const SETTINGS_COUNT110:int=13
const SETTINGS_ORDER115:Array[int]=[0,12,11,1,2,3,4,5,6,7,8,9,10]
const AUDIO_SETTINGS115:Array[int]=[0,12,11]
const MUSIC_BUS115:StringName=&"Music"
const EFFECTS_BUS115:StringName=&"Effects"
const SLIDER_LEFT115:float=350.
const SLIDER_WIDTH115:float=135.
var volume_drag115:int=-1
var lobby_exit127:bool=false
var binding_page122=preload("res://BindingsPage122.gd").new()
var cursor_page124=preload("res://CursorPage124.gd").new()
var cursor_style124:int=2
var rumble_level1225:int=1
const CAMERA_LOOK_DEFAULT110:bool=true
const CAMERA_SHAKE_DEFAULT110:int=2
var music113:int=70
var effects113:int=100
var look_ahead110:bool=CAMERA_LOOK_DEFAULT110
var shake_level110:int=CAMERA_SHAKE_DEFAULT110

# Training retains actual gameplay UI, map and interactions, but never records
# a normal campaign result, starts a meta session, or abandons a prior core.
func observe(dt:float):
	if game.tutorial_active1214:return
	super.observe(dt)
func _home():
	if game.tutorial_active1214:game.leave_tutorial1214();return
	super._home()
func _retry(same_seed:bool=false):
	if game.tutorial_active1214:game.retry_tutorial1214();return
	super._retry(same_seed)
func open_map():
	var before:bool=game.expanded
	super.open_map()
	if game.tutorial_active1214 and not before and game.expanded and game.core.has_method("tutorial_note_map1214"):
		game.core.tutorial_note_map1214()
func draw_stage_intro04():
	if game.tutorial_active1214:return
	super.draw_stage_intro04()
func draw_overlay():
	if game.tutorial_active1214 and is_terminal():return
	super.draw_overlay()

func load_settings():
	super.load_settings()
	var cfg=ConfigFile.new()
	if cfg.load(SETTINGS_PATH)==OK:
		input.bindings122.read_cfg(cfg)
		input.pad_bindings1225.read_cfg(cfg)
		rumble_level1225=clampi(int(cfg.get_value("controls","gamepad_rumble1225",1)),0,2)
		cursor_style124=clampi(int(cfg.get_value("display","cursor_style124",2)),0,3)
		music113=clampi(int(cfg.get_value("audio","music113",70)),0,100)
		effects113=clampi(int(cfg.get_value("audio","effects113",100)),0,100)
		look_ahead110=bool(cfg.get_value("display","camera_look_ahead",CAMERA_LOOK_DEFAULT110))
		shake_level110=clampi(int(cfg.get_value("display","screen_shake",CAMERA_SHAKE_DEFAULT110)),0,2)

func save_settings():
	if not persist_enabled:return
	super.save_settings()
	# Read-modify-write retains all other display/control and future sections.
	var cfg=ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	input.bindings122.write_cfg(cfg)
	input.pad_bindings1225.write_cfg(cfg)
	cfg.set_value("controls","gamepad_rumble1225",rumble_level1225)
	cfg.set_value("audio","music113",music113)
	cfg.set_value("audio","effects113",effects113)
	cfg.set_value("display","camera_look_ahead",look_ahead110)
	cfg.set_value("display","screen_shake",shake_level110)
	cfg.set_value("display","cursor_style124",cursor_style124)
	if cfg.save(SETTINGS_PATH)!=OK:push_warning("Hollow Vault: camera settings not saved")

# Separate audio buses control currently playing as well as future streams.
# Master remains the parent bus, so its independent gain/mute applies once.
func _audio_bus115(bus_name:StringName,linear:float)->int:
	var index=AudioServer.get_bus_index(bus_name)
	if index<0:
		AudioServer.add_bus()
		index=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,bus_name)
	AudioServer.set_bus_send(index,&"Master")
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(linear,.0001)))
	AudioServer.set_bus_mute(index,linear<=0.)
	return index

func apply_settings():
	super.apply_settings()
	if game.pad_rumble1225!=null:game.pad_rumble1225.configure(rumble_level1225)
	_audio_bus115(MUSIC_BUS115,music113*.01)
	_audio_bus115(EFFECTS_BUS115,effects113*.01)
	if game.score113!=null:
		game.score113.level=music113*.01
		for deck in game.score113.decks:deck.bus=MUSIC_BUS115
	if game.fx!=null:
		game.fx.effects_level113=effects113*.01
		for voice in game.fx.voices:voice.bus=EFFECTS_BUS115
		if game.fx.hurt_voice102!=null and game.fx.hurt_voice102.player!=null:
			game.fx.hurt_voice102.player.bus=EFFECTS_BUS115
	if game.camera110!=null:game.camera110.set_preferences(look_ahead110,shake_level110)
	if game.aim_cursor121!=null and game.aim_cursor121.style!=cursor_style124:game.aim_cursor121.set_style(cursor_style124)

func change_setting(index:int,delta:int=1):
	match index:
		11:music113=clampi(music113+delta*5,0,100)
		12:effects113=clampi(effects113+delta*5,0,100)
		9:look_ahead110=not look_ahead110
		10:shake_level110=posmod(shake_level110+delta,3)
		_:super.change_setting(index,delta);return
	apply_settings();save_settings()

func _mouse()->Vector2:
	if game.camera110!=null:return game.camera110.ui_mouse()
	return super._mouse()

func _setting_label(i:int)->String:
	if i==0:return "Общая громкость"
	if i==11:return "Музыка"
	if i==12:return "Звуковые эффекты"
	if i==8:return "Порог удержания навыка"
	if i==9:return "Камера следует за прицелом"
	if i==10:return "Тряска и отклик от ударов"
	return super._setting_label(i)

func _setting_value(i:int)->String:
	if i==11:return str(music113)+"%"
	if i==12:return str(effects113)+"%"
	if i==9:return _on(look_ahead110)
	if i==10:return ["Выкл.","Слабая","Обычная"][shake_level110]
	return super._setting_value(i)

func _row115(index:int)->Rect2:
	return Rect2(102,57+SETTINGS_ORDER115.find(index)*18,436,17)

func _slider_value115(index:int)->int:
	match index:
		0:return roundi(volume*100.)
		11:return music113
		12:return effects113
	return 0

func _set_slider115(index:int,x:float):
	var value=clampi(roundi((x-SLIDER_LEFT115)/SLIDER_WIDTH115*100.),0,100)
	if value==_slider_value115(index):return
	match index:
		0:volume=value*.01
		11:music113=value
		12:effects113=value
	apply_settings()

func _stop_slider115():
	if volume_drag115<0:return
	volume_drag115=-1
	save_settings()

func close_settings():
	if lobby_exit127:_cancel_confirm122();lobby_exit127=false
	binding_page122.close()
	cursor_page124.close()
	_stop_slider115()
	super.close_settings()

# The lobby has no active dungeon run to abandon. Reuse the game's existing
# explicit exit confirmation/acceptance, but retain the settings upon cancel.
func _settings_button_rect127(which:int)->Rect2:
	if game.menu and game.title1219==null:
		# No Back control or click target in the lobby; Escape / B is unchanged.
		var slot:int=[0,1,4,3].find(which)
		if slot<0:return Rect2()
		return Rect2(95+slot*114,306,108,27)
	return Rect2(102+which*149,306,138,27)
func _request_lobby_exit127():
	if not game.menu or not settings_open:return
	_stop_slider115()
	lobby_exit127=true
	_open_confirm122(true)
	input.suppress_until_release()
func _cancel_lobby_exit127():
	_cancel_confirm122();lobby_exit127=false;input.suppress_until_release()
func _lobby_exit_input127(event:InputEvent)->bool:
	var cmd=input.event_command(event)
	if _back_command(cmd) or cmd=="settings":_cancel_lobby_exit127();return true
	if cmd in ["left","right"]:confirm_selection=1-confirm_selection
	elif cmd=="confirm":
		if confirm_selection==1:_accept_confirm122()
		else:_cancel_lobby_exit127()
	elif cmd=="click":
		var at=_event_local110(event)
		if Rect2(211,208,104,30).has_point(at):_cancel_lobby_exit127()
		elif Rect2(325,208,104,30).has_point(at):_accept_confirm122()
	return true
func _draw_lobby_confirm127():
	# Share the lobby's stone-patina panel, embossed brass buttons and ink.
	# Soften underlying rows without turning the modal into a pause-menu card.
	var plaque:=Rect2(188,119,264,130)
	Theme101.shade(game,.50)
	game.draw_rect(plaque.grow(-2),Color(.092,.074,.061,.55))
	Theme101.panel(game,plaque,BG,0,.97)
	_text("Выйти из игры?",320,145,16,GOLD,236,true)
	Theme101.rule(game,Vector2(207,155),Vector2(433,155),GOLD)
	_text("Игра будет закрыта.",320,177,11,INK,236,true)
	_text("Настройки и прогресс сохранены.",320,193,9,MUTED,236,true)
	_button(Rect2(211,208,104,30),"Отмена",confirm_selection==0)
	_button(Rect2(325,208,104,30),"Выйти",confirm_selection==1)

func handle_input(event:InputEvent)->bool:
	var in_ui=game.menu or game.paused or game.expanded or settings_open or inventory_open or records_open or confirm_quit or meta_open110 or is_terminal() or in_campaign_shop09()
	var result=route_input1217(event)
	if result and in_ui and game.score113!=null:game.score113.sound.button(event)
	return result
func route_input1217(event:InputEvent)->bool:
	if lobby_exit127 and confirm_quit:return _lobby_exit_input127(event)
	if settings_open and game.menu and game.title1219==null and not cursor_page124.page and not binding_page122.page and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and _settings_button_rect127(3).has_point(_event_local110(event)):
		input.event_command(event);settings_selection=15;_request_lobby_exit127();return true
	if settings_open and cursor_page124.page:return cursor_page124.command(self,event)
	if settings_open and binding_page122.page:return binding_page122.command(self,event)
	if settings_open:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed and volume_drag115>=0:
				_set_slider115(volume_drag115,_mouse().x)
				_stop_slider115()
				return true
			if event.pressed:
				var p=_mouse()
				for index in AUDIO_SETTINGS115:
					var r=_row115(index)
					if r.has_point(p) and p.x>=SLIDER_LEFT115-5. and p.x<=SLIDER_LEFT115+SLIDER_WIDTH115+5.:
						input.event_command(event)
						settings_selection=index
						volume_drag115=index
						_set_slider115(index,p.x)
						return true
		elif event is InputEventMouseMotion and volume_drag115>=0:
			input.event_command(event)
			_set_slider115(volume_drag115,_mouse().x)
			if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):_stop_slider115()
			return true
	elif volume_drag115>=0:_stop_slider115()
	return super.handle_input(event)

func _settings_input(cmd:String)->bool:
	if _back_command(cmd) or cmd=="settings":close_settings();return true
	var order=SETTINGS_ORDER115.duplicate()
	if game.menu and game.title1219==null:order.append_array([13,14,16,15])
	else:order.append_array([14,13])
	var cursor=order.find(settings_selection)
	if cmd=="up":settings_selection=order[posmod(cursor-1,order.size())]
	elif cmd=="down":settings_selection=order[posmod(cursor+1,order.size())]
	elif settings_selection==13 and cmd in ["left","right","confirm"]:binding_page122.open(self);return true
	elif settings_selection==14 and cmd in ["left","right","confirm"]:cursor_page124.open(self);return true
	elif settings_selection==16 and cmd=="confirm":close_settings();game.show_title1219();return true
	elif settings_selection==16 and cmd in ["left","right"]:return true
	elif settings_selection==15 and cmd=="confirm":_request_lobby_exit127();return true
	elif settings_selection==15 and cmd in ["left","right"]:return true
	elif cmd=="left":change_setting(settings_selection,-1)
	elif cmd=="right" or cmd=="confirm":change_setting(settings_selection,1)
	elif cmd=="click":
		for i in SETTINGS_ORDER115:
			if _hit(_row115(i)):
				settings_selection=i
				if i in AUDIO_SETTINGS115:
					var x=_mouse().x
					if x>=SLIDER_LEFT115-5. and x<=SLIDER_LEFT115+SLIDER_WIDTH115+5.:
						_set_slider115(i,x);save_settings()
					elif x>=323.:change_setting(i,-1 if x<SLIDER_LEFT115 else 1)
				else:
					change_setting(i,-1 if _mouse().x<420 and i in [4,8,10] else 1)
				return true
		if _hit(_settings_button_rect127(0)):settings_selection=13;binding_page122.open(self)
		elif _hit(_settings_button_rect127(1)):settings_selection=14;cursor_page124.open(self)
		elif (not game.menu or game.title1219!=null) and _hit(_settings_button_rect127(2)):close_settings()
		elif game.menu and game.title1219==null and _hit(_settings_button_rect127(4)):close_settings();game.show_title1219()
		elif game.menu and game.title1219==null and _hit(_settings_button_rect127(3)):settings_selection=15;_request_lobby_exit127()
	return true

func _pause_settings_heading1223(title:String,subtitle:String):
	_text(title,320,35,18,Color("#d4c3a9"),450,true)
	_text(subtitle,320,49,9,Color("#b2a69a"),450,true)
	Theme101.rule(game,Vector2(244,53),Vector2(396,53),Color("#8d745e"))

func _draw_pause_slider1223(i:int,r:Rect2):
	var ratio:float=clampf(float(_slider_value115(i))*.01,0.,1.)
	var y:float=r.position.y+6.
	var x:float=roundf(SLIDER_LEFT115+SLIDER_WIDTH115*ratio)
	# Charcoal housing, antique brass graduations, bone-colored index.
	game.draw_rect(Rect2(SLIDER_LEFT115-1.,y,SLIDER_WIDTH115+3.,6.),Color("#544840"))
	game.draw_rect(Rect2(SLIDER_LEFT115,y+1.,SLIDER_WIDTH115+1.,4.),Color("#221f23"))
	if x>SLIDER_LEFT115:
		game.draw_rect(Rect2(SLIDER_LEFT115,y+2.,x-SLIDER_LEFT115,2.),Color("#a08b72"))
	for tick in range(1,4):
		var mark:float=roundf(SLIDER_LEFT115+SLIDER_WIDTH115*tick*.25)
		game.draw_rect(Rect2(mark,y+4.,1.,1.),Color("#76665a"))
	game.draw_rect(Rect2(x-3.,y-2.,7.,10.),Color("#201e21"))
	game.draw_rect(Rect2(x-2.,y-1.,5.,8.),Color("#89776a"))
	game.draw_rect(Rect2(x-1.,y,3.,6.),Color("#ccbeaa"))
	game.draw_rect(Rect2(x,y+1.,1.,4.),Color("#e2d4bd"))
	_text("<",330,r.position.y+13,11,Color("#b7a38b"),20,true)
	_text(">",501,r.position.y+13,11,Color("#b7a38b"),20,true)
	_text(_setting_value(i),521,r.position.y+13,9,Color("#e2d4bd"),34,true)

func _settings_control_hint1225()->String:
	if not input.pad_connected1225():return "Назначение клавиш — в разделе Управление"
	var family:String=input.pad_family1225()
	var pad=input.pad_bindings1225
	var skill:String=pad.display("skill",family)
	if pad.value("skill",family)==pad.value("ultimate",family):return skill+" — навык · удержание — ульта"
	return skill+" — навык   "+pad.display("ultimate",family)+" — ульта"

func _draw_pause_settings1223():
	var helper:=Color("#b2a69a")
	Theme101.pause_shade122(game,.38)
	Theme101.dark_panel122(game,Rect2(84,17,472,326),3)
	_pause_settings_heading1223("НАСТРОЙКИ","Звук  /  экран  /  управление")
	for i in SETTINGS_ORDER115:
		var r:Rect2=_row115(i)
		var focused:bool=settings_selection==i
		Theme101.dark_panel122(game,r,1 if focused else 4)
		_text(_setting_label(i),r.position.x+9,r.position.y+13,10,Color("#e2d4bd") if focused else Color("#d7cabb"),220 if i in AUDIO_SETTINGS115 else 250)
		if i in AUDIO_SETTINGS115:
			_draw_pause_slider1223(i,r)
		else:
			_text("<",372,r.position.y+13,12,Color("#b7a38b"),20,true)
			_text(_setting_value(i),449,r.position.y+13,10,Color("#e2d4bd"),125,true)
			_text(">",523,r.position.y+13,12,Color("#b7a38b"),20,true)
	_text(_settings_control_hint1225(),320,301,9,helper,420,true)
	_pause_button122(_settings_button_rect127(0),"Управление",settings_selection==13)
	_pause_button122(_settings_button_rect127(1),"Прицел",settings_selection==14)
	_pause_button122(_settings_button_rect127(2),"Назад   ["+input.hint("back")+"]",false)
	_text(input.controller_name(),96,339,8,helper,118)

func _draw_slider115(i:int,r:Rect2):
	var ratio=float(_slider_value115(i))*.01
	var y=r.position.y+6.
	# Inset track, native pixel fill and a carved brass thumb.
	Theme101.bar(game,Vector2(SLIDER_LEFT115,y),SLIDER_WIDTH115+1.,6.,ratio,GOLD)
	var x=roundf(SLIDER_LEFT115+SLIDER_WIDTH115*ratio)
	game.draw_rect(Rect2(x-3,y-2,7,10),Color("#21160e"))
	game.draw_rect(Rect2(x-2,y-1,5,8),Color("#9a693a"))
	game.draw_rect(Rect2(x-2,y-1,5,2),GOLD)
	game.draw_rect(Rect2(x-1,y+1,3,4),Color("#e2af55"))
	_text("<",330,r.position.y+13,11,JADE,20,true)
	_text(">",501,r.position.y+13,11,JADE,20,true)
	_text(_setting_value(i),521,r.position.y+13,9,GOLD,34,true)

func draw_settings():
	if cursor_page124.page:cursor_page124.draw(self);return
	if binding_page122.page:binding_page122.draw(self);return
	if not game.menu:_draw_pause_settings1223();return
	_shade();_panel(Rect2(84,17,472,326),BG)
	_title("НАСТРОЙКИ","Звук  /  экран  /  управление")
	for i in SETTINGS_ORDER115:
		var r=_row115(i)
		Theme101.panel(game,r,Color.WHITE,1 if settings_selection==i else 0)
		_text(_setting_label(i),r.position.x+9,r.position.y+13,10,INK,220 if i in AUDIO_SETTINGS115 else 250)
		if i in AUDIO_SETTINGS115:
			_draw_slider115(i,r)
		else:
			_text("<",372,r.position.y+13,12,JADE,20,true)
			_text(_setting_value(i),449,r.position.y+13,10,GOLD,125,true)
			_text(">",523,r.position.y+13,12,JADE,20,true)
	_text(_settings_control_hint1225(),320,301,9,MUTED,420,true)
	_button(_settings_button_rect127(0),"Управление",settings_selection==13)
	_button(_settings_button_rect127(1),"Прицел",settings_selection==14)
	if not game.menu or game.title1219!=null:
		_button(_settings_button_rect127(2),"Назад   ["+input.hint("back")+"]")
	if game.menu and game.title1219==null:
		_button(_settings_button_rect127(4),"В главное меню",settings_selection==16)
		_button(_settings_button_rect127(3),"Выйти из игры",settings_selection==15)
	_text(input.controller_name(),96,339,8,MUTED,118)
	if lobby_exit127 and confirm_quit:_draw_lobby_confirm127()
