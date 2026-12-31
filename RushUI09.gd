extends "res://UI07.gd"
const WorldUI110=preload("res://WorldUI110.gd")
const MapArt102=preload("res://MapArt102.gd")
# Boss Rush is a separate native run mode. Campaign code keeps its ordinary
# input, inventory, saves and results. The only persisted addition is an
# independent records file, and tests still use the inherited QA flags.
const Rush09=preload("res://RushState09.gd")
const RUSH_RECORDS09:String="user://hollow_vault_boss_rush_09.cfg"
const DEATH_SECONDS09:float=1.75
const RUSH_GOLD09=Color("#efbd75")
const RUSH_RED09=Color("#d47779")
const BIOME_RUNE09=[Color("#55c4ca"),Color("#69d8ba"),Color("#ff973a"),Color("#dc62ad"),Color("#5fe0ab"),Color("#e47159"),Color("#aba6f4"),Color("#b7c86a"),Color("#bd89cc"),Color("#ef67b1")]
const RUSH_DEATH_BACK09=Rect2(232,268,176,29)
const RECORD_CAMPAIGN09=Rect2(62,48,251,25)
const RECORD_RUSH09=Rect2(327,48,251,25)
var rush_records09:Array=[]
var record_mode09:int=0
var record_scope09:bool=false
var death_pending09:bool=false
var death_age09:float=0.0
var death_biome09:int=-1
var death_stage09:int=0
var death_seed09:int=0
var restart_failed09:bool=false
var rush_notice09:String=""
var rush_notice_age09:float=0.0
var campaign_notice09:String=""
var campaign_notice_age09:float=0.0

func _init(host,controls):
	super(host,controls)
	if "--qa-rush09" in OS.get_cmdline_user_args():persist_enabled=false
	if persist_enabled:_load_rush_records09()

func rush_data09()->PackedInt32Array:
	if game==null or game.menu:return PackedInt32Array()
	return Rush09.read(game.core)

func is_rush09()->bool:
	return not rush_data09().is_empty()

func weapon_slot_empty09(slot:int)->bool:
	var index=14+clampi(slot,0,1)
	if game.state.size()<=index:return true
	var id=int(game.state[index])
	return id<0 or id>=game.WEAPONS.size()

func _weapon_name(id:int)->String:
	if id<0 or id>=game.WEAPONS.size():return "Пусто"
	return super._weapon_name(id)

func rush_weapon_ready09()->bool:
	var d=rush_data09()
	return d.is_empty() or not weapon_slot_empty09(0)

func total_floors()->int:
	var d=rush_data09()
	return d[2] if not d.is_empty() else super.total_floors()

func is_terminal()->bool:
	var d=rush_data09()
	return (not d.is_empty() and d[3] in [Rush09.DEAD,Rush09.FINISHED]) or super.is_terminal()

func _load_rush_records09():
	var cfg=ConfigFile.new()
	if cfg.load(RUSH_RECORDS09)!=OK:return
	var value=cfg.get_value("runs","history",[])
	if value is Array:
		for row in value:
			if row is Dictionary and row.has("seed") and row.has("result"):
				rush_records09.append(row)
			if rush_records09.size()>=20:break

func _write_rush_fields09(row:Dictionary,d:PackedInt32Array):
	if d.is_empty():return
	row["run_mode"]=Rush09.RUSH
	row["floors"]=Rush09.defeated(d)
	row["bosses"]=Rush09.defeated(d)
	row["total_floors"]=d[2]
	row["fatal_biome"]=d[5] if d[3]==Rush09.DEAD else -1
	if d[3]==Rush09.DEAD:row["result"]="defeat"
	elif d[3]==Rush09.FINISHED:row["result"]="victory"

func save_records():
	# Base UI04 pushes into records just before calling this method. While the
	# native rush observe runs we give it the independent rush_records array.
	# Its own campaign records array and cfg are never overwritten.
	if not record_scope09:
		super.save_records();return
	var d=rush_data09()
	if not records.is_empty():_write_rush_fields09(records[0],d)
	if not persist_enabled:return
	var cfg=ConfigFile.new()
	cfg.load(RUSH_RECORDS09)
	cfg.set_value("runs","history",records)
	if cfg.save(RUSH_RECORDS09)!=OK:push_warning("Hollow Vault: rush history not saved")

func observe(dt:float):
	var d=rush_data09()
	if d.is_empty():
		super.observe(dt)
		campaign_notice_age09=maxf(0.0,campaign_notice_age09-clampf(dt,0.0,0.1))
		return
	var outer=record_scope09
	var campaign_records=records
	if not outer:
		records=rush_records09;record_scope09=true
	# Reentrant base reset_run() calls observe(0) as part of initialization.
	# Do not swap records a second time.
	super.observe(dt)
	_write_rush_fields09(stats,d)
	if not outer:
		rush_records09=records;records=campaign_records;record_scope09=false
	rush_notice_age09=maxf(0.0,rush_notice_age09-clampf(dt,0.0,0.1))

func reset_run():
	death_pending09=false;death_age09=0.0;death_biome09=-1;death_stage09=0
	death_seed09=0;restart_failed09=false;rush_notice09="";rush_notice_age09=0.0
	campaign_notice09="";campaign_notice_age09=0.0
	super.reset_run()
	_write_rush_fields09(stats,rush_data09())

