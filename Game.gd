extends Node2D
const Catalog129=preload("res://WeaponCatalog129.gd")
const Theme101=preload("res://UITheme101.gd")
const WorldUI110=preload("res://WorldUI110.gd")
var world_ui110:RefCounted
const MapArt102=preload("res://MapArt102.gd")
const Art=preload("res://Art.gd")
const RoomArt=preload("res://RoomArt.gd")
const FX03=preload("res://FX110.gd")
const Input03=preload("res://Input07.gd")
const UI03=preload("res://CameraUI110.gd")
const CameraClass110=preload("res://Camera110.gd")
const DeathClass110=preload("res://Death110.gd")
const Hub05=preload("res://RefugeHub101.gd")
const HubBackdrop05=preload("res://HubBackdrop05.gd")
const RushState09=preload("res://RushState09.gd")
var campaign_start10=preload("res://CampaignStart10.gd").new()
const RARITY_COLORS=[Color("#aabdc8"),Color("#70b9ef"),Color("#c091e8"),Color("#f5b758")]
const KIND_NAMES=["Начальная","Боевая","Сокровищница","Магазин","Босс","Магазин","Тайник","Магазин","Проклятый сундук","Зал испытаний","Обет чемпиона","Алтарь","Пленник","Святилище"]
const KIND_COLORS=[Color("#849b9b"),Color("#536971"),Color("#caab63"),Color("#7098b3"),Color("#ac6171"),Color("#7098b3"),Color("#718b83"),Color("#7098b3"),Color("#d288a8"),Color("#cba971"),Color("#d78b6e"),Color("#9ac3a1"),Color("#8ebcc2"),Color("#ba9bd0")]
const NAMES=["Каин","Сера","Вейл","Бран","Рэн"]
const ROLES=["Самурай","Стрелок","Адепт","Громила","Тень"]
const SKILLS=["Волна клинка","Критический залп","Кольцо стазиса","Барьер и удар","Теневой рывок"]
const BIOMES=["Затопленные крипты","Споровые пещеры","Магматические кузни","Бездна пустоты","Затонувший Р’льех","Забытые гробницы","Космическая обсерватория","Чёрная роща","Пещеры нечистот","Ядерный хаос"]
const BOSSES=["Погребальный регент","Матерь спор","Кузнец из обсидиана","Око пустоты","Ктулху · Великий Древний","Ньярлатхотеп · Ползучий хаос","Йог-Сотот · Врата и Ключ","Шуб-Ниггурат · Мать тысячи младших","Абхот · Источник нечистот","Азатот · Ядерный хаос"]
const WEAPONS=["Рунный меч","Пистолет","Арбалет","Тяжёлый молот","Кинжалы","Посох молний","Проклятый револьвер","Костяной дробовик","Ледяной жезл","Рельсотрон пустоты","Трезубец прилива","Скипетр масок","Призма врат","Плеть Чёрной рощи","Кислотный посох Абхота","Ядро ядерного хаоса","Чёрная катана","Полярная катушка","Глефа зеркала","Гниющий сосуд","Фазовый гарпун","Копьё","Двуручный меч","Секира","Рапира","Булава","Боевая коса"]+Catalog129.NAMES
var core: Object
# Training owns an entirely separate simulated world; no campaign/meta writes.
var lesson_reveal:float=0.
const LESSON_SETTLE=2.5
func action_pending1217()->bool:
	if state.size()>34 and (state[31]>0. or state[34]>0.):return true
	var ult=core.ultimate_data()
	if ult.size()>5 and ult[5]>0.:return true
	if not core.melee_combo128().is_empty():return true
	var shots=core.shot_data()
	for i in range(0,shots.size()-5,6):
		if shots[i+4]<.5:return true
	return false
const LESSON_FADE=.46
const LESSON_REVEAL=.56
func lesson_shade()->float:
	if not tutorial_active1214 or paused or expanded or ui03.inventory_open or ui03.settings_open or ui03.confirm_quit:return 0.
	if lesson_reveal>0.:return smoothstep(0.,LESSON_REVEAL,lesson_reveal)
	var hold=.85 if tutorial_guide1214.dead() else LESSON_SETTLE
	return smoothstep(hold,hold+LESSON_FADE,tutorial_finish_age1214)

var tutorial_active1214:bool=false
var tutorial_finish_age1214:float=0.
var tutorial_prior_core1214:Object
var tutorial_prior_seed1214:int=0
var tutorial_prior_hero1214:int=0
var tutorial_prior_state1214=PackedFloat32Array()
var tutorial_guide1214:RefCounted
var tutorial_props1214:RefCounted
var art:RefCounted
var room_art:Node2D
var state=PackedFloat32Array()
var t=0.0
var hero=0
var menu=true
var expanded=false
var paused=false
var last_room=-1
var last_biome=-1
var last_seed=0
var player=Vector2(320,188)
var direction=Vector2.RIGHT
var moving=false
var seed=0
var font:Font=preload("res://PadGlyphs1225.gd").decorate(ThemeDB.fallback_font)
var muted=false
var fight114
var title1219
var title_reveal1219=0.
func show_title1219():
	title_reveal1219=0.
	title1219=preload("res://Title1219.gd").new(self)
	queue_redraw()

