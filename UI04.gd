extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
const Theme101=preload("res://UITheme101.gd")
# Thin presentation and menu/input router. The Rust core remains the only
# authority for combat, pickups, teleport eligibility and win/loss.
const BG=Color("#262321")
const PANEL=Color("#302925")
const LINE=Theme101.LINE
const INK=Theme101.INK
const MUTED=Theme101.MUTED
const JADE=Theme101.JADE
const GOLD=Theme101.GOLD
const DANGER=Theme101.DANGER
const SETTINGS_PATH="user://hollow_vault_settings_03.cfg"
const RECORDS_PATH="user://hollow_vault_runs_03.cfg"
# Version 0.4 adds six worlds but deliberately keeps the 0.3 user://
# settings and journal paths. Older four-floor records retain their own denominator.
const LEGACY_FLOORS04=4
const WORLD_NAMES04=["Затопленные крипты","Споровые пещеры","Магматические кузни","Бездна пустоты","Р’льех","Забытые гробницы Нефуга","Космическая обсерватория","Чёрная роща","Пещеры нечистот","Ядерный хаос"]
const WORLD_BOSSES04=["Страж затопленных гробниц","Матерь спор","Кузнец из обсидиана","Око пустоты","Ктулху","Ньярлатхотеп","Йог-Сотот","Шуб-Ниггурат","Абхот","Азатот"]
const INTRO_SECONDS04=2.8
var intro_floor04:int=-1
var intro_remaining04:float=0.0

func total_floors() -> int:
	# The core is authoritative in 0.4. Loading 0.3 still works unchanged.
	if game.state.size()>35 and is_finite(game.state[35]):
		var count=int(game.state[35])
		if count>0 and count<=64:return count
	return LEGACY_FLOORS04

func record_total_floors(row:Dictionary) -> int:
	var count=int(row.get("total_floors",LEGACY_FLOORS04))
	return count if count>0 and count<=64 else LEGACY_FLOORS04

func floor_progress_label() -> String:
	var depth=0
	if game.state.size()>7:depth=clampi(int(game.state[7])+1,1,total_floors())
	return str(depth)+" / "+str(total_floors())

func current_world_name04() -> String:
	if game.state.size()<9:return ""
	var id=int(game.state[8])
	# Game's actual approved names take precedence over the fallback names here.
	var names=game.BIOMES
	if id>=0 and id<names.size():return str(names[id])
	return WORLD_NAMES04[clampi(id,0,WORLD_NAMES04.size()-1)]

func current_guardian_name04() -> String:
	if game.state.size()<9:return ""
	var id=int(game.state[8])
	var names=game.BOSSES
	if id>=0 and id<names.size():return str(names[id])
	return WORLD_BOSSES04[clampi(id,0,WORLD_BOSSES04.size()-1)]

func draw_stage_intro04():
	# A brief entrance-only cue; it fits inside the otherwise unused boss-bar
	# lane in the cleared starting room. It can never occlude a boss or combat.
	if not can_simulate() or in_corridor() or game.state[10]!=0.0 or intro_remaining04<=0.0:return
	var alpha=minf(clampf((INTRO_SECONDS04-intro_remaining04)/0.18,0.0,1.0),clampf(intro_remaining04/0.42,0.0,1.0))
	if alpha<=0.0:return
	var r=Rect2(184,5,272,48)
	Theme101.panel(game,r,Color.WHITE,4,alpha)
	_text("ЭТАЖ "+floor_progress_label(),320,17,9,Color(GOLD,alpha),254,true)
	_text(current_world_name04(),320,31,13,Color(INK,alpha),258,true)
	var count=total_floors()
	var depth=int(game.state[7])
	Theme101.Bars122.draw(game,Vector2(198,45),244,5,float(depth+1)/float(count),Theme101.Bars122.JADE,count,-1.,alpha)

const MAP_ORIGIN=Vector2(214,76)
const MAP_GAP=36
const MAP_TILE=26
const ROOM_NAMES=["Начальная","Сражение","Сокровищница","Торговец","Хранитель","Оружейная","Тайник","Алтарь"]
const ROOM_COLORS=[Color("#849b9b"),Color("#536971"),Color("#caab63"),Color("#7098b3"),Color("#ac6171"),Color("#a583be"),Color("#718b83"),Color("#bf9266")]
const RARITY_NAMES=Catalog129.RANKS
const RARITY_COLORS=[Color("#cad5d8"),Color("#75b5e3"),Color("#b594e3"),Color("#ecc478")]
const RELIC_NAMES=["Сердце глубин","Печать вихря","Кровавая жила","Осколок охотника","Часовой камень","Ледяное ядро","Искра цепи","Зеркало клинка","Камень притяжения","Ядро силы"]
const RELIC_TEXT=["+2 макс. HP и HP; лечебные капли сильнее","Рывок 0,57 с; с Осколком крит ускоряет рывок","HP за 4 убийства и крит. атаки","+17% шанс крита; ×1,92 урон","−20% интервал, −18% перезарядка, −15% навык","+38% заморозка; крит замедляет, синергия с Осколком","+1 разряд цепи; крит разряд, с Ядром охлаждает","Блок пули восстанавливает броню","Радиус подбора 82 вместо 36","+2,1 энергии/с, −18% расход, +24 старт"]
var game
var input
var volume:float=0.85
var muted:bool=false
var fullscreen:bool=false
var vsync_enabled:bool=true
var deadzone:float=0.18
var aim_assist:bool=false
var show_minimap:bool=true
var show_hints:bool=true
var persist_enabled:bool=true
var settings_open:bool=false
var inventory_open:bool=false
var records_open:bool=false
var confirm_quit:bool=false
var confirm_exit_game122:bool=false
var confirm_title1219=false
const PAUSE_COUNT122:int=7
const PAUSE_FIRST122:=Vector2(208,76)
const PAUSE_SIZE122:=Vector2(224,29)
const PAUSE_STEP122:int=34
var settings_selection:int=0
var pause_selection:int=0
var end_selection:int=0
var confirm_selection:int=0
var menu_focus:int=0
var map_focus:int=-1
var map_message:String=""
var records_focus:int=0
var settings_return_pause:bool=false
var inventory_return_pause:bool=false
var map_return_pause:bool=false
var run_active:bool=false
var terminal:bool=false
var stats:Dictionary={}
var visited_rooms:Dictionary={}
var won_rooms:Dictionary={}
var defeated_bosses:Dictionary={}
var last_state=PackedFloat32Array()
var records:Array=[]