func _interact(choice:int):
	if choice==0 and can_simulate() and not in_corridor() and not is_rush09() and game.state[13]>0 and game.core.has_method("ground_weapon_data124"):
		var token:int=preload("res://GroundWeapons124.gd").token_near(game.core.ground_weapon_data124(),game.player)
		if token>=0:
			game.core.pick_ground_weapon124(token);game.refresh();observe(0.0);input.suppress_until_release();return
	if game.world_ui110!=null and game.world_ui110.handle_interact(choice):return
	var d=rush_data09()
	if d.is_empty():
		if _interact_campaign_economy09(choice):return
		super._interact(choice);return
	if d[3]!=Rush09.PREP:
		# Arena clear uses the real portal interaction from VaultCore.
		super._interact(choice);return
	if not can_simulate() or in_corridor():return
	if d[4]>=0:
		_notice09("Оружие выбрано. Иди к двери справа.");return
	var data=Rush09.chests(game.core)
	if data.is_empty():return
	var chest=choice
	if choice==0:
		# E / pad X interacts with whichever real chest is physically closest.
		# Q and X (RB / LB) retain their explicit indices.
		var nearest=INF
		chest=-1
		for i in range(3):
			var j=i*Rush09.CHEST_STRIDE
			if int(data[j+4])!=0:continue
			var distance=game.player.distance_squared_to(Vector2(data[j],data[j+1]))
			if distance<nearest:nearest=distance;chest=i
	if chest<0 or chest>2:return
	if int(data[chest*Rush09.CHEST_STRIDE+4])!=0:return
	# Core validates room, proximity, locked choices and one-shot equip.
	var ok=bool(game.core.choose_rush_weapon(chest))
	game.refresh();observe(0.0)
	if ok:
		_notice09("Оружие выбрано. Бой ждёт за правой дверью.")
		if game.has_method("sfx"):
			var sound_map=game.get("sounds")
			if sound_map is Dictionary and sound_map.has("pickup"):game.sfx("pickup")
	else:_notice09("Подойди ближе к сундуку.")

func _notice09(message:String):
	rush_notice09=message;rush_notice_age09=1.7

func _switch(slot:int):
	# A rush offers a single chosen weapon. The native core also rejects
	# the secondary slot, so this is not merely a visual restriction.
	if is_rush09() or weapon_slot_empty09(slot):return
	super._switch(slot)

func teleport_focus()->bool:
	if is_rush09():
		map_message="В режиме боссов проходи через настоящий коридор.";return false
	return super.teleport_focus()

func _home():
	death_pending09=false;restart_failed09=false;death_age09=0.0
	super._home()

func _retry(same_seed:bool=false):
	if not is_rush09():
		super._retry(same_seed);return
	var next_seed=game.seed if same_seed else Rush09.new_seed(game.seed)
	if not bool(game.start_boss_rush09(next_seed,-1)):_home()
	else:input.suppress_until_release()

func _begin_death09(d:PackedInt32Array):
	if death_pending09:return
	# Existing stats observer records this specific defeated run exactly once.
	observe(0.0)
	death_pending09=true;death_age09=0.0;restart_failed09=false
	death_biome09=d[5];death_stage09=d[1]+1
	death_seed09=Rush09.new_seed(game.seed)
	input.suppress_until_release()

func _restart_death09():
	if not death_pending09 or restart_failed09:return
	# Capture biome before the new_run call. The native after-death method
	# excludes it and chooses a fresh ordered run with all progress reset.
	var seed_value=death_seed09;var previous=death_biome09
	if previous<0 or not game.has_method("start_boss_rush09") or not bool(game.start_boss_rush09(seed_value,previous)):
		restart_failed09=true;return
	input.suppress_until_release()

func tick_boss_rush09(dt:float)->bool:
	# Called every game frame before can_simulate(), including terminal states.
	var d=rush_data09()
	if d.is_empty() or d[3]!=Rush09.DEAD:return false
	_begin_death09(d)
	if restart_failed09:return true
	death_age09=minf(DEATH_SECONDS09,death_age09+clampf(dt,0.0,0.1))
	if death_age09>=DEATH_SECONDS09:_restart_death09()
	return true

func _record_page_input09(cmd:String)->bool:
	if cmd=="mute":change_setting(1);return true
	if cmd=="fullscreen":change_setting(2);return true
	if _back_command(cmd) or cmd=="map" or (cmd=="click" and _hit(Rect2(220,309,200,28))):
		records_open=false;return true
	if cmd in ["left","right"]:
		record_mode09=1-record_mode09;records_focus=0;return true
	if cmd=="click":
		if _hit(RECORD_CAMPAIGN09):record_mode09=0;records_focus=0
		elif _hit(RECORD_RUSH09):record_mode09=1;records_focus=0
		return true
	var rows=rush_records09 if record_mode09==1 else records
	if cmd=="up":records_focus=maxi(0,records_focus-1)
	elif cmd=="down":records_focus=mini(maxi(0,rows.size()-7),records_focus+1)
	return cmd!=""

