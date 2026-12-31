extends RefCounted
const Theme101=preload("res://UITheme101.gd")
const Backdrop=preload("res://HubBackdrop05.gd")
const Loading115=preload("res://Loading115.gd")
const INK=Theme101.INK
const FAINT=Theme101.MUTED
const JADE=Theme101.JADE
const GOLD=Theme101.GOLD
const BOUNDS=Rect2(43,65,554,253)
const SPAWN=Vector2(320,181)
const PORTAL_APPROACH=Vector2(320,103)
const STATION_RADIUS=48.0
const PORTAL_RADIUS=49.0
const LOAD_DURATION=1.35
const ARRIVAL_DURATION=0.36
const SKILL_TEXT=[
	["Рубящий взмах и пробивающая волна клинка.","Сильный ближний удар; волна проходит сквозь врагов."],
	["Семь критических болтов веером.","Сильный залп по группе; болты пробивают цель."],
	["Кольцо стазиса замораживает противников.","Урон по области и замедление вражеских снарядов."],
	["Восстанавливает броню и даёт защиту.","Мощный круговой удар с отбрасыванием врагов."],
	["Теневой рывок со временной неуязвимостью.","Режущий выпад и пробивающий призрачный клинок."]
]
var game
var art
var input
var backdrop:Node2D
var pos:Vector2=SPAWN
var velocity:Vector2=Vector2.ZERO
var face:float=1.0
var walk_time:float=0.0
var card:int=-1
var card_selection:int=0
var profiles:Array=[]
var loading:bool=false
var load_age:float=0.0
var arrival:float=0.0
var pending_seed:int=0
var load_hero:int=0
var near_id:int=-1
var near_portal:bool=false

func _init(host,painter,controls,background):
	game=host;art=painter;input=controls;backdrop=background
	for i in range(5):profiles.append(_profile(i))
	enter()

func _profile(id:int) -> Dictionary:
	# Ask the current native core about a private deterministic test run.
	# This is not game.core and does not participate in progress or settings.
	var probe=ClassDB.instantiate("VaultCore")
	probe.new_run(51005+id,id)
	var initial=probe.state()
	var primary=probe.combat_data()
	probe.switch_weapon(1)
	var secondary=probe.combat_data()
	probe.switch_weapon(0)
	var p=Vector2(initial[0],initial[1])
	probe.step(1.0/60.0,Vector2.RIGHT,Vector2.RIGHT,false,false,false,false)
	var walked=probe.state()
	var speed=Vector2(walked[0],walked[1]).distance_to(p)*60.0
	probe.step(1.0/60.0,Vector2.ZERO,Vector2.RIGHT,false,true,true,false)
	var after=probe.state()
	return {"id":id,"hp":initial[3],"armor":initial[4],"energy":initial[5],"weapon0":int(initial[14]),"weapon1":int(initial[15]),"primary":primary,"secondary":secondary,"speed":roundi(speed),"dash_cd":after[17],"skill_cd":after[18]}

func enter(seed_value:int=0):
	pos=SPAWN;velocity=Vector2.ZERO;face=1.0;walk_time=0.0
	card=-1;card_selection=0;loading=false;load_age=0.0;arrival=0.0
	pending_seed=seed_value
	backdrop.show()
	game.room_art.hide()
	input.reset_run()
	_scan()

func cancel_transition():
	loading=false;load_age=0.0;arrival=0.0
	backdrop.hide()

func arrival_tick(dt:float)->bool:
	if arrival<=0.0:return false
	arrival=maxf(0.0,arrival-dt)
	return arrival>0.0

func _valid(p:Vector2)->bool:
	if not BOUNDS.grow(-6.0).has_point(p):return false
	for station in Backdrop.STATIONS:
		if Rect2(station-Vector2(25,11),Vector2(50,22)).grow(6.0).has_point(p):return false
	# Physical column bases match the visible stone objects along each nave.
	for x in [167,473]:
		for y in [78,168,250,310]:
			if Rect2(Vector2(x-8,y-5),Vector2(16,12)).grow(6.0).has_point(p):return false
	return true

func _move(delta:Vector2):
	var px=pos+Vector2(delta.x,0)
	if _valid(px):pos=px
	var py=pos+Vector2(0,delta.y)
	if _valid(py):pos=py