func _init(host,controls):
	game=host;input=controls
	var args=OS.get_cmdline_user_args()
	persist_enabled=not ("--qa-ui04" in args or "--qa-ui03" in args or "--smoke" in args or "--preview" in args or "--screens" in args)
	if persist_enabled:load_settings();load_records()
	apply_settings()

func load_settings():
	var cfg=ConfigFile.new()
	if cfg.load(SETTINGS_PATH)!=OK:return
	volume=clampf(float(cfg.get_value("audio","volume",volume)),0.0,1.0)
	muted=bool(cfg.get_value("audio","muted",muted))
	fullscreen=bool(cfg.get_value("display","fullscreen",fullscreen))
	vsync_enabled=bool(cfg.get_value("display","vsync",vsync_enabled))
	deadzone=clampf(float(cfg.get_value("controls","deadzone",deadzone)),0.10,0.40)
	aim_assist=bool(cfg.get_value("controls","aim_assist",aim_assist))
	show_minimap=bool(cfg.get_value("interface","minimap",show_minimap))
	show_hints=bool(cfg.get_value("interface","hints",show_hints))

func save_settings():
	if not persist_enabled:return
	var cfg=ConfigFile.new()
	cfg.set_value("audio","volume",volume);cfg.set_value("audio","muted",muted)
	cfg.set_value("display","fullscreen",fullscreen);cfg.set_value("display","vsync",vsync_enabled)
	cfg.set_value("controls","deadzone",deadzone);cfg.set_value("controls","aim_assist",aim_assist)
	cfg.set_value("interface","minimap",show_minimap);cfg.set_value("interface","hints",show_hints)
	if cfg.save(SETTINGS_PATH)!=OK:push_warning("Hollow Vault: settings not saved")

func apply_settings():
	input.deadzone=deadzone;input.aim_assist=aim_assist
	game.muted=muted
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.001)))
	AudioServer.set_bus_mute(0,muted or volume<=0.0)
	if DisplayServer.get_name()!="headless":
		var desired=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=desired:DisplayServer.window_set_mode(desired)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)

func change_setting(index:int,delta:int=1):
	match index:
		0:volume=clampf(roundf((volume+0.05*delta)*100.0)/100.0,0.0,1.0)
		1:muted=not muted
		2:fullscreen=not fullscreen
		3:vsync_enabled=not vsync_enabled
		4:deadzone=clampf(roundf((deadzone+0.02*delta)*100.0)/100.0,0.10,0.40)
		5:aim_assist=not aim_assist
		6:show_minimap=not show_minimap
		7:show_hints=not show_hints
	apply_settings();save_settings()

func load_records():
	var cfg=ConfigFile.new()
	if cfg.load(RECORDS_PATH)!=OK:return
	var value=cfg.get_value("runs","history",[])
	if value is Array:
		for entry in value:
			if entry is Dictionary and entry.has("seed") and entry.has("result"):records.append(entry)
			if records.size()>=20:break

func save_records():
	if not persist_enabled:return
	var cfg=ConfigFile.new()
	cfg.set_value("runs","history",records)
	if cfg.save(RECORDS_PATH)!=OK:push_warning("Hollow Vault: run history not saved")

func state_ready() -> bool:
	return game.core!=null and game.state.size()>=35

func is_terminal() -> bool:
	return state_ready() and (game.state[20]>0.0 or game.state[21]>0.0)

func in_corridor() -> bool:
	if game.core==null or not game.core.has_method("corridor_data"):return false
	var c=game.core.corridor_data()
	return c.size()>0 and c[0]>0

func can_simulate() -> bool:
	return state_ready() and not game.menu and not game.paused and not game.expanded and not settings_open and not inventory_open and not records_open and not confirm_quit and not is_terminal()

