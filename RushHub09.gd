extends "res://Hub07.gd"
# Physical second gate: the north-east wing is free in the verified 0.7
# sanctuary geometry (campaign approach x320/103; column x473/78).
# Revalidate against the actual 0.8 HubBackdrop when TUF reconnects.
const Rush09=preload("res://RushState09.gd")
const RUSH_GATE09=Vector2(409,78)
const RUSH_APPROACH09=Vector2(409,108)
const RUSH_RADIUS09:float=35.0
const RUSH_SOLID09=Rect2(383,53,52,43)
const RUSH_CLICK09=Rect2(377,42,64,61)
const RUSH_GOLD09=Color("#efbd75")
const RUSH_RED09=Color("#b96c63")
var near_rush09:bool=false
var launch_mode09:int=0
var rush_error_age09:float=0.0
var rest_colliders09:Array=[]

func _init(host,painter,controls,background):
	super(host,painter,controls,background)
	# Read furnishings from the actual backdrop class; old art has no list.
	# New refuge artwork is the sole source of furniture collision rectangles.
	var script=background.get_script()
	if script!=null:
		var defs=script.get_script_constant_map()
		var all=defs.get("REST_COLLIDERS",[])
		if all is Array:rest_colliders09=all.duplicate()

func enter(seed_value:int=0):
	super.enter(seed_value)
	rush_error_age09=0.0;launch_mode09=Rush09.CAMPAIGN

func _valid(p:Vector2)->bool:
	# Player's existing radius is six pixels in Hub05. Only the new door
	# silhouette is solid: the approach remains walkable from every station.
	if not super._valid(p) or RUSH_SOLID09.grow(6.0).has_point(p):return false
	for r in rest_colliders09:
		if r is Rect2 and r.grow(6.0).has_point(p):return false
	return true

func _scan():
	super._scan()
	near_rush09=near_id<0 and not near_portal and pos.distance_to(RUSH_APPROACH09)<=RUSH_RADIUS09

func begin_descent():
	# The original physical entrance still starts the ordinary campaign.
	launch_mode09=Rush09.CAMPAIGN
	super.begin_descent()

func _begin_rush09():
	# A click/button at the opposite side of the hub cannot start a run.
	if not near_rush09 or card>=0 or loading:return
	if not Rush09.available(game.core):
		rush_error_age09=2.0;return
	launch_mode09=Rush09.RUSH;load_hero=game.hero
	loading=true;load_age=0.0;velocity=Vector2.ZERO
	input.suppress_until_release()

func update(dt:float):
	rush_error_age09=maxf(0.0,rush_error_age09-dt)
	if not loading or launch_mode09==Rush09.CAMPAIGN:
		super.update(dt);return
	# Identical entrance timing, but separate native run initialization.
	load_age=minf(LOAD_DURATION,load_age+dt)
	if load_age>=LOAD_DURATION:
		var chosen=load_hero
		loading=false;game.hero=chosen
		# Entering this portal always starts a new rush. A campaign retry
		# pending_seed must never leak across the two physical entrances.
		if game.has_method("start_boss_rush09") and bool(game.start_boss_rush09(0,-1)):
			arrival=ARRIVAL_DURATION;input.suppress_until_release()
		else:
			backdrop.show();game.room_art.hide();rush_error_age09=2.0

func handle_command(cmd:String)->bool:
	if not loading and card<0 and near_rush09:
		if cmd in ["confirm","interact0"]:
			_begin_rush09();return true
		if cmd=="click" and RUSH_CLICK09.has_point(game.get_local_mouse_position()):
			_begin_rush09();return true
	return super.handle_command(cmd)

func _sigil09(p:Vector2,c:Color,scale_value:float=1.0):
	var s=scale_value
	game.draw_polyline(PackedVector2Array([p+Vector2(-7,4)*s,p+Vector2(-10,-5)*s,p+Vector2(-3,-1)*s,p+Vector2(0,-8)*s,p+Vector2(3,-1)*s,p+Vector2(10,-5)*s,p+Vector2(7,4)*s,p+Vector2(-7,4)*s]),c,1.3*s)
	game.draw_rect(Rect2(p+Vector2(-5,5)*s,Vector2(10,2)*s),c)

func _portal(t:float):
	# Hub05 already calls _portal() before the avatar/station foreground;
	# drawing the second gate here keeps the player visibly in front of it.
	super._portal(t)
	_draw_rush_gate09(t)