func handle_input(event:InputEvent)->bool:
	var d=rush_data09()
	if not d.is_empty() and d[3]==Rush09.DEAD:
		_begin_death09(d)
		var cmd=input.event_command(event)
		if cmd=="mute":change_setting(1);return true
		if cmd=="fullscreen":change_setting(2);return true
		if _back_command(cmd) or (cmd=="click" and _hit(RUSH_DEATH_BACK09)):
			_home();return true
		if cmd=="confirm" and not restart_failed09:_restart_death09()
		return true
	if records_open:return _record_page_input09(input.event_command(event))
	if game.menu and not settings_open and game.hub05!=null and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		var local=game.get_global_transform_with_canvas().affine_inverse()*event.position
		input.event_command(event)
		if game.hub05.select_hero_at09(local):return true
	# F purchases in an actual safe campaign shop only; it is still the
	# ordinary combat skill everywhere else. Controller X already routes E.
	if in_campaign_shop09() and can_simulate() and input.bindings122.pressed_event(event) and input.bindings122.matches("skill",event):
		input.event_command(event);_interact(0);return true
	return super.handle_input(event)

func draw_stage_intro04():
	# The rush preparation room carries its own boss/introduction header.
	if not is_rush09():super.draw_stage_intro04()

func _boss_name09(biome:int)->String:
	var names=game.BOSSES
	return str(names[clampi(biome,0,names.size()-1)]) if not names.is_empty() else "Хранитель"

var chest_art126:RefCounted
func _chest_sprite09(p:Vector2,rarity:int,status:int,biome:int,claimed:bool=false,reward_id:int=-1):
	if chest_art126==null:chest_art126=preload("res://ChestArt126.gd").new(game)
	var chest_live126:bool=not in_corridor()
	var chest_room126:String=str(int(game.state[7]))+":"+str(int(game.state[9])) if game.state.size()>9 else "unknown"
	var chest_run126:String=str(game.seed)
	if chest_art126.draw(p,rarity,status,biome,claimed,chest_live126,chest_run126,chest_room126,game.t,game.player,reward_id):return
	# Crisp original pixel-native chest. Status and position come from native
	# data, not a guessed collision or separate visual state machine.
	var c:Color=RARITY_COLORS[clampi(rarity,0,3)]
	var rune:Color=BIOME_RUNE09[clampi(biome,0,9)]
	if status==2:c=c.darkened(.68);rune=rune.darkened(.65)
	var wood=Color("#40313a") if status!=2 else Color("#211f26")
	var lid=wood.lightened(.20)
	var q=p.round()
	game.draw_rect(Rect2(q.x-20,q.y+8,40,5),Color(0,0,0,.40))
	game.draw_rect(Rect2(q.x-17,q.y-7,34,17),Color("#151720"))
	game.draw_rect(Rect2(q.x-16,q.y-5,32,14),wood)
	game.draw_rect(Rect2(q.x-15,q.y+5,30,3),wood.darkened(.35))
	for side in [-1,1]:
		var x=q.x+side*12
		game.draw_rect(Rect2(x-2,q.y-6,4,16),c.darkened(.45))
		game.draw_rect(Rect2(x-2,q.y-5,1,13),c)
		for y in [-4,6]:game.draw_rect(Rect2(x,q.y+y,1,1),c.lightened(.20))
	if status==1:
		game.draw_colored_polygon(PackedVector2Array([q+Vector2(-16,-7),q+Vector2(-13,-16),q+Vector2(13,-16),q+Vector2(16,-7)]),wood.darkened(.40))
		game.draw_line(q+Vector2(-13,-16),q+Vector2(13,-16),c,1)
		game.draw_rect(Rect2(q.x-13,q.y-6,26,4),Color("#111620"))
		game.draw_rect(Rect2(q.x-12,q.y-6,24,1),rune)
	else:
		game.draw_colored_polygon(PackedVector2Array([q+Vector2(-17,-8),q+Vector2(-14,-14),q+Vector2(14,-14),q+Vector2(17,-8)]),lid)
		game.draw_line(q+Vector2(-14,-14),q+Vector2(14,-14),c,1)
		game.draw_rect(Rect2(q.x-3,q.y-9,6,8),c.darkened(.25))
		game.draw_rect(Rect2(q.x-1,q.y-7,2,4),rune.lightened(.18))
	game.draw_rect(Rect2(q.x-16,q.y+9,32,1),c.darkened(.2))
	if status==1 and not claimed:game.art.glow(q-Vector2(0,12),c,.45,22)
	elif status==0:
		var nearby=game.player.distance_to(q)<=30.0
		game.art.glow(q-Vector2(0,4),rune,.44 if nearby else .18+sin(game.t*2.7+rarity)*.06,20 if nearby else 16)
		if nearby:game.draw_rect(Rect2(q.x-19,q.y-15,38,26),Color(c,.82),false,1)

func _chest_name09(name:String,cx:float,base_y:float,color:Color,width:float):
	if game.font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=width:
		_text(name,cx,base_y+11,9,color,width,true)
		return
	var words=name.split(" ",false)
	if words.size()<2:
		_text(name,cx,base_y+23,8,color,width,true)
		return
	var first=words[0]
	var rest=""
	for i in range(1,words.size()):
		rest+=(" " if rest!="" else "")+words[i]
	_text(first,cx,base_y+10,9,color,width,true)
	_text(rest,cx,base_y+20,8,color,width,true)