var score113
var sounds={}
var prev_fire=false
var prev_door=true
var prev_hp=6.0
var test_mode=false
var test_time=0.0
var test_stage=0
var input03:RefCounted
var ui03:RefCounted
var pad_rumble1225=preload("res://PadRumble1225.gd").new()
var camera110:RefCounted
var aim_cursor121:RefCounted
var ground_weapons124:RefCounted
var floor_cast126:RefCounted
var pickup_fx129:RefCounted
var reload_hud1213=preload("res://ReloadHUD1213.gd").new()
var death110:RefCounted
var fx:RefCounted
var hub05:RefCounted
var hub_backdrop05:Node2D
var corridor_active=false
var room_preview119:RefCounted
var boss_portal126:RefCounted
var corridor_dir=-1
var last_corridor=-2
var last_links=-1
var loot_message=""
var loot_timer=0.0
var last_event=0
func _ready():
	get_window().focus_exited.connect(pad_rumble1225.stop)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	aim_cursor121=preload("res://AimCursor121.gd").new()
	aim_cursor121.install()
	art=Art.new(self)
	room_art=RoomArt.new();add_child(room_art);room_art.z_index=-1
	room_art.hide()
	if not ClassDB.class_exists("VaultCore"):
		push_error("Rust GDExtension not loaded")
		return
	core=ClassDB.instantiate("VaultCore")
	fight114=preload("res://Combat114.gd").new(self)
	score113=preload("res://Audio113.gd").new(self)
	fx=FX03.new(self,art)
	ground_weapons124=preload("res://GroundWeapons124.gd").new(self)
	room_preview119=preload("res://RoomPreviewDraw119.gd").new(self)
	boss_portal126=preload("res://BossPortal126.gd").new()
	sounds={"pickup":true}
	world_ui110=WorldUI110.new(self)
	camera110=CameraClass110.new(self)
	death110=DeathClass110.new(self)
	input03=Input03.new(self)
	ui03=UI03.new(self,input03)
	tutorial_guide1214=preload("res://TutorialGuide1214.gd").new(self)
	if ResourceLoader.exists("res://TutorialProps1214.gd"):tutorial_props1214=load("res://TutorialProps1214.gd").new(self)
	hub_backdrop05=HubBackdrop05.new();add_child(hub_backdrop05);hub_backdrop05.z_index=-2
	hub05=Hub05.new(self,art,input03,hub_backdrop05)
	var args=OS.get_cmdline_user_args()
	if "--preview" in args:
		test_mode=true;start_run(123456)
	elif "--smoke" in args:
		test_mode=true;start_run(20261228)
	elif not "--qa-ui03" in args or "--title" in args:show_title1219()
	queue_redraw()
func start_tutorial1214()->bool:
	if not menu or tutorial_active1214 or core==null:return false
	var training: Object=ClassDB.instantiate("VaultCore")
	if training==null or not training.has_method("new_tutorial1214") or not training.has_method("tutorial_data1214"):return false
	training.new_tutorial1214(hero)
	var packet:PackedInt32Array=training.tutorial_data1214()
	if packet.size()<7 or packet[0]<=0:return false
	tutorial_prior_core1214=core;tutorial_prior_seed1214=seed;tutorial_prior_hero1214=hero;tutorial_prior_state1214=state.duplicate()
	core=training;tutorial_active1214=true
	seed=121400+hero
	if hub05!=null:hub05.cancel_transition()
	_tutorial_reset_scene1214()
	return true
func _tutorial_reset_scene1214():
	if not tutorial_active1214:return
	tutorial_finish_age1214=0.
	if boss_portal126!=null:boss_portal126.reset()
	reload_hud1213.reset()
	menu=false;expanded=false;paused=false;last_room=-1;last_biome=-1;last_seed=0;last_corridor=-2;last_links=-1;loot_timer=0.;last_event=0
	if fight114!=null:fight114.reset()
	if fx!=null:fx.reset();fx.serial113=core.attack_serial113()
	if camera110!=null:camera110.reset_run()
	if death110!=null:death110.reset();death110.prepare_hero(hero)
	refresh()
	# UI reset uses the top-level tutorial observe guard; no meta run begins.
	if ui03!=null:ui03.reset_run()
	if tutorial_guide1214!=null:tutorial_guide1214.reset();tutorial_guide1214.update()
	if input03!=null:input03.suppress_until_release()
	room_art.show()
func advance_tutorial1214()->bool:
	if not tutorial_active1214 or not core.has_method("tutorial_advance1214") or not core.tutorial_advance1214():return false
	_tutorial_reset_scene1214()
	return true
func retry_tutorial1214()->bool:
	if not tutorial_active1214 or not core.has_method("tutorial_retry1214") or not core.tutorial_retry1214():return false
	_tutorial_reset_scene1214()
	return true
func leave_tutorial1214():
	if not tutorial_active1214:return
	# Drop temporary training core; untouched live campaign object survives.
	core=tutorial_prior_core1214;seed=tutorial_prior_seed1214;hero=tutorial_prior_hero1214
	state=tutorial_prior_state1214.duplicate();tutorial_prior_core1214=null;tutorial_prior_state1214=PackedFloat32Array()
	lesson_reveal=0.;tutorial_active1214=false;menu=true;paused=false;expanded=false;corridor_active=false;corridor_dir=-1
	last_room=-1;last_biome=-1;last_seed=0;last_corridor=-2;last_links=-1;loot_timer=0.;last_event=0
	if tutorial_guide1214!=null:tutorial_guide1214.reset()
	if fight114!=null:fight114.reset()
	if fx!=null:fx.reset()
	if camera110!=null:camera110.reset_run()
	if death110!=null:death110.reset()
	if ui03!=null:
		ui03.settings_open=false;ui03.inventory_open=false;ui03.records_open=false;ui03.confirm_quit=false;ui03.confirm_exit_game122=false
		ui03.run_active=false;ui03.terminal=false;ui03.menu_focus=0
	if input03!=null:input03.suppress_until_release()
	if room_art!=null:room_art.hide()
	if hub05!=null:hub05.enter()
	queue_redraw()
func start_run(s:int=0):
	_start_mode09(s,0,-1)
func start_boss_rush09(s:int=0,previous_biome:int=-1)->bool:
	return _start_mode09(s,1,previous_biome)