func reset_run():
	stats={"seed":game.seed,"seconds":0.0,"kills":0,"floors":0,"total_floors":total_floors(),"coins":0,"earned":0,"spent":0,"hp_loss":0.0,"armor_loss":0.0,"healed":0.0,"dashes":0,"skills":0,"best_combo":0,"visited":0,"cleared":0,"bosses":0,"relics":0,"result":"","hero":game.hero}
	visited_rooms.clear();won_rooms.clear();defeated_bosses.clear()
	last_state=game.state.duplicate()
	run_active=true;terminal=false
	intro_floor04=int(game.state[7]) if state_ready() else -1
	intro_remaining04=INTRO_SECONDS04
	settings_open=false;inventory_open=false;records_open=false;confirm_quit=false;confirm_exit_game122=false
	pause_selection=0;end_selection=0;map_message=""
	input.reset_run()
	observe(0.0)

func _popcount(bits:int) -> int:
	var count=0
	for i in range(16):
		if bits&(1<<i):count+=1
	return count

func _map_rows() -> Dictionary:
	var rows={}
	if game.core==null:return rows
	var data=game.core.map_data()
	for i in range(0,data.size(),5):
		if i+4>=data.size():break
		rows[int(data[i])]=[int(data[i+1]),int(data[i+2]),int(data[i+3]),int(data[i+4])]
	return rows

func _explored_map_rows119()->Dictionary:
	var all_rows=_map_rows()
	var seen={}
	for id in all_rows:
		if int(all_rows[id][3])>0 or int(id)==int(game.state[9]):seen[id]=all_rows[id].duplicate()
	# Mask even door stubs to unvisited chambers, so no undiscovered edge leaks.
	for id in seen:
		var cell=Vector2i(posmod(int(id),6),floori(int(id)/6.0))
		var links=int(seen[id][1])
		for d in range(4):
			var q=cell+[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][d]
			if q.x<0 or q.x>=6 or q.y<0 or q.y>=6 or not seen.has(q.y*6+q.x):links&=~(1<<d)
		seen[id][1]=links
	return seen

func observe(dt:float):
	if game.menu or not state_ready() or terminal:return
	if not run_active or stats.get("seed",-1)!=game.seed:
		reset_run()
		return
	var s=game.state
	stats["seconds"]=float(stats["seconds"])+clampf(dt,0.0,0.035)
	stats["kills"]=maxi(int(stats["kills"]),int(s[22]))
	stats["floors"]=maxi(int(stats["floors"]),int(s[23]))
	stats["total_floors"]=total_floors()
	if intro_floor04!=int(s[7]):
		intro_floor04=int(s[7]);intro_remaining04=INTRO_SECONDS04
	else:intro_remaining04=maxf(0.0,intro_remaining04-clampf(dt,0.0,0.035))
	stats["coins"]=int(s[6])
	stats["relics"]=_popcount(int(s[32]))
	stats["hero"]=int(s[24])
	if game.core.has_method("combat_data"):
		var combat=game.core.combat_data()
		if combat.size()>3:stats["best_combo"]=maxi(int(stats["best_combo"]),int(combat[3]))
	if last_state.size()>=35:
		var cash=int(s[6]-last_state[6])
		if cash>0:stats["earned"]=int(stats["earned"])+cash
		if cash<0:stats["spent"]=int(stats["spent"])-cash
		stats["hp_loss"]=float(stats["hp_loss"])+maxf(0.0,last_state[2]-s[2])
		stats["armor_loss"]=float(stats["armor_loss"])+maxf(0.0,last_state[4]-s[4])
		stats["healed"]=float(stats["healed"])+maxf(0.0,s[2]-last_state[2])
		if s[17]>last_state[17]+0.08:stats["dashes"]=int(stats["dashes"])+1
		if s[18]>last_state[18]+0.08:stats["skills"]=int(stats["skills"])+1
	var rows=_map_rows()
	var floor_index=int(s[7])
	for id in rows:
		var info=rows[id]
		var key=floor_index*36+int(id)
		if info[3]>0:visited_rooms[key]=true
		if info[3]>0 and info[2]>0 and info[0] in [1,4]:won_rooms[key]=true
		if info[3]>0 and info[2]>0 and info[0]==4:defeated_bosses[key]=true
	stats["visited"]=visited_rooms.size()
	stats["cleared"]=won_rooms.size()
	stats["bosses"]=defeated_bosses.size()
	last_state=s.duplicate()
	if is_terminal():
		terminal=true
		stats["result"]="victory" if s[21]>0.0 else "defeat"
		stats["cause"]=int(s[33])
		stats["seed"]=game.seed
		game.paused=false;game.expanded=false
		settings_open=false;inventory_open=false;confirm_quit=false
		end_selection=0
		records.push_front(stats.duplicate(true))
		if records.size()>20:records.resize(20)
		save_records()

func open_settings():
	if settings_open:return
	settings_return_pause=game.paused
	if not game.menu and not is_terminal():game.paused=true
	settings_open=true;settings_selection=0
	input.suppress_until_release()

func close_settings():
	settings_open=false
	if not game.menu:game.paused=settings_return_pause
	input.suppress_until_release()

func open_inventory():
	if game.menu or not state_ready() or is_terminal():return
	inventory_return_pause=game.paused
	game.paused=true;inventory_open=true
	input.suppress_until_release()

func close_inventory():
	inventory_open=false;game.paused=inventory_return_pause
	input.suppress_until_release()

func open_map():
	if game.menu or not state_ready() or is_terminal() or in_corridor():return
	map_return_pause=game.paused
	game.expanded=true;map_focus=int(game.state[9]);map_message=""
	input.suppress_until_release()