func draw_rush_loot09(biome:int,kind:int)->bool:
	# Called for every live room, including rooms without chests. A visit
	# cannot resume an unfinished cosmetic reward animation after leaving.
	if chest_art126!=null and not in_corridor():
		chest_art126.sync_room1212(str(game.seed),str(int(game.state[7]))+":"+str(int(game.state[9])))
	# Call at the very start of Game.draw_loot03. Returning true replaces
	# ordinary start offers only in a real rush preparation room.
	var d=rush_data09()
	if d.is_empty() or d[3]!=Rush09.PREP or in_corridor():return false
	var data=Rush09.chests(game.core)
	if data.is_empty():return true
	var width=101.0
	for a in range(3):
		for z in range(a+1,3):
			if absf(data[a*5+1]-data[z*5+1])<28.0:width=minf(width,maxf(58.0,absf(data[a*5]-data[z*5])-6.0))
	for i in range(3):
		var j=i*Rush09.CHEST_STRIDE
		var p=Vector2(data[j],data[j+1])
		var weapon_id=int(data[j+2]);var rarity=clampi(int(data[j+3]),0,3);var status=int(data[j+4])
		var c:Color=RARITY_COLORS[rarity]
		_chest_sprite09(p,rarity,status,biome,false,weapon_id)
		# Contents are secret until the native opening transaction succeeds.
		var cx=clampf(p.x,56,584)
		if status==0:
			if show_hints and game.player.distance_to(p)<=30.:
				_text(input.hint("interact0")+" — открыть сундук",cx,p.y+22,9,GOLD,112,true)
		else:
			var top=p.y-53.0
			var card_rect=Rect2(cx-width*.5,top,width,31)
			Theme101.panel(game,card_rect,Color.WHITE,4)
			Theme101.rule(game,card_rect.position+Vector2(5,2),card_rect.position+Vector2(width-5,2),Color(c,.7) if status==1 else Color(MUTED,.65))
			var name="Сундук закрыт"
			if status==1 and weapon_id>=0 and weapon_id<game.WEAPONS.size():name=str(game.WEAPONS[weapon_id])
			_chest_name09(name,cx,top,c if status==1 else MUTED,width-4)
			var caption="Выбрано" if status==1 else "Недоступен"
			_text(caption,cx,top+29,8,c if status==1 else MUTED,width-4,true)
	if game.expanded:return true
	# Use the established top-center boss-bar lane, empty in safe prep.
	# Persistent health/map at the left/right and actual room stay clear.
	var banner=Rect2(168,4,326,29)
	Theme101.panel(game,banner,Color.WHITE,4)
	Theme101.rule(game,banner.position+Vector2(6,2),banner.position+Vector2(320,2),BIOME_RUNE09[clampi(biome,0,9)])
	_text(str(game.BIOMES[clampi(int(d[5]),0,game.BIOMES.size()-1)]),331,16,11,RUSH_GOLD09,314,true)
	var hint="Выход справа открыт • "+input.hint("interact0")+" — сменить оружие." if d[4]<0 else "Выход справа открыт. Войди в зал хранителя."
	_text(hint,331,28,9,INK,314,true)
	if rush_notice_age09>0.0:_text(rush_notice09,331,43,9,JADE,317,true)
	return true

func draw_rush_hud09():
	# Existing bottom gutter: seed at y349; weapons x185..407; other
	# ability panels begin x421. No overlap with boss HP or minimap.
	var d=rush_data09()
	if d.is_empty():
		if weapon_slot_empty09(1):
			var slot=Rect2(298,334,109,23)
			Theme101.dark_panel122(game,slot,2)
			_text("СЛОТ 2: ПУСТО",slot.get_center().x,349,8,MUTED,105,true)
		return
	_text("БОССЫ  •  "+str(d[1]+1)+"/"+str(d[2]),8,340,9,RUSH_GOLD09,169)
	# Paint an explicit inactive secondary slot over the established HUD
	# in this mode only; native switch_weapon is independently disabled.
	var r=Rect2(298,334,109,23)
	Theme101.dark_panel122(game,r,2)
	_text("СЛОТ 2: НЕДОСТУПЕН",r.get_center().x,349,8,MUTED,105,true)

func draw_inventory():
	super.draw_inventory()
	var d=rush_data09()
	if d.is_empty():
		if weapon_slot_empty09(1):
			Theme101.panel(game,Rect2(325,61,271,69),Color.WHITE,6)
			_text("ВТОРОЙ СЛОТ: ПУСТО",335,82,11,MUTED,250)
			_text("Найди или купи оружие в подземелье.",335,103,10,INK,251)
		return
	Theme101.panel(game,Rect2(325,61,271,69),Color.WHITE,6)
	_text("ВТОРОЙ СЛОТ НЕДОСТУПЕН",335,82,11,MUTED,250)
	_text("В битвах с боссами выбирается одно оружие.",335,102,9,INK,251)
	_text("Новый выбор — в следующей оружейной.",335,116,8,MUTED,251)

func draw_records():
	_shade();_panel(Rect2(45,18,550,330),BG)
	_title("ЖУРНАЛ ЗАБЕГОВ")
	_button(RECORD_CAMPAIGN09,"Кампания",record_mode09==0)
	_button(RECORD_RUSH09,"Битвы с боссами",record_mode09==1)
	var rows=rush_records09 if record_mode09==1 else records
	var wins=0
	for row in rows:
		if row.get("result","")=="victory":wins+=1
	_text("Сохранено: "+str(rows.size())+"   •   Побед: "+str(wins),62,86,10,GOLD,513)
	if rows.is_empty():
		_text("Здесь появятся итоги завершённых забегов.",320,173,12,MUTED,490,true)
	for i in range(mini(7,maxi(0,rows.size()-records_focus))):
		var row=rows[records_focus+i]
		var y=95+i*28
		var won=row.get("result","")=="victory"
		_panel(Rect2(62,y,516,25),PANEL)
		_text("ПОБЕДА" if won else "ПОРАЖЕНИЕ",71,y+16,9,JADE if won else DANGER,88)
		_text(str(game.NAMES[clampi(int(row.get("hero",0)),0,4)]),164,y+16,10,INK,80)
		var count=int(row.get("bosses",0)) if record_mode09==1 else int(row.get("floors",0))
		var label=" боссов" if record_mode09==1 else " этажей"
		_text(_time(float(row.get("seconds",0)))+"  •  "+str(count)+"/"+str(record_total_floors(row))+label,246,y+16,9,INK,183)
		_text("Seed "+str(row.get("seed",0)),436,y+16,9,MUTED,132)
	_text(input.hint("navigate")+" — вкладки / список",320,302,9,MUTED,510,true)
	_button(Rect2(220,309,200,28),"Назад ["+input.hint("back")+"]")