func _scan():
	near_id=-1
	var best=STATION_RADIUS
	for i in range(Backdrop.STATIONS.size()):
		var d=pos.distance_to(Backdrop.STATIONS[i])
		if d<best:best=d;near_id=i
	near_portal=near_id<0 and pos.distance_to(PORTAL_APPROACH)<PORTAL_RADIUS

func update(dt:float):
	if loading:
		load_age=minf(LOAD_DURATION,load_age+dt)
		if load_age>=LOAD_DURATION:
			var chosen=load_hero;var seed_value=pending_seed
			loading=false;game.hero=chosen
			game.start_run(seed_value)
			arrival=ARRIVAL_DURATION
			input.suppress_until_release()
		return
	if card>=0 or game.ui03.settings_open or game.ui03.records_open:
		velocity=Vector2.ZERO
		return
	var actual_dt=clampf(dt,0.,0.035)
	var ctl=input.sample(dt,pos,game.get_local_mouse_position())
	var move:Vector2=ctl["move"]
	velocity=move*135.0
	if absf(move.x)>.04:face=signf(move.x)
	var before=pos
	_move(velocity*actual_dt)
	if pos.distance_squared_to(before)>.0001:walk_time+=actual_dt
	else:velocity=Vector2.ZERO
	_scan()

func _select_card():
	if card<0:return
	game.hero=card;card=-1
	input.suppress_until_release()

func _open_card(id:int):
	if id<0 or id>=profiles.size():return
	card=id;card_selection=0;velocity=Vector2.ZERO
	input.suppress_until_release()

func begin_descent():
	# The portal is a physical object, never a shortcut from elsewhere.
	if not near_portal or card>=0 or loading:return
	load_hero=game.hero;loading=true;load_age=0.0;velocity=Vector2.ZERO
	input.suppress_until_release()

func handle_command(cmd:String)->bool:
	if loading:return true
	if card>=0:
		if cmd in ["back","cancel_skill","pause"]:card=-1;input.suppress_until_release();return true
		if cmd in ["left","right"]:card_selection=1-card_selection;return true
		if cmd in ["confirm","interact0"]:
			if card_selection==0:_select_card()
			else:card=-1;input.suppress_until_release()
			return true
		if cmd=="click":
			var mouse=game.get_local_mouse_position()
			if Rect2(162,290,152,29).has_point(mouse):_select_card()
			elif Rect2(326,290,152,29).has_point(mouse):card=-1;input.suppress_until_release()
		return true
	if cmd in ["confirm","interact0"]:
		if near_id>=0:_open_card(near_id)
		elif near_portal:begin_descent()
		return true
	if cmd=="click":
		var mouse=game.get_local_mouse_position()
		if near_id>=0 and Rect2(Backdrop.STATIONS[near_id]-Vector2(38,60),Vector2(76,88)).has_point(mouse):_open_card(near_id)
		elif near_portal and Rect2(270,43,100,86).has_point(mouse):begin_descent()
		return true
	return true

func _txt(s:String,x:float,y:float,size:int=10,c:Color=INK,width:float=0.0,center:bool=false):
	var font_size=size
	if width>0:
		while font_size>7 and game.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:font_size-=1
	var xx=x
	if center:xx-=game.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*.5
	game.label(s,xx,y,font_size,c)

func _panel(r:Rect2,c:Color=Color("#302925")):
	Theme101.panel(game,r,c,4 if r.size.y<34.0 else 0)

func _button(r:Rect2,s:String,active:bool=false):
	var hover=not input.using_pad() and r.has_point(game.get_local_mouse_position())
	Theme101.panel(game,r,Color.WHITE,1 if active or hover else 2)
	_txt(s,r.get_center().x,r.position.y+r.size.y*.65,10,INK,r.size.x-9,true)

func _ring(center:Vector2,rx:float,ry:float,color:Color,t:float):
	var pts=PackedVector2Array()
	for i in range(49):
		var a=i*TAU/48.0
		pts.append(center+Vector2(cos(a)*rx,sin(a)*ry))
	game.draw_polyline(pts,color,1)
	for i in range(8):
		var a=i*TAU/8.0+t*.12
		var p=center+Vector2(cos(a)*rx,sin(a)*ry)
		game.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),color.lightened(.2))