func _draw_rush_gate09(t:float):
	var p=RUSH_GATE09
	var shadow=Color("#17171c")
	var stone=Color("#574750")
	var brass=Color("#c48b51")
	var ember=Color("#e79d75")
	var fade=0.80+0.20*sin(t*2.6)
	var outside=PackedVector2Array([p+Vector2(-27,18),p+Vector2(-27,-15),p+Vector2(-20,-26),p+Vector2(-10,-32),p+Vector2(10,-32),p+Vector2(20,-26),p+Vector2(27,-15),p+Vector2(27,18)])
	game.draw_colored_polygon(outside,shadow)
	var inset=PackedVector2Array([p+Vector2(-24,17),p+Vector2(-24,-14),p+Vector2(-18,-24),p+Vector2(-9,-29),p+Vector2(9,-29),p+Vector2(18,-24),p+Vector2(24,-14),p+Vector2(24,17)])
	game.draw_colored_polygon(inset,stone)
	art.patch_poly(inset,5,1,Color("#9a706a"))
	art.glow(p,Color("#df916a"),.52 if near_rush09 else .23,41)
	var doorway=PackedVector2Array([p+Vector2(-17,15),p+Vector2(-17,-12),p+Vector2(-13,-21),p+Vector2(-6,-24),p+Vector2(6,-24),p+Vector2(13,-21),p+Vector2(17,-12),p+Vector2(17,15)])
	game.draw_colored_polygon(doorway,Color("#241b2e"))
	# Heat, runes and a compressed red/amber seal on its own pixel grid.
	for i in range(12):
		var a=TAU*float(i)/12.0+t*.32
		var point=(p+Vector2(cos(a)*14,sin(a)*18-3)).round()
		game.draw_rect(Rect2(point,Vector2(1,1)),Color(ember,(.25+.45*absf(sin(a+t)))*fade))
	for i in range(4):
		var rx=12.0-i*2.5
		var ry=17.0-i*3.0
		var points=PackedVector2Array()
		for q in range(17):
			var a=TAU*float(q)/16.0
			points.append((p+Vector2(cos(a)*rx,sin(a)*ry-3)).round())
		game.draw_polyline(points,Color(ember,.16+.08*i),1)
	for side in [-1,1]:
		var x=p.x+side*22
		game.draw_rect(Rect2(x-3,p.y-13,6,31),shadow)
		art.surface(Rect2(x-2,p.y-12,4,29),5,1,Color("#8d7060"))
		game.draw_rect(Rect2(x-3,p.y-12,1,29),brass.darkened(.25))
		for y in [-10,2,13]:
			game.draw_rect(Rect2(x-1,p.y+y,2,2),brass)
		game.draw_rect(Rect2(x-5,p.y+15,10,3),brass.darkened(.45))
	# Pixel-art lintel and archaic metallic edging.
	game.draw_polyline(outside,brass.darkened(.25),1)
	game.draw_line(p+Vector2(-10,-32),p+Vector2(10,-32),brass.lightened(.2),1)
	game.draw_rect(Rect2(p.x-28,p.y+17,56,4),shadow)
	art.surface(Rect2(p.x-25,p.y+17,50,5),6,1,Color("#94785f"))
	_sigil09(p+Vector2(0,-2),Color(RUSH_GOLD09,fade),.82)
	# Label occupies the unshared north gap; both entrances have different labels.
	_txt("БИТВЫ С БОССАМИ",p.x,p.y-35,9,RUSH_GOLD09,116,true)

func draw():
	super.draw()
	if loading or card>=0:return
	if not input.pad_connected1225():
		Theme101.panel(game,Rect2(18,343,604,17),Color.WHITE,4,.78)
		_txt("ПКМ по герою — выбрать и осмотреть   •   "+input.hint("interact0")+" — войти   •   "+input.hint("settings")+" — настройки",320,355,9,FAINT,600,true)
	if not near_rush09:return
	# Replace the existing bottom context panel in its original slot;
	# never lay a second prompt over the campaign portal's text.
	_panel(Rect2(202,307,236,24),Color("#241b28"))
	var message="Режим недоступен" if rush_error_age09>0.0 else input.hint("interact0")+" — войти в режим боссов"
	_txt(message,320,323,10,RUSH_RED09 if rush_error_age09>0.0 else RUSH_GOLD09,222,true)

func _draw_loading():
	if launch_mode09==Rush09.CAMPAIGN:
		super._draw_loading();return
	var progress=clampf(load_age/LOAD_DURATION,0.0,1.0)
	Loading115.draw(game,load_age,true)
	var msg="Пробуждение врат" if progress<.34 else "Подготовка оружия" if progress<.75 else "Вызов хранителю"
	_txt(msg,320,305,13,RUSH_GOLD09,370,true)
	_txt(game.NAMES[load_hero]+"  •  Испытание боссов",320,317,10,INK,370,true)
	Theme101.bar(game,Vector2(179,322),282,8,progress,RUSH_GOLD09)
	_txt("БИТВЫ С БОССАМИ  •  %d%%"%roundi(progress*100.0),320,340,8,FAINT,370,true)

func _weapon_card(info:PackedFloat32Array,id:int,r:Rect2,title:String):
	# A native empty secondary slot is -1. Never draw the old pistol or
	# index the final weapon from a negative ID.
	if id==16:
		_panel(r,Color("#1c3039"))
		_txt(title,r.position.x+9,r.position.y+11,8,GOLD)
		game.draw_katana_icon091(Rect2(r.position+Vector2(9,15),Vector2(46,36)))
		_txt(game.WEAPONS[id],r.position.x+62,r.position.y+23,12,INK,r.size.x-70)
		if info.size()>=12:
			_txt("Урон %.2f   •   Интервал %.2f с"%[info[9],info[10]],r.position.x+62,r.position.y+37,9,JADE,r.size.x-69)
			_txt("Крит %.1f%%   •   Дальность +15%%"%info[5],r.position.x+62,r.position.y+51,9,FAINT,r.size.x-69)
		return
	if id>=0 and id<game.WEAPONS.size():
		super._weapon_card(info,id,r,title);return
	_panel(r,Color("#1a2934"))
	_txt("ВТОРОЙ СЛОТ",r.position.x+9,r.position.y+11,8,GOLD)
	_txt("Пусто",r.position.x+16,r.position.y+30,13,FAINT,r.size.x-28)
	_txt("Оружие можно найти в подземелье.",r.position.x+16,r.position.y+46,9,INK,r.size.x-28)

func select_hero_at09(local_pos:Vector2)->bool:
	# Mouse-click selection uses the actual character/station rectangles, not
	# current avatar distance. The native hero is chosen immediately; card
	# opens on that same hero and closing the card does not undo the choice.
	if loading or card>=0 or game.ui03.settings_open or game.ui03.records_open:return false
	for i in range(Backdrop.STATIONS.size()):
		var p:Vector2=Backdrop.STATIONS[i]
		if Rect2(p-Vector2(26,32),Vector2(52,53)).has_point(local_pos):
			game.hero=i
			_open_card(i)
			input.suppress_until_release()
			return true
	return false