func _draw_death09(d:PackedInt32Array):
	var age=death_age09 if death_pending09 else 0.0
	var ratio=clampf(age/DEATH_SECONDS09,0.0,1.0)
	Theme101.shade(game,.45+.13*ratio)
	_panel(Rect2(103,64,434,242),Color("#20202c"))
	Theme101.rule(game,Vector2(114,72),Vector2(525,72),RUSH_RED09)
	_text("ТЫ ПАЛ ВО ТЬМЕ",320,101,20,RUSH_RED09,408,true)
	_text(_boss_name09(death_biome09 if death_biome09>=0 else d[5]),320,129,12,INK,410,true)
	_text("Побеждено: "+str(Rush09.defeated(d))+" / "+str(d[2]),320,151,10,MUTED,410,true)
	_text("Начнётся новый забег с другим хранителем",320,182,12,RUSH_GOLD09,410,true)
	_text("Новая оружейная и локация. Прогресс этой попытки будет сброшен.",320,201,9,INK,410,true)
	if restart_failed09:
		_text("Не удалось начать новый забег. Вернись в хаб.",320,229,10,RUSH_RED09,410,true)
	else:
		Theme101.bar(game,Vector2(151,219),338,7,ratio,RUSH_GOLD09)
		_text("Новый забег через %.1f с"%maxf(0.0,DEATH_SECONDS09-age),320,247,10,MUTED,408,true)
	_button(RUSH_DEATH_BACK09,"В хаб ["+input.hint("back")+"]")

func draw_result():
	super.draw_result()
	var d=rush_data09()
	if not d.is_empty() and d[3]==Rush09.FINISHED:
		# Replace title only. Keep native run stats, weapon info and buttons.
		Theme101.panel(game,Rect2(72,24,496,60),Color.WHITE,5)
		_text("ВСЕ ХРАНИТЕЛИ ПОВЕРЖЕНЫ",320,43,19,RUSH_GOLD09,490,true)
		_text("Битвы с боссами: "+str(d[2])+"/"+str(d[2]),320,61,10,GOLD,480,true)
		_text(str(game.NAMES[clampi(int(game.state[24]),0,4)])+"    •    Seed "+str(game.seed),320,77,11,INK,480,true)

func draw_overlay():
	var d=rush_data09()
	if not d.is_empty() and d[3]==Rush09.DEAD:
		_draw_death09(d);return
	super.draw_overlay()

func in_campaign_shop09()->bool:
	return not game.menu and state_ready() and not in_corridor() and Rush09.campaign_economy_available(game.core) and int(game.state[10]) in [3,5,7]

func _campaign_notice09(message:String):
	campaign_notice09=message;campaign_notice_age09=1.8

func _shop_buy_hint09()->String:
	return input.hint("interact0") if input.pad_connected1225() else input.hint("skill")

func _shop_item_name09(type:int,id:int)->String:
	if type==4:return "Боеприпасы"
	if type<0 or type>4:return ""
	match type:
		0:return _weapon_name(id)
		1:return "Лечение +3 HP"
		2:return "Энергия +50"
		3:return "Тайный талисман"
	return "Товар"

func _interact_campaign_economy09(choice:int)->bool:
	if game.menu or not state_ready() or not Rush09.campaign_economy_available(game.core):return false
	var kind=int(game.state[10])
	if kind==0:return true # safe start room has no free offers
	if not can_simulate() or in_corridor():return kind in [1,3,5,7]
	if kind in [3,5,7]:
		var data=Rush09.campaign_shop(game.core)
		if data.is_empty():return true
		var ix=choice
		if choice==0:
			ix=-1
			var distance=INF
			for i in range(3):
				var j=i*7
				if int(data[j+6])!=0 or int(data[j+2]) not in range(5):continue
				var d=game.player.distance_squared_to(Vector2(data[j],data[j+1]))
				if d<distance:distance=d;ix=i
		if ix<0 or ix>=3:_campaign_notice09("Все товары проданы.");return true
		var j=ix*7
		if int(data[j+2]) not in range(5):return true
		if int(data[j+6])!=0:
			_campaign_notice09("Этот товар уже куплен.");return true
		var p=Vector2(data[j],data[j+1])
		var price=int(data[j+5])
		var coins=int(game.state[6])
		var type=int(data[j+2]);var id=int(data[j+3])
		# Actual purchase/debit/grant is exclusively handled by Rust.
		super._interact(ix)
		var after=Rush09.campaign_shop(game.core)
		if after.size()==21 and int(after[j+6])==1:
			_campaign_notice09("Куплено: "+_shop_item_name09(type,id))
		elif game.player.distance_to(p)>30.0:_campaign_notice09("Подойди ближе к стойке.")
		elif coins<price:
			_campaign_notice09("Недостаточно монет: нужно "+str(price)+".")
		else:_campaign_notice09("Товар сейчас недоступен.")
		return true
	if kind==2:
		var reward=Rush09.campaign_reward(game.core)
		if reward.is_empty():return false
		if choice!=0 or int(reward[5])!=0:return true
		super._interact(0)
		var after_reward=Rush09.campaign_reward(game.core)
		if after_reward.size()==6 and int(after_reward[5])==1:_campaign_notice09("Награда получена.")
		return true
	if kind==1:
		var data=Rush09.campaign_chest(game.core)
		if data.is_empty():return false
		if choice!=0:return true
		var status=int(data[4])
		var p=Vector2(data[0],data[1])
		if status==2:
			if game.player.distance_to(p)<45:_campaign_notice09("Сундук откроется после боя.")
			return true
		if status==1:return true
		super._interact(0)
		var after=Rush09.campaign_chest(game.core)
		if after.size()==5 and int(after[4])==1:_campaign_notice09("Получено оружие: "+_weapon_name(int(data[2])))
		elif game.player.distance_to(p)>30.0:_campaign_notice09("Подойди ближе к сундуку.")
		return true
	return false