func _start_mode09(s:int,mode:int,previous_biome:int)->bool:
	if core==null or tutorial_active1214:return false
	if ui03!=null and not ui03.prepare_meta_run110(hero):return false
	if mode==RushState09.RUSH:
		if not RushState09.available(core):return false
		var next_seed=s if s else RushState09.new_seed(seed)
		if previous_biome>=0:core.new_boss_rush_after_death(next_seed,hero,previous_biome)
		else:core.new_boss_rush(next_seed,hero)
		var d=RushState09.read(core)
		if d.is_empty() or d[3]!=RushState09.PREP or d[1]!=0 or d[4]!=-1 or (previous_biome>=0 and d[5]==previous_biome):
			push_error("Boss Rush: native restart returned invalid initial state")
			return false
		if hub05!=null:hub05.cancel_transition()
		seed=next_seed
	else:
		var chosen=campaign_start10.begin(core,hero,s,ui03.persist_enabled if ui03!=null else false)
		if chosen==0:return false
		seed=chosen
		if hub05!=null:hub05.cancel_transition()
	if boss_portal126!=null:boss_portal126.reset()
	reload_hud1213.reset()
	menu=false;expanded=false;paused=false;last_room=-1;last_corridor=-2;last_links=-1;loot_timer=0.0;last_event=0
	if fight114!=null:fight114.reset()
	if fx!=null:fx.reset();fx.serial113=core.attack_serial113()
	if camera110!=null:camera110.reset_run()
	if death110!=null:
		death110.reset()
		death110.prepare_hero(hero)
	refresh()
	if ui03!=null:
		ui03.begin_meta_run110()
		ui03.reset_run()
	room_art.show()
	return true
func refresh():
	state=core.state();player=Vector2(state[0],state[1])
	var idx=int(state[9]);var b=int(state[8]);var ls=int(state[12])
	var cr=core.corridor_data()
	corridor_active=cr.size()>0 and cr[0]>0
	if boss_portal126!=null:boss_portal126.observe(state,seed,corridor_active,t)
	corridor_dir=int(cr[1]) if corridor_active else -1
	if camera110!=null:camera110.changed_room(state,corridor_active,seed)
	if idx!=last_room or b!=last_biome or seed!=last_seed or last_corridor!=corridor_dir or last_links!=ls:
		last_room=idx;last_biome=b;last_seed=seed;last_corridor=corridor_dir;last_links=ls
		if corridor_active:
			var target_links=0
			var layout=core.map_data()
			for i in range(0,layout.size()-4,5):
				if layout[i]==int(cr[4]):target_links=int(layout[i+2]);break
			var preview_source:Dictionary={}
			var preview_target:Dictionary={}
			if core.has_method("corridor_room_preview119"):
				preview_source=core.corridor_room_preview119(0)
				preview_target=core.corridor_room_preview119(1)
			room_art.change_corridor(b,seed+idx*241,corridor_dir,seed+int(cr[4])*241,ls,target_links,preview_source,preview_target)
			if camera110!=null:
				var ts:PackedFloat32Array=preview_target.get("state",PackedFloat32Array())
				var arrival=[Vector2(320,297),Vector2(59,188),Vector2(320,84),Vector2(581,188)][corridor_dir]
				if ts.size()>=2:arrival=Vector2(ts[0],ts[1])
				camera110.set_corridor_target122(arrival)
			if room_preview119!=null:
				room_preview119.set_rooms(preview_source,preview_target,room_art.bridge113.origin_a,room_art.bridge113.origin_b)
		else:
			if room_preview119!=null:room_preview119.clear()
			room_art.change(b,seed+idx*241,int(state[11]),ls,core.obstacles_data(),int(state[10]))
	if corridor_active:camera110.bridge113(room_art.bridge113.camera(cr[2]),cr[2])
	var lt=core.loot_data()
	if lt.size()>=10:
		var e=int(lt[9])
		if e!=0 and e!=last_event:
			score113.cue("event%d"%clampi(e,0,48))
			loot_message=["","Получено оружие","Открыта реликвия","Здоровье восстановлено","Получены монеты","Обнаружен тайный проход","Недостаточно ресурсов","Уже использовано","Энергия восстановлена"][clampi(e,0,8)]
			if e==6 and ui03!=null and ui03.in_campaign_shop09():loot_message="Недостаточно монет"
			if e==9:loot_message="Боеприпасы пополнены"
			if e>=30:
				var world_notice:String=WorldUI110.event_for(e)
				if world_notice!="":loot_message=world_notice
			loot_timer=2.2
		last_event=e
func _input(e):
	if title1219!=null:
		title1219.handle(e)
		return
	if tutorial_active1214:
		if e is InputEventMouseButton and e.pressed and not Rect2(0,0,640,360).has_point(camera110.ui_mouse()):
			input03.suppress_until_release();return
		# Never route a training failure to the persistent normal-run result.
		if state.size()>21 and (state[20]>0. or state[21]>0.):return
	if death110!=null and death110.active:return
	if ui03!=null:ui03.handle_input(e)
	if aim_cursor121!=null and input03!=null:aim_cursor121.set_pad(input03.using_pad())
	if camera110!=null:camera110.sync_context()