func close_map():
	game.expanded=false;game.paused=map_return_pause
	input.suppress_until_release()

func _move_map(step:Vector2i):
	var rows=_explored_map_rows119()
	if not rows.has(map_focus):map_focus=int(game.state[9])
	var from=Vector2i(map_focus%6,map_focus/6)
	var best=-1
	var score=99999
	for id in rows:
		var d=Vector2i(int(id)%6,int(id)/6)-from
		var forward=d.x*step.x+d.y*step.y
		var cross=absi(d.x*step.y-d.y*step.x)
		if forward<=0:continue
		var value=forward*10+cross*32
		if value<score:score=value;best=int(id)
	if best>=0:map_focus=best;map_message=""

func teleport_focus() -> bool:
	if not game.expanded or in_corridor() or not state_ready():return false
	var rows=_explored_map_rows119()
	if not rows.has(map_focus):return false
	if map_focus==int(game.state[9]):close_map();return true
	var info=rows[map_focus]
	if game.state[13]<=0.0:map_message="Сначала закончи бой";return false
	if info[2]<=0 or info[3]<=0:map_message="Руна недоступна";return false
	game.core.teleport(map_focus)
	game.refresh();observe(0.0)
	if int(game.state[9])==map_focus:
		close_map();return true
	map_message="Руна ещё недоступна"
	return false

func _interact(choice:int):
	if not can_simulate() or in_corridor():return
	var before=game.state.duplicate()
	game.core.interact(choice)
	game.refresh();observe(0.0)
	if game.state!=before and game.sounds.has("pickup"):game.sfx("pickup")

func _switch(slot:int):
	if not can_simulate():return
	game.core.switch_weapon(clampi(slot,0,1))
	game.refresh();observe(0.0)

func _pause():
	game.paused=not game.paused
	pause_selection=0
	input.suppress_until_release()

func _home():
	game.menu=true;game.expanded=false;game.paused=false
	settings_open=false;inventory_open=false;records_open=false;confirm_quit=false;confirm_exit_game122=false
	run_active=false;menu_focus=0
	game.room_art.hide()
	input.suppress_until_release()

func _retry(same_seed:bool=false):
	var seed_value=game.seed if same_seed else 0
	game.start_run(seed_value)
	if not run_active or stats.get("seed",-1)!=game.seed or terminal:reset_run()
	input.suppress_until_release()

func _back_command(cmd:String) -> bool:
	return cmd in ["back","pause","cancel_skill"]

func _mouse() -> Vector2:
	return game.get_local_mouse_position()

func _hit(r:Rect2) -> bool:
	return r.has_point(_mouse())

func _settings_input(cmd:String) -> bool:
	if _back_command(cmd) or cmd=="settings":close_settings();return true
	if cmd=="up":settings_selection=posmod(settings_selection-1,8)
	elif cmd=="down":settings_selection=posmod(settings_selection+1,8)
	elif cmd=="left":change_setting(settings_selection,-1)
	elif cmd=="right" or cmd=="confirm":change_setting(settings_selection,1)
	elif cmd=="click":
		for i in range(8):
			var r=Rect2(102,61+i*29,436,25)
			if _hit(r):
				settings_selection=i
				change_setting(i,-1 if _mouse().x<420 and i in [0,4] else 1);return true
		if _hit(Rect2(225,306,190,27)):close_settings()
	return true

func _map_input(cmd:String) -> bool:
	if _back_command(cmd) or cmd=="map":close_map();return true
	if cmd=="up":_move_map(Vector2i.UP)
	elif cmd=="down":_move_map(Vector2i.DOWN)
	elif cmd=="left":_move_map(Vector2i.LEFT)
	elif cmd=="right":_move_map(Vector2i.RIGHT)
	elif cmd=="confirm" or cmd=="interact0":teleport_focus()
	elif cmd=="click":
		if _hit(Rect2(62,314,160,29)):close_map();return true
		if _hit(Rect2(418,314,160,29)):teleport_focus();return true
		var q=(_mouse()-MAP_ORIGIN)/float(MAP_GAP)
		var x=floori(q.x);var y=floori(q.y)
		if x>=0 and x<6 and y>=0 and y<6:
			var id=y*6+x
			if _explored_map_rows119().has(id):
				map_focus=id;map_message=""
				teleport_focus()
	return true

func _menu_input(cmd:String) -> bool:
	if cmd=="settings" or cmd=="pause":open_settings();return true
	if cmd=="map":records_open=true;return true
	if cmd.begins_with("select_"):
		game.hero=clampi(int(cmd.substr(7))-1,0,4);menu_focus=0
	elif cmd=="up":menu_focus=0
	elif cmd=="down":menu_focus=3 if menu_focus==0 else menu_focus
	elif cmd=="left":
		if menu_focus==0:game.hero=posmod(game.hero-1,5)
		else:menu_focus=1 if menu_focus==3 else 3
	elif cmd=="right":
		if menu_focus==0:game.hero=posmod(game.hero+1,5)
		else:menu_focus=2 if menu_focus==3 else 3
	elif cmd=="confirm":
		if menu_focus==1:records_open=true;records_focus=0
		elif menu_focus==2:open_settings()
		else:_retry()
	elif cmd=="click":
		for i in range(5):
			if _hit(Rect2(31+i*116,112,112,135)):game.hero=i;menu_focus=0;return true
		if _hit(Rect2(220,267,200,34)):_retry()
		elif _hit(Rect2(31,267,170,34)):records_open=true;records_focus=0;menu_focus=1
		elif _hit(Rect2(440,267,169,34)):menu_focus=2;open_settings()
	return true