var _shop_stands1210:Dictionary={}

func _shop_stand09(p:Vector2,biome:int,status:int):
	var q=p.round()
	var b:int=clampi(biome,0,9)
	if not _shop_stands1210.has(b):
		var path="res://Artwork/ShopStand1210/stand_%d.png"%b
		if ResourceLoader.exists(path):
			var loaded:Texture2D=load(path)
			if loaded!=null and loaded.get_size()==Vector2(96,36):_shop_stands1210[b]=loaded
	var tex:Texture2D=_shop_stands1210.get(b,null)
	if tex==null:
		_shop_stand_fallback1210(p,biome,status)
		return
	var near:bool=status==0 and game.player.distance_to(q)<=30.0
	var c:Color=BIOME_RUNE09[b]
	if status==0:
		game.art.glow(q-Vector2(0,8),c,.38 if near else .15,23 if near else 18)
	var cel:int=0 if status==0 else 1
	# Native 1:1 authored raster, aligned to the original merchandise pedestal origin.
	game.draw_texture_rect_region(tex,Rect2(q-Vector2(24,19),Vector2(48,36)),Rect2(cel*48,0,48,36),Color.WHITE,false,true)
	if near:
		# Discreet edge glints on the physical stand rather than a large UI rectangle.
		var edge=Color("#b28c65")
		for side in [-1,1]:
			var x:float=q.x+side*20
			game.draw_rect(Rect2(x,q.y+8,1,2),Color(edge,.85))
			game.draw_rect(Rect2(x-side*2,q.y+10,2,1),Color(edge,.62))

func _shop_stand_fallback1210(p:Vector2,biome:int,status:int):
	var q=p.round()
	var c:Color=BIOME_RUNE09[clampi(biome,0,9)]
	var brass=Color("#b28c65") if status==0 else Color("#675b57")
	game.draw_rect(Rect2(q.x-20,q.y+8,40,4),Color(0,0,0,.4))
	game.art.surface(Rect2(q.x-16,q.y-3,32,12),biome,1,Color("#8f7770") if status==0 else Color("#5d595a"))
	game.draw_rect(Rect2(q.x-18,q.y-8,36,6),Color("#282b34"))
	game.draw_rect(Rect2(q.x-17,q.y-7,34,4),brass.darkened(.25))
	game.draw_rect(Rect2(q.x-17,q.y-7,34,1),brass.lightened(.20))
	game.draw_rect(Rect2(q.x-14,q.y-2,28,1),brass)
	for side in [-1,1]:
		game.draw_rect(Rect2(q.x+side*13-1,q.y+1,2,8),brass.darkened(.32))
	game.draw_rect(Rect2(q.x-2,q.y+1,4,4),c.darkened(.3) if status==0 else c.darkened(.7))
	if status==0:
		var near=game.player.distance_to(q)<=30.0
		game.art.glow(q-Vector2(0,8),c,.38 if near else .15,23 if near else 18)
		if near:game.draw_rect(Rect2(q.x-20,q.y-9,40,20),Color(brass,.85),false,1)