func _portal(t:float):
	var c=Backdrop.PORTAL
	var glow=1.0 if near_portal else .46
	art.glow(c,Color("#5ebcaf"),glow,59)
	# Deep native aperture, moving ribbons and sparks contained inside the arch.
	for i in range(5):
		var phase=sin(t*.95+i*1.35)
		var pts=PackedVector2Array()
		for j in range(23):
			var u=j/22.0
			var y=-29.0+58.0*u
			var x=sin(u*TAU*1.1+t*.88+i*.78)*12.0+phase*7.0
			pts.append(c+Vector2(x,y))
		game.draw_polyline(pts,Color(.35,.76,.76,.30+glow*.23),1)
	for i in range(60):
		var a=t*(.22+i%4*.035)+i*2.39
		var rx=7.0+float(i%11)*2.1
		var ry=rx*.91
		var p=c+Vector2(cos(a)*rx,sin(a)*ry)
		var cc=Color("#a9e3cb") if i%7==0 else Color("#4b8f91")
		game.draw_rect(Rect2(Vector2(floorf(p.x),floorf(p.y)),Vector2(1,1)),cc)
	_ring(c+Vector2(0,15),24,13,Color("#4f9290"),t)
	_ring(c+Vector2(0,15),32,18,Color("#27565d"),t*.5)
	game.draw_rect(Rect2(c+Vector2(-1,15),Vector2(3,3)),Color("#c5e1c3"))
	_txt("ВРАТА В ГЛУБИНЫ",320,128,10,GOLD,165,true)

func _station_sort_y(id:int)->float:
	return Backdrop.STATIONS[id].y

func _station(id:int,t:float):
	var p=Backdrop.STATIONS[id];var color=Backdrop.ACCENTS[id]
	art.glow(p-Vector2(0,10),color,.28 if game.hero!=id else .58,40)
	if near_id==id or game.hero==id:
		_ring(p+Vector2(0,5),27,10,GOLD if game.hero==id else JADE,t)
	game.fx.draw_hub_hero(p,id,t+id*.43,false,1.0 if p.x<320 else -1.0)
	_txt(game.NAMES[id],p.x,p.y+27,11,GOLD if game.hero==id else INK,96,true)
	_txt(game.ROLES[id]+(" · ВЫБРАН" if game.hero==id else ""),p.x,p.y+38,8,JADE if game.hero==id else FAINT,117,true)

func draw():
	if loading:
		_draw_loading()
		return
	var t=game.t
	_portal(t)
	# Sort the actual player and the five inhabitants by foot position.
	var actors=[]
	for i in range(5):actors.append({"id":i,"y":_station_sort_y(i)})
	actors.append({"id":-1,"y":pos.y})
	actors.sort_custom(func(a,b):return a["y"]<b["y"])
	for actor in actors:
		var id=int(actor["id"])
		if id<0:
			art.glow(pos,Color("#92c9bb"),.24,21)
			game.fx.draw_hub_hero_dir(pos,game.hero,walk_time,velocity.length_squared()>.01,velocity)
		else:_station(id,t)
	_txt("H O L L O W   V A U L T",23,14,12,INK)
	_txt("ПРИЮТ СТРАННИКОВ  •  v0.12.25",23,27,9,FAINT)
	_button(Rect2(438,6,88,23),"Статистика")
	_button(Rect2(532,6,91,23),"Настройки")
	var chosen=profiles[game.hero]
	_panel(Rect2(35,302,161,29),Color(.06,.12,.15,.86))
	_txt("Герой: "+game.NAMES[game.hero],42,315,10,GOLD,146)
	_txt(game.WEAPONS[int(chosen["weapon0"])],42,326,8,FAINT,146)
	var msg=input.hint("move")+" — движение  •  "+input.hint("interact0")+" — взаимодействие"
	if near_id>=0:msg=input.hint("interact0")+" — осмотреть: "+game.NAMES[near_id]
	elif near_portal:msg=input.hint("interact0")+" — отправиться в подземелье"
	_panel(Rect2(202,307,236,24),Color(.06,.12,.15,.90))
	_txt(msg,320,323,10,JADE if near_id>=0 or near_portal else INK,222,true)
	if pending_seed!=0:_txt("Повтор забега: "+str(pending_seed),522,326,8,GOLD,156,true)
	if input.using_pad():
		Theme101.panel(game,Rect2(18,343,604,17),Color.WHITE,4,.78)
		_txt(input.hint("move")+" — движение   •   "+input.hint("interact0")+" — осмотреть / войти   •   "+input.hint("settings")+" — настройки",320,355,9,FAINT,600,true)
	if card>=0:_draw_card(card)