func _pause_rect122(index:int)->Rect2:
	return Rect2(PAUSE_FIRST122+Vector2(0,index*PAUSE_STEP122),PAUSE_SIZE122)

func _open_confirm122(to_desktop:bool):
	confirm_title1219=false
	confirm_exit_game122=to_desktop
	confirm_quit=true
	confirm_selection=0

func _cancel_confirm122():
	confirm_title1219=false
	confirm_quit=false
	confirm_exit_game122=false
	confirm_selection=0

func _exit_to_desktop122():
	# Single explicit action only after the user confirms the loss of this run.
	# Does not return to the hub or write a fictitious completed-run record.
	game.get_tree().quit()

func _accept_confirm122():
	if confirm_title1219:
		_cancel_confirm122()
		_home()
		game.show_title1219()
	elif confirm_exit_game122:
		_exit_to_desktop122()
	else:
		_home()

func _activate_pause(index:int):
	if game.tutorial_active1214 and index==4:_home();return
	match index:
		0:_pause()
		1:open_map()
		2:open_inventory()
		3:open_settings()
		4:_open_confirm122(false)
		5:_open_confirm122(false);confirm_title1219=true
		6:_open_confirm122(true)

func _pause_input(cmd:String) -> bool:
	if _back_command(cmd):_pause();return true
	if cmd=="settings":open_settings();return true
	if cmd=="inventory":open_inventory();return true
	if cmd=="map":open_map();return true
	if cmd=="home":_open_confirm122(false);return true
	if cmd=="up":pause_selection=posmod(pause_selection-1,PAUSE_COUNT122)
	elif cmd=="down":pause_selection=posmod(pause_selection+1,PAUSE_COUNT122)
	elif cmd=="confirm":_activate_pause(pause_selection)
	elif cmd=="click":
		for i in range(PAUSE_COUNT122):
			if _hit(_pause_rect122(i)):pause_selection=i;_activate_pause(i);break
	return true

func _end_action(index:int):
	match index:
		0:_retry(false)
		1:_home()

func _end_input(cmd:String) -> bool:
	if cmd=="reload_or_retry":_retry(false);return true
	if cmd=="home" or _back_command(cmd):_home();return true
	if cmd=="left":end_selection=posmod(end_selection-1,2)
	elif cmd=="right":end_selection=posmod(end_selection+1,2)
	elif cmd=="confirm":_end_action(end_selection)
	elif cmd=="click":
		for i in range(2):
			if _hit(Rect2(164+i*160,293,152,31)):end_selection=i;_end_action(i);break
	return true

func handle_input(event:InputEvent) -> bool:
	var cmd=input.event_command(event)
	if cmd=="mute":change_setting(1);return true
	if cmd=="fullscreen":change_setting(2);return true
	if cmd=="":return false
	if settings_open:return _settings_input(cmd)
	if records_open:
		if _back_command(cmd) or cmd=="map" or (cmd=="click" and _hit(Rect2(220,309,200,28))):records_open=false
		elif cmd=="up":records_focus=maxi(0,records_focus-1)
		elif cmd=="down":records_focus=mini(maxi(0,records.size()-7),records_focus+1)
		return true
	if inventory_open:
		if _back_command(cmd) or cmd=="inventory" or (cmd=="click" and _hit(Rect2(235,315,170,27))):close_inventory()
		return true
	if confirm_quit:
		if _back_command(cmd):_cancel_confirm122();return true
		if cmd in ["left","right"]:confirm_selection=1-confirm_selection
		if cmd=="confirm":
			if confirm_selection==1:_accept_confirm122()
			else:_cancel_confirm122()
		if cmd=="click":
			if _hit(Rect2(211,208,104,30)):_cancel_confirm122()
			elif _hit(Rect2(325,208,104,30)):_accept_confirm122()
		return true
	if game.menu:
		if game.core==null:return true
		return _menu_input(cmd)
	if not state_ready():return false
	if is_terminal():
		observe(0.0)
		return _end_input(cmd)
	if game.expanded:return _map_input(cmd)
	if game.paused:return _pause_input(cmd)
	match cmd:
		"settings":open_settings()
		"inventory":open_inventory()
		"back","pause":_pause()
		"map":open_map()
		"home":game.paused=true;_open_confirm122(false)
		"select_1":_switch(0)
		"select_2":_switch(1)
		"switch":_switch(1-int(game.state[16]))
		"interact0":_interact(0)
		"interact1":_interact(1)
		"interact2":_interact(2)
		"reload_or_retry":input.request_reload()
		_:return false
	return true

# Native canvas drawing helpers. These are called from Game._draw only.
func _text(value:String,x:float,y:float,size:int=10,color:Color=INK,width:float=0.0,center:bool=false):
	var s=size
	if width>0:
		while s>7 and game.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x>width:s-=1
	var tx=x
	if center:
		tx=x-game.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x/2.0
	game.label(value,tx,y,s,color)

func _panel(r:Rect2,col:Color=PANEL):
	Theme101.panel(game,r,col)