# Shop labels preserve the existing 74x31 goods plaque. Choose the most
# balanced two lines instead of putting every remaining word on line two.
func _shop_weapon_lines1210(name:String,width:float)->Array[String]:
	var rows:Array[String]=[name]
	if game.font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=width:return rows
	var words=name.split(" ",false)
	var best=INF
	for i in range(1,words.size()):
		var first=" ".join(words.slice(0,i))
		var second=" ".join(words.slice(i))
		var longest=maxf(game.font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x,game.font.get_string_size(second,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x)
		if longest<best:
			best=longest
			rows.assign([first,second])
	# A catalog title such as the runic sniper has three real words. Do not
	# abbreviate it or force a 7px line beyond its own frame.
	if rows.size()==2 and words.size()==3:
		if maxf(game.font.get_string_size(rows[0],HORIZONTAL_ALIGNMENT_LEFT,-1,7).x,game.font.get_string_size(rows[1],HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)>width:
			rows.assign(Array(words))
	return rows

func _shop_weapon_name1210(name:String,cx:float,top:float,color:Color,width:float):
	var rows=_shop_weapon_lines1210(name,width)
	_text(rows[0],cx,top+11,9,color,width,true)
	if rows.size()>=2:_text(rows[1],cx,top+20,8,color,width,true)
	if rows.size()==3:_text(rows[2],cx,top+27,7,color,width,true)

# Use the actual direction-zero native weapon cel as the merchandise icon.
# A tall bow/rune weapon is fitted only in this UI icon lane, never in the
# gameplay sprite. Its label and the stand stay in their original positions.
func _shop_weapon_icon1210(p:Vector2,weapon_id:int)->bool:
	var rects=preload("res://GroundWeapons124.gd").RECT
	if weapon_id<0 or weapon_id>=rects.size():return false
	var atlas=game.art.asset("WeaponCels091/weapon_%d"%weapon_id)
	if atlas==null or atlas.get_size()!=Vector2(512,512):return false
	var src:Rect2=rects[weapon_id]
	var fit=minf(1.,minf(42./src.size.x,14./src.size.y))
	var size=(src.size*fit).round()
	var dst=Rect2((p+Vector2(0,3)-size*.5).round(),size)
	game.draw_texture_rect_region(atlas,dst,src,Color.WHITE,false,true)
	return true

func _shop_icon09(p:Vector2,type:int,weapon_id:int,rarity:int):
	if type<0 or type>4:return
	if type==4 and game.fx!=null and game.fx.item_visual110!=null:
		if game.fx.item_visual110.draw_drop(type+1,p,0.):return
	var q=p.round()
	if type==0:
		if not _shop_weapon_icon1210(q,weapon_id) and weapon_id>=0 and weapon_id<game.WEAPONS.size():game.art.weapon_at(q-Vector2(9,0),Vector2.RIGHT,weapon_id)
		return
	if type==1:
		var red=Color("#d56a73")
		game.draw_rect(Rect2(q.x-5,q.y-6,5,5),red);game.draw_rect(Rect2(q.x+1,q.y-6,5,5),red)
		game.draw_colored_polygon(PackedVector2Array([q+Vector2(-6,-2),q+Vector2(6,-2),q+Vector2(0,6)]),red)
		game.draw_rect(Rect2(q.x-4,q.y-5,2,1),Color("#ffd6cf"))
	else:
		var c=Color("#72cbdc") if type==2 else Color("#e8bf77")
		var points=PackedVector2Array([q+Vector2(0,-8),q+Vector2(6,-1),q+Vector2(0,7),q+Vector2(-6,-1)])
		game.draw_colored_polygon(points,c.darkened(.25))
		game.draw_polyline(PackedVector2Array([points[0],points[1],points[2],points[3],points[0]]),c,1)
		game.draw_line(q+Vector2(0,-5),q+Vector2(0,4),c.lightened(.3),1)

func _draw_campaign_shop09(biome:int,data:PackedFloat32Array):
	var coins=int(game.state[6])
	var width=74.0 # confirmed actual stands are 80px apart
	for i in range(3):
		var j=i*7
		var p=Vector2(data[j],data[j+1])
		var type=int(data[j+2]);var id=int(data[j+3]);var rarity=int(data[j+4])
		var price=int(data[j+5]);var status=int(data[j+6])
		_shop_stand09(p,biome,status)
		if type<0 or type>4:continue
		if status==1:
			# The purchased item and price disappear; only the empty stand remains.
			_text("ПРОДАНО",p.x,p.y-21,8,MUTED,width,true)
			continue
		var color:Color=RARITY_COLORS[clampi(rarity,0,3)] if type==0 else GOLD
		_shop_icon09(p-Vector2(0,18),type,id,rarity)
		# Permanent name and price; stats remain a second, proximity-only plaque.
		var extra=7.0 if type==0 and _shop_weapon_lines1210(_shop_item_name09(type,id),width-4).size()==3 else 0.0
		var top=p.y-53.0-extra
		var r=Rect2(p.x-width*.5,top,width,31+extra)
		Theme101.panel(game,r,Color.WHITE,4)
		Theme101.rule(game,r.position+Vector2(5,2),r.position+Vector2(width-5,2),color)
		if type==0:_shop_weapon_name1210(_shop_item_name09(type,id),p.x,top,color,width-4)
		else:_chest_name09(_shop_item_name09(type,id),p.x,top,color,width-4)
		_text("◉ "+str(price),p.x,top+29+extra,9,GOLD if coins>=price else DANGER,width-4,true)
	if game.expanded:return
	# Shop header is HUD-space, not world-space: pan/zoom cannot crop it.
	# Its right edge stops before the separate fixed location labels.
	var camera=game.get("camera110")
	if camera!=null:camera.begin_hud()
	var banner=Rect2(168,4,226,29)
	Theme101.panel(game,banner,Color.WHITE,4)
	Theme101.rule(game,banner.position+Vector2(6,2),banner.position+Vector2(220,2),GOLD)
	_text("Магазин",281,16,12,GOLD,214,true)
	if campaign_notice_age09>0.0:
		_text(campaign_notice09,281,28,9,DANGER if campaign_notice09.begins_with("Недостаточно") else JADE,214,true)
	else:
		_text(_shop_buy_hint09()+" - купить ближайший товар",281,28,9,INK,214,true)
	if camera!=null:camera.begin_world()

func _draw_campaign_chest09(biome:int,data:PackedFloat32Array):
	var p=Vector2(data[0],data[1])
	var id=int(data[2]);var rarity=clampi(int(data[3]),0,3);var status=int(data[4])
	_chest_sprite09(p,rarity,status,biome,status==1,id)
	if status==2:
		# During actual combat: a small locked chest, no large prompt.
		if game.player.distance_to(p)<60 and show_hints:_text("Заперто до конца боя",p.x,p.y-23,8,MUTED,124,true)
	elif status==0:
		if show_hints and game.player.distance_to(p)<=30.:
			_text(input.hint("interact0")+" — открыть сундук",p.x,p.y+22,9,GOLD,124,true)
	elif show_hints and game.player.distance_to(p)<55:_text("Пусто",p.x,p.y-22,8,MUTED,70,true)

func draw_campaign_loot09(biome:int,kind:int)->bool:
	if game.menu or is_rush09() or in_corridor() or not Rush09.campaign_economy_available(game.core):return false
	if kind==0:return true # no old starter freebies/prompts
	if kind in [3,5,7]:
		var data=Rush09.campaign_shop(game.core)
		if not data.is_empty():_draw_campaign_shop09(biome,data)
		return true
	if kind==1:
		var data=Rush09.campaign_chest(game.core)
		if not data.is_empty():_draw_campaign_chest09(biome,data)
		return true
	if kind==2 and game.core.has_method("campaign_reward_data"):
		var reward=Rush09.campaign_reward(game.core)
		if not reward.is_empty():_draw_campaign_reward09(biome,reward)
		return true
	return false # secret rooms retain existing native rewards

func _draw_campaign_reward09(biome:int,data:PackedFloat32Array):
	var p=Vector2(data[0],data[1])
	var type=int(data[2]);var status=int(data[5])
	_chest_sprite09(p,mini(type+1,3),status,biome,status==1,51+clampi(type,0,2))
	if status==1:
		if show_hints and game.player.distance_to(p)<55:_text("Пусто",p.x,p.y-22,8,MUTED,74,true)
		return
	var title="Тайный талисман"
	if type==0:
		title="Монеты: "+str(int(data[3]))
		game.draw_circle(p-Vector2(0,17),4,Color("#d2ab5d"))
		game.draw_circle(p-Vector2(0,17),2,Color("#956a3d"))
	elif type==1:
		title="Лечение +"+str(int(data[3]))+" HP"
		_shop_icon09(p-Vector2(0,17),1,-1,0)
	else:_shop_icon09(p-Vector2(0,17),3,-1,0)
	var top=p.y-53
	_panel(Rect2(p.x-64,top,128,31),Color("#202d38"))
	_chest_name09(title,p.x,top,GOLD,122)
	_text(input.hint("interact0")+" — открыть",p.x,top+29,8,INK,122,true)

func _room_label(kind:int)->String:
	if kind>=8 and kind<=13:return WorldUI110.name_for(kind)
	if kind in [3,5,7]:return "Магазин"
	return super._room_label(kind)

func _room_col(kind:int)->Color:
	if kind>=8 and kind<=13:return WorldUI110.color_for(kind)
	if kind in [3,5,7]:return ROOM_COLORS[3]
	return super._room_col(kind)

func draw_map():
	# Same full-map coordinates, navigation, selected room and teleport
	# hitboxes as 0.4. The three former shop/weapon/altar categories now
	# have one coin icon and one legend, rather than misleading old labels.
	_shade(.95);_title("КАРТА ПОДЗЕМЕЛЬЯ","Этаж "+floor_progress_label()+"  •  "+current_world_name04()+"  •  "+input.hint("navigate")+" — выбор")
	_panel(Rect2(201,56,238,244),BG)
	_panel(Rect2(15,64,174,238),BG)
	_panel(Rect2(450,64,175,171),BG)
	var rows=_explored_map_rows119()
	MapArt102.draw_graph(game,rows,MAP_ORIGIN,MAP_GAP,MAP_TILE,int(game.state[9]),map_focus,false)
	_text("ЛЕГЕНДА",25,84,11,GOLD)
	var legend=[0,1,2,3,4,6,8,9,10,11,12,13] if not is_rush09() else [0,4]
	for j in range(legend.size()):
		var k=int(legend[j])
		MapArt102.legend(game,Vector2(25,94+j*15),k)
		_text(_room_label(k),43,103+j*15,9,INK,150)
	_text("Текущая",25,290,9,JADE)
	_text("ВЫБРАНО",459,84,11,GOLD)
	if rows.has(map_focus):
		var info=rows[map_focus]
		_text(_room_label(info[0]),459,103,10,GOLD,153)
		_text("Посещено" if info[3]>0 else "Не исследовано",459,121,9,MUTED,153)
		_text("Дополнительный зал" if int(info[0]) in [8,9,10,11,12] else ("Очищено" if info[2]>0 else "Опасность"),459,138,9,MUTED,153)
		if is_rush09():
			_text("Переход: пешком",459,170,10,INK,153)
		else:
			_text("Телепорт:" ,459,170,10,INK)
			var available=info[2]>0 and info[3]>0 and game.state[13]>0
			_text("Доступен" if available else "Недоступен",459,188,11,JADE if available else DANGER,155)
	if map_message!="":_text(map_message,459,218,10,DANGER,155)
	_button(Rect2(62,314,160,29),"Закрыть ["+input.hint("map")+"]")
	_button(Rect2(418,314,160,29),"Пешком" if is_rush09() else "Телепорт ["+input.hint("confirm")+"]",not is_rush09(),not is_rush09())