func _process(dt):
	if input03!=null:input03.poll_connection1225()
	if input03!=null and pad_rumble1225!=null:
		var rumble_permit1225:bool=input03.using_pad() and input03.pad_connected1225() and not menu and not paused and not expanded and not corridor_active and ui03!=null and ui03.can_simulate() and get_window().has_focus()
		pad_rumble1225.frame(dt,input03.active_device,rumble_permit1225)
	if aim_cursor121!=null and input03!=null:aim_cursor121.set_pad(input03.using_pad())
	if score113!=null:score113.tick(dt)
	if title1219!=null:
		title1219.tick(dt)
		return
	title_reveal1219=maxf(0.,title_reveal1219-dt)
	if ui03!=null and not tutorial_active1214:ui03.tick_meta110(dt)
	var settling=false
	if tutorial_active1214 and tutorial_guide1214!=null:
		tutorial_guide1214.update()
		var guide=tutorial_guide1214
		var modal=paused or expanded or ui03.inventory_open or ui03.settings_open or ui03.confirm_quit
		if not modal and lesson_reveal>0.:
			lesson_reveal=maxf(0.,lesson_reveal-minf(dt,.05))
			if lesson_reveal<=0.:input03.suppress_until_release()
			queue_redraw()
			return
		if guide.finished() or guide.dead() or guide.completed():
			if not modal:
				var hold=.85 if guide.dead() else LESSON_SETTLE
				# Keep stepping the real simulation during the completion hold.
				settling=not guide.dead() and not guide.finished() and tutorial_finish_age1214<=hold and (tutorial_finish_age1214<hold or action_pending1217())
				if settling:
					tutorial_finish_age1214=minf(hold,tutorial_finish_age1214+minf(dt,.035))
				else:
					tutorial_finish_age1214+=minf(dt,.05)
					if tutorial_finish_age1214>=hold+LESSON_FADE:
						if guide.finished():leave_tutorial1214()
						elif (retry_tutorial1214() if guide.dead() else advance_tutorial1214()):
							lesson_reveal=LESSON_REVEAL
						else:tutorial_finish_age1214=0.
					queue_redraw()
					return
		else:tutorial_finish_age1214=0.
	t+=dt;loot_timer=maxf(0.0,loot_timer-dt)
	if camera110!=null:camera110.before_frame(dt)
	if menu and hub05!=null:
		if ui03==null or not ui03.archive_open110():hub05.update(dt)
		queue_redraw();return
	if hub05!=null and hub05.arrival_tick(dt):queue_redraw();return
	if not tutorial_active1214:
		if death110!=null and death110.tick(dt):queue_redraw();return
		if ui03!=null and ui03.tick_boss_rush09(dt):queue_redraw();return
	if (paused or expanded) and not menu and core!=null and core.has_method("reset_melee_combo128"):
		core.reset_melee_combo128()
		if fx!=null and fx.hero07!=null:fx.hero07.set_combo128(PackedFloat32Array())
	if ui03!=null and ui03.can_simulate():
		var ctl=input03.sample(dt,player,camera110.world_mouse() if camera110!=null else get_local_mouse_position())
		if settling:
			ctl={"move":Vector2.ZERO,"aim":direction,"fire":false,"dash":false,"skill":false,"reload":false}
		var v:Vector2=ctl["move"]
		direction=ctl["aim"]
		var firing:bool=ctl["fire"]
		var dash:bool=ctl["dash"]
		var skill:bool=ctl["skill"] and (not ui03.in_campaign_shop09() or input03.using_pad())
		if test_mode:
			test_time+=dt;v=Vector2.ZERO
			if test_time>0.8:
				var ls=int(state[12])
				if corridor_active:v=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][corridor_dir]
				elif int(state[10])==0:
					if ls&1:v=Vector2.UP
					elif ls&2:v=Vector2.RIGHT
					elif ls&4:v=Vector2.DOWN
					else:v=Vector2.LEFT
				else:direction=(Vector2(450,130)-player).normalized();firing=true
			if test_time>5 and test_stage==0:
				test_stage=1;_capture()
		moving=v.length()>0.0
		if bool(ctl.get("ultimate",false)):ui03.try_ultimate07(direction)
		core.step(dt,v,direction,firing,dash,skill,ctl["reload"])
		refresh()
		if world_ui110!=null:world_ui110.update_mimic126(dt)
		ui03.observe(dt)
		var current_hazards=core.hazards_data() if not corridor_active else PackedFloat32Array()
		if fx!=null:
			fx.ultimate07=core.ultimate_data()
			fx.enemy_anim06.set_identity112(core.enemy_identity112() if not corridor_active and core.has_method("enemy_identity112") else PackedInt32Array())
			if fx.hero07!=null:fx.hero07.set_move_input103(v)
			fx.set_boss_packets112(core)
			fx.muted=muted
			fx.audio_native113(core,state)
			fx.update(dt,state,core.actors() if not corridor_active else PackedFloat32Array(),core.shot_data() if not corridor_active else PackedFloat32Array(),core.drop_data() if not corridor_active else PackedFloat32Array(),current_hazards,direction,moving,muted,seed)
			fx.set_item_packets110(core,dt,state)
			fight114.update(dt,core.actors(),state)
		score113.sound.observe()
		score113.impacts(core.combat_fx_data())
		if camera110!=null:
			camera110.observe_native(state,current_hazards,fx)
			pad_rumble1225.observe_native(core,state,camera110.room_token,camera110.last_shot_response128,camera110.slam_events)
		if death110!=null and not tutorial_active1214:death110.observe(state)
	queue_redraw()
func _capture():
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im=get_viewport().get_texture().get_image()
	if im!=null:im.save_png("user://HollowVault-preview.png")
func label(s:String,x:float,y:float,size:int=10,c:Color=Theme101.INK):
	var p=Vector2(floorf(x),floorf(y))
	draw_string(font,p+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(.035,.024,.016,minf(.82,c.a*.82)))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(r:Rect2,c:Color=Color("#302925")):
	Theme101.panel(self,r,c,4 if r.size.y<40.0 else 0)

func bar(p:Vector2,w:float,h:float,ratio:float,c:Color):
	Theme101.bar(self,p,w,h,ratio,c)