func _shade(alpha:float=0.91):
	# A translucent dimmer, not an opaque blank screen behind the artwork.
	Theme101.shade(game,clampf(alpha*.57,.34,.57))

func _button(r:Rect2,title:String,active:bool=false,enabled:bool=true):
	var hover=enabled and not input.using_pad() and _hit(r)
	var style:int=3 if not enabled else (1 if active or hover else 2)
	Theme101.panel(game,r,Color.WHITE,style)
	_text(title,r.get_center().x,r.position.y+r.size.y*.64,11,INK if enabled else MUTED,r.size.x-12,true)

func _title(title:String,subtitle:String=""):
	_text(title,320,35,19,GOLD,570,true)
	if subtitle!="":_text(subtitle,320,51,10,MUTED,565,true)

func _time(seconds:float) -> String:
	var s=maxi(0,int(seconds))
	return "%02d:%02d" % [s/60,s%60]

func _num(v) -> String:
	return str(int(v))

func _setting_label(i:int) -> String:
	return ["Громкость","Без звука","Режим экрана","Вертикальная синхронизация","Мёртвая зона стиков","Помощь при прицеливании","Мини-карта","Подсказки управления"][i]

func _on(v:bool) -> String:
	return "Вкл." if v else "Выкл."

func _setting_value(i:int) -> String:
	return [str(roundi(volume*100))+"%",_on(muted),"Полноэкранный" if fullscreen else "Оконный",_on(vsync_enabled),str(roundi(deadzone*100))+"%",_on(aim_assist),_on(show_minimap),_on(show_hints)][i]

func draw_settings():
	_shade();_panel(Rect2(84,17,472,326),BG)
	_title("НАСТРОЙКИ","Звук  /  экран  /  управление")
	for i in range(8):
		var r=Rect2(102,61+i*29,436,25)
		Theme101.panel(game,r,Color.WHITE,1 if settings_selection==i else 0)
		_text(_setting_label(i),r.position.x+9,r.position.y+17,10,INK,230)
		_text("‹",372,r.position.y+17,13,JADE,20,true)
		_text(_setting_value(i),449,r.position.y+17,11,GOLD,125,true)
		_text("›",523,r.position.y+17,13,JADE,20,true)
	_button(Rect2(225,306,190,27),"Назад   ["+input.hint("back")+"]")
	_text(input.controller_name(),96,339,8,MUTED,118)

func draw_menu_additions():
	if not settings_open and not records_open:
		_button(Rect2(31,267,170,34),"СТАТИСТИКА",menu_focus==1)
		_button(Rect2(440,267,169,34),"НАСТРОЙКИ",menu_focus==2)
		if menu_focus==3:Theme101.focus(game,Rect2(220,267,200,34))
		_text(input.controller_name(),320,345,9,JADE,280,true)
	if settings_open:draw_settings()
	elif records_open:draw_records()

func _pause_button122(r:Rect2,title:String,active:bool,enabled:bool=true,destructive:bool=false):
	var hover:bool=enabled and not input.using_pad() and _hit(r)
	var focused:bool=active or hover
	var style:int=2 if not enabled else (5 if destructive else (1 if focused else 4))
	Theme101.dark_panel122(game,r,style)
	if destructive and focused and enabled:
		Theme101.focus(game,r.grow(-2),Color("#a67970"))
	var color:=Color("#d7cabb") if enabled else Color("#817e82")
	if destructive and enabled:color=Color("#cba49d")
	if focused and enabled and not destructive:color=Color("#e2d4bd")
	_text(title,r.get_center().x,r.position.y+r.size.y*.65,11,color,r.size.x-16,true)

func draw_pause():
	Theme101.pause_shade122(game,.38)
	Theme101.dark_panel122(game,Rect2(190,26,260,306),3)
	_text("ПАУЗА",320,53,18,Color("#d4c3a9"),210,true)
	Theme101.rule(game,Vector2(244,63),Vector2(396,63),Color("#8d745e"))
	var names=["Продолжить","Карта","Снаряжение и реликвии","Настройки","В лобби","В главное меню","Выйти из игры"]
	for i in range(PAUSE_COUNT122):
		_pause_button122(_pause_rect122(i),names[i],pause_selection==i,i!=1 or not in_corridor(),i==6)

func draw_confirm():
	Theme101.pause_shade122(game,.53)
	Theme101.dark_panel122(game,Rect2(184,123,272,137),3)
	var title:="ВЫЙТИ ИЗ ИГРЫ?" if confirm_exit_game122 else "ПОКИНУТЬ ЗАБЕГ?"
	if confirm_title1219:title="В ГЛАВНОЕ МЕНЮ?"
	_text(title,320,146,15,Color("#d8aba1"),240,true)
	_text("Текущий прогресс будет потерян.",320,168,10,INK,248,true)
	_text("Завершённые забеги сохраняются.",320,185,9,MUTED,248,true)
	_pause_button122(Rect2(211,208,104,30),"Отмена",confirm_selection==0)
	_pause_button122(Rect2(325,208,104,30),"Выйти" if confirm_exit_game122 else "Покинуть",confirm_selection==1,true,true)

func _room_label(kind:int) -> String:
	return ROOM_NAMES[kind] if kind>=0 and kind<ROOM_NAMES.size() else "Комната"