func _weapon_card(info:PackedFloat32Array,id:int,r:Rect2,title:String):
	_panel(r,Color("#1c3039"))
	_txt(title,r.position.x+9,r.position.y+11,8,GOLD)
	_txt(game.WEAPONS[id],r.position.x+62,r.position.y+23,12,INK,r.size.x-70)
	# Original native weapon sprite, magnified for the detailed card.
	game.draw_set_transform(r.position+Vector2(12,40),0,Vector2(1.7,1.7))
	art.weapon_at(Vector2.ZERO,Vector2.RIGHT,id)
	game.draw_set_transform(Vector2.ZERO)
	_txt("Урон %.2f   •   Интервал %.2f с"%[info[9],info[10]],r.position.x+62,r.position.y+37,9,JADE,r.size.x-69)
	var ammo="Магазин %d"%int(info[2]) if info[2]>0 else "Без перезарядки"
	if info[11]>0:ammo="Энергия %.1f / удар"%info[11]
	_txt("Крит %.1f%%   •   "%info[5]+ammo,r.position.x+62,r.position.y+51,9,FAINT,r.size.x-69)

func _draw_card(id:int):
	var profile=profiles[id]
	Theme101.shade(game,.53)
	_panel(Rect2(78,30,484,300),Color("#12232d"))
	Theme101.rule(game,Vector2(90,35),Vector2(550,35),Backdrop.ACCENTS[id])
	_txt(game.NAMES[id]+"  /  "+game.ROLES[id],96,53,18,INK,446)
	_txt("ХАРАКТЕРИСТИКИ  •  НАЧАЛЬНОЕ СНАРЯЖЕНИЕ",96,68,9,FAINT,445)
	_panel(Rect2(92,78,143,123),Color("#1b303a"))
	game.draw_set_transform(Vector2(162,127),0,Vector2(1.55,1.55))
	art.hero(Vector2.ZERO,id,game.t,false,1.0,true)
	game.draw_set_transform(Vector2.ZERO)
	_txt("Здоровье: %.0f"%profile["hp"],101,152,10,INK,128)
	_txt("Броня: %.0f  •  Энергия: %.0f"%[profile["armor"],profile["energy"]],101,166,9,JADE,127)
	_txt("Скорость: %d ед./с"%profile["speed"],101,180,9,FAINT,128)
	_txt("Рывок: %.2f с"%profile["dash_cd"],101,193,9,FAINT,128)
	_weapon_card(profile["primary"],profile["weapon0"],Rect2(242,78,306,59),"ОСНОВНОЕ")
	_weapon_card(profile["secondary"],profile["weapon1"],Rect2(242,142,306,59),"ЗАПАСНОЕ")
	_panel(Rect2(92,207,456,69),Color("#203640"))
	_txt("НАВЫК   /   "+game.SKILLS[id],104,223,12,GOLD,321)
	_txt("%.1f с"%profile["skill_cd"],502,223,11,JADE,55,true)
	_txt(SKILL_TEXT[id][0],104,241,10,INK,433)
	_txt(SKILL_TEXT[id][1],104,256,10,FAINT,433)
	_txt("Выбор меняет героя, но не начинает забег.",320,274,9,FAINT,430,true)
	_button(Rect2(162,290,152,29),"Выбрать ["+input.hint("confirm")+"]",card_selection==0)
	_button(Rect2(326,290,152,29),"Назад ["+input.hint("back")+"]",card_selection==1)

func _draw_loading():
	var progress=clampf(load_age/LOAD_DURATION,0.0,1.0)
	Loading115.draw(game,load_age,false)
	var msg="Врата пробуждаются" if progress<.34 else "Путь в глубины" if progress<.75 else "Вход в подземелье"
	_txt(msg,320,305,13,GOLD,370,true)
	_txt(game.NAMES[load_hero]+"  •  "+game.ROLES[load_hero],320,317,10,INK,370,true)
	Theme101.bar(game,Vector2(179,322),282,8,progress,JADE)
	_txt("ПОДЗЕМЕЛЬЕ  •  %d%%"%roundi(progress*100.0),320,340,8,FAINT,370,true)

func draw_arrival_fade():
	if arrival>0.0:game.draw_rect(Rect2(0,0,640,360),Color(.015,.035,.055,clampf(arrival/ARRIVAL_DURATION,0.,1.)))