func _hp_text122(v:float)->String:
	return ("%.1f"%maxf(0.,v)).trim_suffix(".0")
func minimap(big:bool):
	var origin=Vector2(214,76) if big else Vector2(572,7)
	var spacing=36 if big else 9
	var sz=26 if big else 7
	var md=core.map_data()
	if big:
		Theme101.shade(self,.54);panel(Rect2(201,56,238,238))
		label("КАРТА ПОДЗЕМЕЛЬЯ",225,48,14)
		var legend=input03.hint("map")+" — закрыть · "+input03.hint("navigate")+" — выбор · "+input03.hint("confirm")+" — телепорт" if input03.pad_connected1225() else input03.hint("map")+" — закрыть · клик по открытой руне — телепорт"
		label(legend,320.-font.get_string_size(legend,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x*.5,318,10)
	else:
		MapArt102.draw_local(self,MapArt102.rows_from(md),int(state[9]),Vector2(558,2))
		return
	MapArt102.draw_graph(self,MapArt102.rows_from(md),origin,spacing,sz,int(state[9]),-1,false)
func draw_menu():
	draw_rect(Rect2(0,0,640,360),Color("#111a24"))
	for y in range(0,360,16):
		for x in range(0,640,16):
			if x<32 or x>592 or y<32 or y>330:art.wall(x,y,0,8)
	art.glow(Vector2(320,68),Color("#62b0b4"),.7,100)
	label("H O L L O W   V A U L T",135,57,22,Color("#d0eced"))
	label("ПОДЗЕМЕЛЬЯ БЕЗ ВОЗВРАТА  •  v0.12.25",207,79,10,Color("#92b8be"))
	label("ВЫБЕРИ ГЕРОЯ",264,103,10,Color("#beae8e"))
	for i in range(5):
		var x=31+i*116
		Theme101.panel(self,Rect2(x,112,112,135),Color.WHITE,1 if i==hero else 0)
		draw_set_transform(Vector2(x+48,163),0,Vector2(2.0,2.0))
		art.hero(Vector2.ZERO,i,t,false)
		draw_set_transform(Vector2.ZERO)
		label(str(i+1)+"  "+NAMES[i],x+13,200,12)
		label(ROLES[i],x+13,215,10,Color("#82b4b8"))
		label(SKILLS[i],x+6,234,9,Color("#c1ab84"))
	Theme101.panel(self,Rect2(220,267,200,34),Color.WHITE,2);label("НАЧАТЬ ПОГРУЖЕНИЕ",247,290,13)
	var legend=input03.hint("navigate")+" — выбор   "+input03.hint("confirm")+" — начать"
	label(legend,320.-font.get_string_size(legend,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x*.5,322,10,Color("#758e9b"))
func _draw():
	if title1219!=null:
		title1219.draw()
		return
	_draw_scene1216()
	if title_reveal1219>0.:
		camera110.begin_hud()
		draw_rect(Rect2(0,0,640,360),Color(.022,.016,.042,title_reveal1219/.45))
	if tutorial_active1214:
		var opacity=lesson_shade()
		if opacity>0.:
			draw_set_transform(-position/scale,0.,Vector2.ONE/scale)
			draw_rect(Rect2(0,0,640,360),Color(.038,.032,.055,opacity))
			camera110.begin_hud()

func _draw_scene1216():
	if art==null:return
	if camera110!=null:camera110.begin_world()
	if menu or state.is_empty():
		if hub05!=null:hub05.draw()
		else:draw_menu()
		if ui03!=null and (hub05==null or not hub05.tutorial_busy1214()):ui03.draw_menu_additions();ui03.draw_overlay()
		return
	var b=int(state[8]);var k=int(state[10])
	if corridor_active:
		if room_preview119!=null:room_preview119.draw(t)
		fx.draw_corridor_hero(state,player,direction,moving)
		if camera110!=null:camera110.begin_hud()
		draw_hud03(b,k,true)

		if ui03!=null:ui03.draw_overlay()
		if tutorial_active1214 and tutorial_guide1214!=null:tutorial_guide1214.draw()
		return
	if tutorial_active1214 and tutorial_props1214!=null and tutorial_guide1214!=null:
		tutorial_guide1214.update()
		tutorial_props1214.draw_floor(tutorial_guide1214.stage(),tutorial_guide1214.data,player,t)
	# Animated ambient lights/room decor.
	for p in [Vector2(88,61),Vector2(239,61),Vector2(401,61),Vector2(552,61),Vector2(65,298),Vector2(575,298)]:
		art.torch(p,b,t)
	for i in range(16):
		var p=Vector2(60+int(art.h(i,seed,5)*510),76+int(art.h(i,seed,8)*222))
		if b not in [0,4]:art.rect(p.x+sin(t+i)*4,p.y+cos(t*.7+i)*3,1,1,Art.LIGHT[b].darkened(.3))
		else:draw_line(p,p+Vector2(3+sin(t+i)*2,0),Color("#546e77"),1)
	if floor_cast126==null:floor_cast126=preload("res://FloorArt126.gd").new(self)
	if core!=null and state[20]==0:floor_cast126.draw_ultimate(core.ultimate_data(),player)
	fx.draw_gates(state)
	draw_secret03()
	draw_loot03(b,k)
	fx.draw_hazards(core.hazards_data())
	fight114.occupied.clear()
	if world_ui110==null or not world_ui110.draw_cover(b):fx.draw_crates(core.crate_data(),b)
	if pickup_fx129==null:pickup_fx129=preload("res://PickupFX129.gd").new(self)
	if core.has_method("pickup_visual_data129"):fx.draw_drops(pickup_fx129.draw_live(core.pickup_visual_data129(),t))
	else:fx.draw_drops(core.drop_data())
	var ground124:PackedFloat32Array=core.ground_weapon_data124() if core.has_method("ground_weapon_data124") else PackedFloat32Array()
	if ground_weapons124!=null:ground_weapons124.draw(ground124,Vector2.ZERO,t)
	var a=core.actors()
	var status1212=preload("res://StatusSkill1212.gd")
	var statuses1212=status1212.packet(core)
	# Sort actor presentation by foot Y, preserving the packed Rust indices.
	var order=[]
	for i in range(0,a.size(),8):order.append(i)
	order.sort_custom(func(i,j):
		if a[i+5]!=a[j+5]:return a[i+5]>a[j+5]
		if a[i+1]!=a[j+1]:return a[i+1]<a[j+1]
		return i<j)
	for i in order:
		var p=Vector2(a[i],a[i+1]);var boss=a[i+5]>0
		if world_ui110==null or not world_ui110.draw_mimic(a,i,b):fx.draw_actor(a,i,b)
		status1212.draw_actor(self,a,i,statuses1212,t)
		if world_ui110!=null:world_ui110.champion_mark(a,i)

	if world_ui110!=null:world_ui110.draw_mimic_death126()
	fx.draw_final_boss113()
	fight114.draw_intentions()
	fx.draw_hazard_edges(core.hazards_data())
	fx.draw_projectiles(core.shot_data(),core.shot_visuals110() if core.has_method("shot_visuals110") else PackedInt32Array())
	if death110==null or not death110.draw_body():
		fx.draw_hero(state,player,direction,moving)
		status1212.draw_player(self,player,statuses1212,t)
	if pickup_fx129!=null and core.has_method("pickup_event_data129") and state[20]==0:pickup_fx129.draw_catches(core.pickup_event_data129(),player)
	fx.draw_core_fx(core.combat_fx_data())
	fx.draw_particles()
	# Terminal scene shows actual room + independent falling body only.
	if death110!=null and death110.active:return
	if ground_weapons124!=null:ground_weapons124.draw_hint(ground124,player,state[13]>0 and ui03.can_simulate() and not ui03.is_rush09())
	# Native mouse cursor already is the reticle; no duplicate overlay.
	if aim_cursor121!=null and input03!=null and input03.using_pad() and not paused and not expanded:
		aim_cursor121.draw_pad(self,input03.crosshair)
	if camera110!=null:
		camera110.begin_hud()
		camera110.draw_damage_feedback()
	# Boss HUD is painted last so giant hazard contours cannot cover its labels.
	for i in range(0,a.size(),8):
		if a[i+5]>0 and not expanded:
			# Only the boss name and its actual segmented meter, never a shared rectangle.
			var boss_title122:String=BOSSES[b]
			var boss_fs122:int=10 if b>=4 else 11
			var boss_tw122:float=font.get_string_size(boss_title122,HORIZONTAL_ALIGNMENT_LEFT,-1,boss_fs122).x
			label(boss_title122,331.-boss_tw122*.5,15,boss_fs122,Color("#d7c3c6"))
			fight114.health(a,i,true)
	draw_hud03(b,k,false)
	if loot_timer>0.0:
		panel(Rect2(214,294,212,19),Color(.08,.14,.18,.84));label(loot_message,223,307,10,Color("#e6cf91"))
	if ui03!=null:ui03.draw_overlay()
	if tutorial_active1214 and tutorial_guide1214!=null:tutorial_guide1214.draw()
	if hub05!=null:hub05.draw_arrival_fade()
func draw_secret03():
	var sd=core.secret_data()
	if sd.size()<1:return
	for i in range(4):
		if int(sd[0])&(1<<i)==0:continue
		var p=[Vector2(320,56),Vector2(592,188),Vector2(320,320),Vector2(48,188)][i]
		var c=Color("#b2a689");var pts=PackedVector2Array([p+Vector2(-5,-7),p+Vector2(1,-2),p+Vector2(-3,4),p+Vector2(5,8)])
		draw_polyline(pts,c.darkened(.65),3);draw_polyline(pts,c,1)
		art.glow(p,Color("#d6bd89"),.23+sin(t*3)*.10,15)
		if player.distance_to(p)<45 and ui03.show_hints:
			label(input03.hint("interact0")+" — исследовать",clampf(p.x-42,6,530),clampf(p.y+20,42,317),9,c)
func draw_loot03(b:int,k:int):
	if world_ui110!=null and world_ui110.draw_world_loot(b,k):return
	if ui03!=null and ui03.draw_rush_loot09(b,k):return
	if ui03!=null and ui03.draw_campaign_loot09(b,k):return
	if k==1:return
	var p=Vector2(320,188)
	if k==4:
		if state[13]>0:
			var drawn126:bool=boss_portal126!=null and boss_portal126.draw_live(self,state,t)
			if not drawn126 and b not in [4,5,6,7,8,9]:
				art.glow(p,Art.LIGHT[b],1.2,45)
				draw_arc(p,16+sin(t*3)*2,0,TAU,32,Art.LIGHT[b],2)
				draw_arc(p,23,0,TAU,24,Art.LIGHT[b].darkened(.3),1)
			if state[20]<=0. and state[21]<=0.:label(input03.hint("interact0")+(" — следующая битва" if ui03.is_rush09() else " — следующий этаж"),p.x-62,p.y+44,10)
		return
	var ld=core.loot_data()
	if ld.size()<10:return
	var offer_names=["","",""]
	match k:
		0:offer_names=["Запасное оружие","+1 макс. HP" if int(state[7])%3==0 else "Лечение и броня","Реликвия"]
		2:offer_names=["Реликвия","Монеты","Восстановление"]
		3:offer_names=["Лечение · 5","Энергия · 3","Оружие · 8"]
		5:offer_names=["Оружие","Оружие","Оружие"]
		6:offer_names=["Реликвия + монеты","Редкое оружие","Восстановление"]
		7:offer_names=["Реликвия · 6","−1 макс. HP","−35 энергии"]
	var spent=int(ld[7])
	var all_used=state[25]>0 and k!=3
	for i in range(3):
		var q=p+Vector2((i-1)*105,0)
		var id=int(ld[1+2*i]);var rr=clampi(int(ld[2+2*i]),0,3)
		var used=all_used or bool(spent&(1<<i))
		var cc=Color("#46535a") if used else (RARITY_COLORS[rr] if id>=0 else Color("#dcbb77"))
		art.block(q-Vector2(17,7),Vector2(34,14),Art.WALLS[b].lightened(.28))
		draw_rect(Rect2(q-Vector2(15,9),Vector2(30,2)),cc)
		if not used:art.glow(q-Vector2(0,4),cc,.32,19)
		if id>=0 and id<WEAPONS.size():
			art.weapon_at(q-Vector2(9,8),Vector2.RIGHT,id)
		else:
			draw_arc(q-Vector2(0,8),6,0,TAU,4,cc,2)
			draw_circle(q-Vector2(0,8),2,cc)
		if ld[8]>0 or player.distance_to(p)<100:
			var title=WEAPONS[id] if id>=0 and id<WEAPONS.size() else offer_names[i]
			label(("✓ " if used else input03.hint("interact"+str(i))+"  ")+title,q.x-49,q.y+19,8,cc)
			if id>=0 and not used:label(Catalog129.RANKS[rr],q.x-28,q.y+31,8,cc)
	if not all_used:label(KIND_NAMES[k],p.x-35,p.y-37,11,Color("#e3dace"))
# ID16 has a long blade; the HUD and inspection card use the approved
# separately authored inventory icon so it never overlaps text.
func draw_katana_icon091(r:Rect2):
	var tex:Texture2D=art.asset("katana_icon")
	if tex==null:tex=art.asset("weapon_16")
	if tex==null:
		label("?",r.get_center().x-3,r.get_center().y+4,10,Color("#adb7c2"));return
	var size=tex.get_size()
	if size.x<1.0 or size.y<1.0:return
	var factor=minf(r.size.x/size.x,r.size.y/size.y)
	var fit=size*factor
	draw_texture_rect(tex,Rect2(r.get_center()-fit*.5,fit),false)
func _draw_weapon_hud_icon091(p:Vector2,id:int):
	if id==16:draw_katana_icon091(Rect2(p+Vector2(-1,-8),Vector2(22,17)))
	elif id>=17 and id<=20:
		var tex:Texture2D=art.asset("weapon_%d"%id)
		if tex!=null:
			var sz=tex.get_size();var fit=(sz*minf(22./sz.x,17./sz.y)).round()
			draw_texture_rect(tex,Rect2((p+Vector2(10,0)-fit*.5).round(),fit),false)
	elif id>=21 and id<WEAPONS.size():
		# New melee UI reads the exact native direction-0 cel used on the
		# ground, at icon size rather than a full-length weapon over text.
		var cel:Rect2=preload("res://GroundWeapons124.gd").RECT[id]
		var atlas:Texture2D=art.asset("WeaponCels091/weapon_%d"%id)
		if atlas!=null:
			var fit=(cel.size*minf(22./cel.size.x,17./cel.size.y)).round()
			draw_texture_rect_region(atlas,Rect2((p+Vector2(10,0)-fit*.5).round(),fit),cel,Color.WHITE,false,true)
		else:
			var tex:Texture2D=art.asset("weapon_%d"%id)
			if tex!=null:
				var sz=tex.get_size();var fit=(sz*minf(22./sz.x,17./sz.y)).round()
				draw_texture_rect(tex,Rect2((p+Vector2(10,0)-fit*.5).round(),fit),false)
	else:art.weapon_at(p,Vector2.RIGHT,id)
func draw_hud03(b:int,k:int,in_corr:bool):
	var bars122=Theme101.Bars122
	var hp_max122:float=maxf(1.,state[3])
	bars122.draw(self,Vector2(7,4),106,10,state[2]/hp_max122,bars122.HP,roundi(hp_max122))
	label("HP "+_hp_text122(state[2])+"/"+_hp_text122(hp_max122),117,12,8,Color("#cda5a5"))
	bars122.draw(self,Vector2(7,17),69,6,state[4]/3.,bars122.ARMOR,3)
	bars122.draw(self,Vector2(7,25),69,7,state[5]/100.,bars122.MANA)
	label("◉ "+str(int(state[6])),82,28,10,Color("#e8bf68"))
	if not in_corr:
		var gd=core.generation_data()
		var count=int(gd[0]) if gd.size()>0 else int(core.map_data().size()/5)
		# Shop merchandise has permanent world plaques. Keep the two fixed
		# location rows above them instead of over the right-hand price.
		var region_y1210=16.0 if k in [3,5,7] else 76.0
		label(str(int(state[7])+1)+"/"+str(int(state[35]) if state.size()>35 else 4)+"   "+BIOMES[b],402,region_y1210,10)
		label(KIND_NAMES[k]+" · "+str(count)+" залов",402,region_y1210+11.,9,Color("#9ab6be"))
		if ui03.show_minimap:minimap(false)
	label("SEED "+str(seed),8,349,9,Color("#768a95"))
	var cd=core.combat_data()
	var ammo:PackedInt32Array=core.ammo_data() if core.has_method("ammo_data") else PackedInt32Array()
	var reload1213:Dictionary=reload_hud1213.sample(state,core,ammo,cd)
	reload_hud1213.trace.clear()
	for i in range(2):
		if ui03.weapon_slot_empty09(i) or (ui03.is_rush09() and (i==1 or not ui03.rush_weapon_ready09())):continue
		var x=185+i*113;Theme101.dark_panel122(self,Rect2(x,334,109,23),1 if int(state[16])==i else 0)
		var rr=clampi(int(cd[i]),0,3) if cd.size()>i else 0
		draw_rect(Rect2(x+8,337,93,1),Color(RARITY_COLORS[rr],.58 if int(state[16])==i else .35))
		_draw_weapon_hud_icon091(Vector2(x+7,346),int(state[14+i]))
		var name=WEAPONS[int(state[14+i])]
		if int(state[14+i])>=10 and int(state[14+i])<16:name=["Трезубец","Скипетр масок","Призма врат","Плеть рощи","Посох Абхота","Ядро Хаоса"][int(state[14+i])-10]
		if int(state[14+i])>=17 and int(state[14+i])<=20:name=["Катушка","Глефа зеркала","Гнилой сосуд","Фаз. гарпун"][int(state[14+i])-17]
		var j=i*5
		var has_ammo=ammo.size()>=10 and int(ammo[j+4]) in [2,3,4]
		var key_name="" if ui03.is_rush09() else input03.hint("slot"+str(i+1)) if input03.pad_connected1225() else input03.bindings122.display("slot"+str(i+1),true)
		var title=(key_name+"  " if not key_name.is_empty() else "")+name
		var title_fs=8
		while title_fs>7 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_fs).x>74.:title_fs-=1
		if font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_fs).x>74.:
			while name.length()>1 and font.get_string_size((key_name+"  " if not key_name.is_empty() else "")+name+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,title_fs).x>74.:name=name.left(-1)
			title=(key_name+"  " if not key_name.is_empty() else "")+name+"…"
		label(title,x+30,345 if has_ammo else 349,title_fs,RARITY_COLORS[rr])
		if has_ammo:
			var mode125=int(ammo[j+4])
			var reserve="∞" if mode125==2 else str(maxi(0,int(ammo[j+2])))
			var caption="%d/%d мана"%[int(ammo[j]),int(ammo[j+1])] if mode125==4 else "%d/%d +%s"%[int(ammo[j]),int(ammo[j+1]),reserve]
			label(caption,x+30,354,7,Color("#c8d3c7"))
			# Fixed 66x2 native-pixel strip between the two existing text baselines.
			if not reload1213.is_empty() and int(reload1213["slot"])==i:
				reload_hud1213.draw(self,Vector2(x+31,346),reload1213)
	var roll_cd122:float=(.85/1.5) if (int(state[32])&2)!=0 else (1.25/1.5)
	var skill_cd122:float=[5.4,5.8,6.7,7.2,5.0][clampi(int(state[24]),0,4)]*(.85 if (int(state[32])&16)!=0 else 1.)
	bars122.draw(self,Vector2(421,337),48,8,1-state[17]/roll_cd122,bars122.DASH)
	# Unique skill icon at native logical pixels; remaining strip retains
	# exactly the same cooldown value and button binding.
	preload("res://StatusSkill1212.gd").ability(self,Vector2(473,335),int(state[24]),false,false,.68+.32*clampf(1.-state[18]/skill_cd122,0.,1.))
	bars122.draw(self,Vector2(488,337),33,8,1-state[18]/skill_cd122,bars122.SKILL)
	var dash_hint:String=input03.hint("dash")
	var skill_hint:String=ui03._shop_buy_hint09()+" купить" if ui03.in_campaign_shop09() else input03.hint("skill")+" навык"
	var dash_fs=8 if font.get_string_size(dash_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x<=48. else 7
	var skill_fs=8 if font.get_string_size(skill_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x<=48. else 7
	label(dash_hint,421.+maxf(0.,(48.-font.get_string_size(dash_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,dash_fs).x)*.5),356,dash_fs)
	label(skill_hint,473.+maxf(0.,(48.-font.get_string_size(skill_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,skill_fs).x)*.5),356,skill_fs)
	ui03.draw_ultimate07()
	ui03.draw_rush_hud09()
	if world_ui110!=null:world_ui110.draw_hud()
	if cd.size()>12 and Catalog129.charged(int(state[14+int(state[16])])):
		bars122.draw(self,Vector2(421,326),100,5,cd[12],bars122.CHARGE);label("Заряд",425,324,8,Color("#dab7dc"))
	if cd.size()>3 and int(cd[3])>=2:label("КОМБО ×"+str(int(cd[3])),8,43,10,Color("#f3c383"))
	if not in_corr and state[13]==0 and k!=4 and not ui03.is_rush09():label("Волна "+str(int(state[26]))+"/"+str(int(state[27])),278,45,10,Color("#d7aa83"))

func sfx(k:String):
	if score113!=null:score113.cue(k)
func _exit_tree():
	if pad_rumble1225!=null:pad_rumble1225.stop()
	# Drain asynchronous texture requests only on exit, never during play.
	if fx!=null and fx.boss06!=null:
		var boss=fx.boss06
		for path in boss.pending101.keys():
			var status=ResourceLoader.load_threaded_get_status(path)
			if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
		boss.pending101.clear()
		if boss.yog118!=null:
			for path in boss.yog118.pending.keys():
				var status=ResourceLoader.load_threaded_get_status(path)
				if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
			boss.yog118.pending.clear()
	if aim_cursor121!=null:aim_cursor121.uninstall();aim_cursor121=null
	if ui03!=null and not tutorial_active1214 and ui03.has_method("finish_meta_on_exit110"):ui03.finish_meta_on_exit110()
	score113=null
	sounds.clear()
	death110=null;camera110=null
	pickup_fx129=null;floor_cast126=null;ground_weapons124=null;world_ui110=null;fx=null;ui03=null;input03=null;core=null;art=null