func _room_col(kind:int) -> Color:
	return ROOM_COLORS[kind] if kind>=0 and kind<ROOM_COLORS.size() else MUTED

func draw_map():
	_shade(.95);_title("КАРТА ПОДЗЕМЕЛЬЯ","Этаж "+floor_progress_label()+"  •  "+current_world_name04()+"  •  "+input.hint("navigate")+" — выбор")
	_panel(Rect2(201,56,238,244),BG)
	_panel(Rect2(15,64,174,238),BG)
	_panel(Rect2(450,64,175,171),BG)
	var rows=_explored_map_rows119()
	for id in rows:
		var info=rows[id]
		var pos=MAP_ORIGIN+Vector2(int(id)%6,int(id)/6)*MAP_GAP+Vector2(13,13)
		for d in range(4):
			if info[1]&(1<<d):
				game.draw_line(pos,pos+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][d]*MAP_GAP,LINE,2)
	for id in rows:
		var info=rows[id]
		var pos=MAP_ORIGIN+Vector2(int(id)%6,int(id)/6)*MAP_GAP
		var kind=int(info[0]);var known=int(info[3])>0;var clear=int(info[2])>0
		var color=_room_col(kind)
		if not known:color=color.darkened(.62)
		elif not clear:color=color.darkened(.22)
		Theme101.map_tile(game,Rect2(pos,Vector2(MAP_TILE,MAP_TILE)),color,known,int(id)==int(game.state[9]),int(id)==map_focus)
		_text(["O","·","+","$","X","W","?","*"][clampi(kind,0,7)],pos.x+13,pos.y+18,13,INK if known else MUTED,21,true)
	_text("ЛЕГЕНДА",25,84,11,GOLD)
	for i in range(8):
		game.draw_rect(Rect2(25,94+i*23,10,10),_room_col(i))
		_text(ROOM_NAMES[i],43,103+i*23,9,INK,150)
	_text("Текущая",25,290,9,JADE)
	_text("ВЫБРАНО",459,84,11,GOLD)
	if rows.has(map_focus):
		var info=rows[map_focus]
		_text(_room_label(info[0]),459,103,10,GOLD,153)
		_text("Посещено" if info[3]>0 else "Не исследовано",459,121,9,MUTED,153)
		_text("Очищено" if info[2]>0 else "Опасность",459,138,9,MUTED,153)
		_text("Телепорт:" ,459,170,10,INK)
		var available=info[2]>0 and info[3]>0 and game.state[13]>0
		_text("Доступен" if available else "Недоступен",459,188,11,JADE if available else DANGER,155)
	if map_message!="":_text(map_message,459,218,10,DANGER,155)
	_button(Rect2(62,314,160,29),"Закрыть ["+input.hint("map")+"]")
	_button(Rect2(418,314,160,29),"Телепорт ["+input.hint("confirm")+"]",true)

func _weapon_name(id:int)->String:
	var names=game.WEAPONS
	return str(names[id]) if id>=0 and id<names.size() else "Оружие "+str(id)

func _rarity_label(r:int)->String:
	return RARITY_NAMES[clampi(r,0,RARITY_NAMES.size()-1)]

func draw_inventory():
	_shade();_panel(Rect2(30,18,580,333),BG)
	_title("СНАРЯЖЕНИЕ","Герой: "+str(game.NAMES[clampi(int(game.state[24]),0,4)])+"  •  Этаж "+floor_progress_label()+"  •  "+current_world_name04())
	var cd=PackedFloat32Array()
	if game.core.has_method("combat_data"):cd=game.core.combat_data()
	for i in range(2):
		var x=44+i*281
		Theme101.panel(game,Rect2(x,61,271,69),Color.WHITE,1 if int(game.state[16])==i else 0)
		var rar=int(cd[i]) if cd.size()>1 else 0
		var c=RARITY_COLORS[clampi(rar,0,RARITY_COLORS.size()-1)]
		_text(str(i+1)+". "+_weapon_name(int(game.state[14+i])),x+10,79,11,INK,248)
		_text(_rarity_label(rar),x+10,94,10,c,248)
		if int(game.state[16])==i and cd.size()>=12:
			_text("Урон: %.1f  •  интервал: %.2f с  •  энергия: %.1f" % [cd[9],cd[10],cd[11]],x+10,111,9,JADE,251)
			_text("Крит: %.0f%%   •   Магазин: %d" % [cd[5],int(cd[2])],x+10,123,8,MUTED,251)
		else:_text("Не выбрано" if int(game.state[16])!=i else "Экипировано",x+10,113,9,MUTED,252)
	_text("РЕЛИКВИИ",44,150,12,GOLD)
	var flags=int(game.state[32])
	for i in range(RELIC_NAMES.size()):
		var x=44+(i%2)*281
		var y=156+int(i/2)*26
		var on=(flags&(1<<i))!=0
		Theme101.panel(game,Rect2(x,y,271,24),Color.WHITE,0 if on else 3)
		if on:game.draw_rect(Rect2(x+2,y+5,1,14),GOLD)
		_text(RELIC_NAMES[i] if on else "Не открыто",x+8,y+11,9,GOLD if on else MUTED,253)
		_text(RELIC_TEXT[i] if on else "Найди в глубинах",x+8,y+21,8,INK if on else MUTED,253)
	_text("Время "+_time(stats.get("seconds",0.0))+"  •  Комнаты "+_num(stats.get("visited",0))+"  •  Побеждено "+_num(stats.get("kills",0)),44,294,10,JADE,554)
	_text("Монеты "+_num(game.state[6])+"  •  Реликвии "+str(_popcount(flags))+"  •  Энергия "+_num(game.state[5])+"%",44,309,10,MUTED,554)
	_button(Rect2(235,315,170,27),"Назад ["+input.hint("back")+"]")

func _summary_line(key:String,value:String,x:float,y:float):
	_text(key,x,y,10,MUTED,120)
	_text(value,x+126,y,12,INK,132)

func draw_result():
	_shade(.96);_panel(Rect2(61,14,518,335),BG)
	var won=game.state[21]>0.0
	_text("ПОГРУЖЕНИЕ ЗАВЕРШЕНО" if won else "ТЫ ПАЛ ВО ТЬМЕ",320,43,20,JADE if won else DANGER,492,true)
	var cause="Потерян последний запас здоровья"
	if stats.get("cause",0)==1:cause="Поражение от удара врага"
	elif stats.get("cause",0)==2:cause="Поражение от снаряда"
	_text(("Побеждены все "+str(total_floors())+" хранителей") if won else cause,320,61,10,GOLD if won else MUTED,480,true)
	var name=str(game.NAMES[clampi(int(game.state[24]),0,4)])
	_text(name+"    •    Seed "+str(game.seed),320,77,11,INK,480,true)
	Theme101.rule(game,Vector2(83,88),Vector2(557,88))
	_summary_line("Время",_time(stats.get("seconds",0.0)),82,111)
	_summary_line("Этажи",_num(game.state[23])+" / "+str(total_floors()),82,132)
	_summary_line("Враги",_num(game.state[22]),82,153)
	_summary_line("Хранители",_num(stats.get("bosses",0))+" / "+str(total_floors()),82,174)
	_summary_line("Комнаты",_num(stats.get("visited",0)),82,195)
	_summary_line("Зачищено",_num(stats.get("cleared",0)),82,216)
	_summary_line("Монеты",_num(game.state[6]),333,111)
	_summary_line("Заработано",_num(stats.get("earned",0)),333,132)
	_summary_line("Потрачено",_num(stats.get("spent",0)),333,153)
	_summary_line("Потеря HP","%.1f"%float(stats.get("hp_loss",0.0)),333,174)
	_summary_line("Рывки",_num(stats.get("dashes",0)),333,195)
	_summary_line("Навыки",_num(stats.get("skills",0)),333,216)
	Theme101.rule(game,Vector2(83,229),Vector2(557,229))
	_text("Реликвии: "+_num(stats.get("relics",0))+"   •   Макс. комбо: "+_num(stats.get("best_combo",0))+"   •   HP восстановлено: %.1f   •   Урон щиту: %.1f"%[float(stats.get("healed",0.0)),float(stats.get("armor_loss",0.0))],320,248,10,MUTED,478,true)
	_text(_weapon_name(int(game.state[14]))+"  /  "+_weapon_name(int(game.state[15])),320,267,10,GOLD,470,true)
	var names=["Новый забег","Главное меню"]
	for i in range(2):_button(Rect2(164+i*160,293,152,31),names[i],end_selection==i)
	_text(input.hint("navigate")+" — выбор   •   "+input.hint("confirm")+" — подтвердить",320,340,9,MUTED,470,true)

func draw_records():
	_shade();_panel(Rect2(45,18,550,330),BG);_title("ЖУРНАЛ ЗАБЕГОВ","Последние 20 завершённых погружений")
	if records.is_empty():
		_text("Здесь появятся итоги завершённых забегов.",320,166,12,MUTED,490,true)
	else:
		var wins=0
		for row in records:
			if row.get("result","")=="victory":wins+=1
		_text("Сохранено: "+str(records.size())+"   •   Побед: "+str(wins),62,65,10,GOLD,505)
		for i in range(mini(7,records.size()-records_focus)):
			var row=records[records_focus+i]
			var y=77+i*31
			var won=row.get("result","")=="victory"
			_panel(Rect2(62,y,516,27),PANEL)
			_text("ПОБЕДА" if won else "ПОРАЖЕНИЕ",71,y+17,9,JADE if won else DANGER,90)
			_text(str(game.NAMES[clampi(int(row.get("hero",0)),0,4)]),164,y+17,10,INK,80)
			_text(_time(float(row.get("seconds",0)))+"  •  "+_num(row.get("floors",0))+"/"+str(record_total_floors(row))+"  •  "+_num(row.get("kills",0))+" врагов",246,y+17,9,INK,183)
			_text("Seed "+str(row.get("seed",0)),436,y+17,9,MUTED,132)
	_button(Rect2(220,309,200,28),"Назад ["+input.hint("back")+"]")

func draw_overlay():
	# Main menu additions already own settings/records. A finished run may
	# remain in state when returning home; never paint its result over menu.
	if game.menu:return
	if is_terminal():draw_result();return
	if game.paused and not game.expanded and not inventory_open and not settings_open:draw_pause()
	if game.expanded:draw_map()
	if inventory_open:draw_inventory()
	if settings_open:draw_settings()
	if confirm_quit:draw_confirm()
	if can_simulate():draw_stage_intro04()
