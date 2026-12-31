extends "res://RefugeHub10.gd"
const Catalog129=preload("res://WeaponCatalog129.gd")
# 0.10.1: live in-room inspection, explicit choice, genuine one-shot
# standup and smooth camera return. No default/duplicate playable avatar.
const Selection101=preload("res://RefugeSelection101.gd")
const TutorialLobby1214=preload("res://TutorialLobby1214.gd")
var master1214:RefCounted
const REST_DEPTHS101=[99.0,244.0,268.0,144.0,244.0]
const CUT_ZOOM101=3.0
const WARM_INK=Color("#eee2c9")
const WARM_MUTED=Color("#c4b498")
const WARM_GOLD=Color("#e2ba78")
const WARM_ACCENT=Color("#b8c5a1")
var selection101=Selection101.new()
var selection_art101:RefCounted
var theme101
var notice101:float=0.0
var move_from101:Vector2=Vector2.ZERO
var camera_target101:Vector2=Vector2(320,180)
var overlay_left101:bool=false
var inspect_button101:int=0

func _init(host,painter,controls,background):
	super(host,painter,controls,background)
	var path="res://SelectionArt101.gd"
	if ResourceLoader.exists(path):selection_art101=load(path).new(host)
	path="res://UITheme101.gd"
	if ResourceLoader.exists(path):theme101=load(path)
	master1214=TutorialLobby1214.new(host)
func enter(seed_value:int=0):
	if selection101==null:selection101=Selection101.new()
	selection101.reset();notice101=0.0;inspect_button101=0
	if master1214!=null:master1214.reset()
	super.enter(seed_value)
func locked101()->bool:return selection101.locked()
func cinematic101()->bool:return selection101.cinematic()
func has_avatar101()->bool:return selection101.avatar_visible()
func _station_visible101(id:int)->bool:return selection101.resting_visible(id)
func _valid(p:Vector2)->bool:
	if not super._valid(p):return false
	return master1214==null or not master1214.ready() or not TutorialLobby1214.SOLID.grow(6.0).has_point(p)
func tutorial_busy1214()->bool:return master1214!=null and master1214.busy()
func tutorial_click1214(local_pos:Vector2)->bool:
	if master1214==null or locked101() or game.ui03.settings_open or game.ui03.records_open:return false
	var consumed:bool=master1214.click(local_pos)
	if consumed:velocity=Vector2.ZERO;input.suppress_until_release()
	return consumed
func _scan():
	near_id=-1;near_portal=false;near_rush09=false
	if master1214!=null:master1214.near=false
	if selection101==null or not selection101.can_control():return
	if master1214!=null and master1214.ready() and TutorialLobby1214.APPROACH.has_point(pos):
		master1214.near=true;return
	var best=STATION_RADIUS
	for i in range(5):
		if i==selection101.chosen:continue
		var d=pos.distance_to(Backdrop.STATIONS[i])
		if d<best:best=d;near_id=i
	near_portal=near_id<0 and pos.distance_to(PORTAL_APPROACH)<PORTAL_RADIUS
	near_rush09=near_id<0 and not near_portal and pos.distance_to(RUSH_APPROACH09)<=RUSH_RADIUS09
func _exit_for101(id:int)->Vector2:
	var preferred:Vector2=Selection101.EXITS[id]
	if _valid(preferred):return preferred
	for radius in range(2,27,2):
		for step in range(16):
			var p=(preferred+Vector2.from_angle(float(step)*TAU/16.0)*float(radius)).round()
			if p.distance_to(Backdrop.STATIONS[id])<=65.0 and _valid(p):return p
	return Vector2.INF
func _begin_inspect101(id:int,self_view:bool=false)->bool:
	if id<0 or id>=5 or loading or locked101() or game.ui03.settings_open or game.ui03.records_open:return false
	if not selection101.inspect(id,self_view):return false
	var focus_pos=pos if self_view else Vector2(Selection101.ANCHORS[id].x,REST_DEPTHS101[id]-14.)
	overlay_left101=focus_pos.x>420.0
	# Off-center composition: real NPC remains visible beside the stats, not
	# under a full-screen portrait. Camera anchor is fixed for this inspection.
	camera_target101=focus_pos+Vector2(-27.0 if overlay_left101 else 27.0,0.0)
	inspect_button101=0;card=-1;loading=true;load_age=0.0
	velocity=Vector2.ZERO;_scan();input.suppress_until_release()
	return true
func select_hero_at09(local_pos:Vector2)->bool:
	return inspect_hero_at101(local_pos)
func inspect_hero_at101(local_pos:Vector2)->bool:
	if locked101() or loading or tutorial_busy1214() or game.ui03.settings_open or game.ui03.records_open:return false
	var id=resting10.hit_test(local_pos) if resting10!=null else -1
	if id<0 or not _station_visible101(id):return false
	return _begin_inspect101(id)
func _confirm_inspect101()->bool:
	if selection101.phase!=Selection101.INSPECT:return false
	if selection101.inspect_self:
		selection101.begin_back();input.suppress_until_release();return true
	var id=selection101.inspected
	if selection_art101==null or not selection_art101.has_method("has_hero") or not selection_art101.has_hero(id):
		notice101=2.2;return false
	var exit_pos=_exit_for101(id)
	if not exit_pos.is_finite():notice101=2.2;return false
	var f=resting10.frame_index(id,game.t)
	if not selection101.confirm(exit_pos,f):return false
	game.hero=id;card=-1;loading=true;velocity=Vector2.ZERO
	var origin:Vector2=resting10.pose_rect(id).position-Vector2(0,16)
	# Art helper can expose exact anchor for seamless scripted first step.
	move_from101=origin+Vector2(32,44 if id==0 else 47)
	if selection_art101.has_method("final_anchor"):
		move_from101=origin+selection_art101.final_anchor(id)
	input.suppress_until_release();_scan()
	return true
func _panel_x101()->float:return 12.0 if overlay_left101 else 398.0
func _button_rect101(which:int)->Rect2:
	var x=_panel_x101()
	return Rect2(x+10+float(which)*106.0,314,102,28)
func inspect_click101(local_pos:Vector2)->bool:
	if selection101.phase!=Selection101.INSPECT:return false
	if _button_rect101(0).has_point(local_pos):
		_confirm_inspect101();return true
	if _button_rect101(1).has_point(local_pos):
		selection101.begin_back();input.suppress_until_release();return true
	return false
func update(dt:float):
	notice101=maxf(0.0,notice101-dt)
	if master1214!=null and not game.ui03.settings_open and not game.ui03.records_open:
		master1214.advance(dt)
		if master1214.launch:
			velocity=Vector2.ZERO
			if not loading:loading=true;load_age=0.;load_hero=game.hero;input.suppress_until_release()
			load_age=minf(LOAD_DURATION,load_age+dt)
			if load_age>=LOAD_DURATION:
				loading=false
				if game.has_method("start_tutorial1214") and game.start_tutorial1214():
					master1214.reset();arrival=ARRIVAL_DURATION;input.suppress_until_release()
				else:master1214.reset();backdrop.show();game.room_art.hide();notice101=2.2;_scan()
			return
		if master1214.busy():velocity=Vector2.ZERO;return
	if selection101.locked():
		var old=selection101.phase
		var change=selection101.tick(dt)
		velocity=Vector2.ZERO
		if selection101.phase==Selection101.RETURNING:
			var p=move_from101.lerp(selection101.exit_pos,selection101.return_progress())
			if old==Selection101.RETURNING:
				velocity=(p-pos)/maxf(dt,.001);walk_time+=minf(dt,.05)
			else:
				velocity=Vector2.ZERO;walk_time=0.0
			pos=p;face=-1.0 if selection101.exit_pos.x<move_from101.x else 1.0
		elif change==Selection101.ACTIVE:
			if old==Selection101.RETURNING:
				pos=selection101.exit_pos;velocity=Vector2.ZERO
			loading=false;load_age=0.0;input.suppress_until_release();_scan()
		elif change==Selection101.WAITING:
			loading=false;load_age=0.0;input.suppress_until_release();_scan()
		return
	if not selection101.can_control():
		velocity=Vector2.ZERO;_scan();return
	super.update(dt)
func begin_descent():
	if not selection101.can_control():return
	super.begin_descent()
func _begin_rush09():
	if not selection101.can_control():return
	super._begin_rush09()
func handle_command(cmd:String)->bool:
	if tutorial_busy1214():
		var consumed:bool=master1214.command(cmd)
		if consumed:input.suppress_until_release()
		return true
	if master1214!=null and master1214.near and not locked101() and not loading and cmd in ["interact0","confirm"]:
		if master1214.start():velocity=Vector2.ZERO;input.suppress_until_release();return true
	if selection101.inspecting():
		if cmd in ["back","cancel_skill"]:
			selection101.begin_back();input.suppress_until_release();return true
		if selection101.phase==Selection101.INSPECT:
			if cmd in ["settings","pause"]:
				game.ui03.open_settings();return true
			if cmd in ["left","right","up","down"]:
				inspect_button101=1-inspect_button101
				return true
			if cmd in ["confirm","interact0"]:
				if inspect_button101==0:_confirm_inspect101()
				else:selection101.begin_back();input.suppress_until_release()
				return true
			if cmd=="click":inspect_click101(game.get_local_mouse_position());return true
		return true
	if cinematic101():return true
	if loading:return super.handle_command(cmd)
	if not selection101.can_control():
		if cmd in ["left","right","up","down"]:
			selection101.move_focus(cmd);return true
		if cmd.begins_with("select_"):
			var n=int(cmd.substr(7))-1
			if n>=0 and n<5:selection101.focus=n
			return true
		if cmd in ["confirm","interact0","inventory"]:
			if selection101.focus<0 and input.using_pad():selection101.focus=0
			if selection101.focus>=0:_begin_inspect101(selection101.focus)
			return true
		if cmd=="click":inspect_hero_at101(game.get_local_mouse_position());return true
		return true
	if cmd=="inventory":
		_begin_inspect101(selection101.chosen,true);return true
	if cmd=="home":
		enter(pending_seed);return true
	if cmd in ["confirm","interact0"] and near_id>=0:
		_begin_inspect101(near_id);return true
	if cmd=="click" and near_id>=0 and inspect_hero_at101(game.get_local_mouse_position()):return true
	return super.handle_command(cmd)
# Avoid every inherited route that used the old full-screen hero card.
func _open_card(id:int):_begin_inspect101(id,id==selection101.chosen and selection101.can_control())
func _select_card():pass
func _station(id:int,t:float):
	if not _station_visible101(id):return
	if resting10==null or not resting10.has_pose(id):return
	resting10.draw_pose(id,t)
	var p:Vector2=Backdrop.STATIONS[id]
	var focused=selection101.phase==Selection101.WAITING and selection101.focus==id
	var label_y=p.y+43 if id==3 else p.y+27
	_txt(game.NAMES[id],p.x,label_y,11,GOLD if focused else INK,96,true)
	_txt(game.ROLES[id],p.x,label_y+11,8,JADE if focused else FAINT,117,true)
	if focused:
		game.draw_line(Vector2(p.x-19,label_y+5),Vector2(p.x+19,label_y+5),Color(GOLD,.72),1)
func _prop101():
	if not selection101.avatar_visible() or selection_art101==null or not selection_art101.has_method("draw_left_prop"):return
	var id=selection101.chosen
	var origin:Vector2=resting10.pose_rect(id).position-Vector2(0,16)
	selection_art101.draw_left_prop(id,origin)
func _draw_actor101():
	art.glow(pos,Color("#92c9bb"),.24,21)
	game.fx.draw_hub_hero_dir(pos,game.hero,walk_time,velocity.length_squared()>.01,velocity)
func _actors101(cropped:bool):
	var t=game.t
	_prop101()
	var actors=[]
	if master1214!=null and master1214.ready():actors.append({"id":-2,"y":TutorialLobby1214.POS.y,"transition":false})
	for i in range(5):
		if _station_visible101(i):actors.append({"id":i,"y":_station_sort_y(i),"transition":false})
	if selection101.phase in [Selection101.PREPARE,Selection101.CLOSEUP]:
		var id=selection101.chosen
		actors.append({"id":id,"y":_station_sort_y(id),"transition":true})
	if selection101.avatar_visible():actors.append({"id":-1,"y":pos.y,"transition":false})
	actors.sort_custom(func(a,b):return a["y"]<b["y"])
	for actor in actors:
		var id=int(actor["id"])
		if id==-2:
			master1214.draw_actor()
			if not cropped:_txt("Мастер",TutorialLobby1214.POS.x,41,11,INK,90,true)
		elif id<0:_draw_actor101()
		elif actor["transition"]:
			if selection101.phase==Selection101.PREPARE:
				var f=selection101.prep_frame()
				var source=Rect2((f%4)*64,floori(float(f)/4.0)*48,64,48)
				game.draw_texture_rect_region(resting10.atlases[id],resting10.pose_rect(id),source)
			else:
				var origin:Vector2=resting10.pose_rect(id).position-Vector2(0,16)
				selection_art101.draw(id,origin,selection101.progress())
		elif cropped:resting10.draw_pose(id,t)
		else:_station(id,t)
func _draw_wide101():
	_portal(game.t)
	_actors101(false)
	_txt("H O L L O W   V A U L T",23,14,12,INK)
	_txt("ПРИЮТ СТРАННИКОВ  •  v0.12.25",23,27,9,FAINT)
	_button(Rect2(438,6,88,23),"Статистика")
	_button(Rect2(532,6,91,23),"Настройки")
	_panel(Rect2(35,302,161,29),Color(.06,.12,.15,.86))
	_panel(Rect2(202,307,236,24),Color(.06,.12,.15,.90))
	if selection101.avatar_visible():
		var chosen=profiles[selection101.chosen]
		_txt("Герой: "+game.NAMES[selection101.chosen],42,315,10,GOLD,146)
		var start_grade129=clampi(int(chosen["primary"][0]) if chosen["primary"].size()>0 else 0,0,3)
		_txt(game.WEAPONS[int(chosen["weapon0"])]+" · "+Catalog129.RANKS[start_grade129],42,326,8,game.RARITY_COLORS[start_grade129],146)
		var interact_hint=input.hint("confirm" if input.pad_connected1225() else "interact0")
		var msg=input.hint("move")+" — движение  •  "+interact_hint+" — взаимодействие"
		if master1214!=null and master1214.near:msg=interact_hint+" — поговорить с мастером"
		elif near_id>=0:msg=interact_hint+" — осмотреть: "+game.NAMES[near_id]
		elif near_portal:msg=interact_hint+" — отправиться в подземелье"
		elif near_rush09:msg=interact_hint+" — войти в режим боссов"
		_txt(msg,320,323,10,JADE if near_id>=0 or near_portal or near_rush09 or (master1214!=null and master1214.near) else INK,222,true)
	else:
		_txt("Герой не выбран",42,315,10,INK,146)
		var focus_message="Выберите странника"
		if selection101.focus>=0:focus_message="Осмотр: "+game.NAMES[selection101.focus]
		_txt(focus_message,42,326,8,FAINT,146)
		_txt("Сначала осмотрите героя",320,323,10,GOLD,222,true)
	if pending_seed!=0:_txt("Повтор забега: "+str(pending_seed),522,326,8,GOLD,156,true)
	_draw_hint_plates125()
func _hint_text125()->String:
	if input.pad_connected1225():
		var common=input.hint("settings")+" — настройки  •  "+input.hint("lobby_map")+" — статистика"
		if selection101.avatar_visible():
			return input.hint("move")+" — движение  •  "+input.hint("confirm")+" — взаимодействие  •  "+input.hint("lobby_inventory")+" — характеристики  •  "+common
		return input.hint("navigate")+" — герой  •  "+input.hint("confirm")+" — осмотр / выбор  •  "+common
	if selection101.avatar_visible():
		return input.hint("move")+" — движение  •  "+input.hint("interact0")+" — войти / осмотреть   •   "+input.hint("inventory")+" — характеристики   •   "+input.hint("settings")+" — настройки"
	return "ЛКМ / ПКМ - осмотр героя   •   "+input.hint("confirm")+" - выбор   •   "+input.hint("settings")+" - настройки"
func _draw_hint_plates125():
	# One continuous unobtrusive panel, same native texture and framing as
	# the two hub info plaques. No solid blue backing or separate buttons.
	theme101.panel(game,Rect2(4,342,632,17),Color(.06,.12,.15,.86),4)
	_txt(_hint_text125(),320,354,9,WARM_MUTED,618,true)
func _hearth_close101(t:float):
	if backdrop==null or backdrop.fire==null:return
	var p=Vector2(320,233)
	# The same approved actual flame clock and 32×27 physical pixel clusters,
	# reprojected with the selected scene rather than layered a second time.
	t=float(backdrop.fire.frame)/16.0
	art.glow(p-Vector2(0,3),Color("#e77b33"),.25+.045*sin(t*3.2),56)
	art.glow(p,Color("#f6b15a"),.13+.035*sin(t*4.9),36)
	for y in range(0,27):
		for x in range(-19,20):
			var f=-1.0
			for j in range(4):f=maxf(f,backdrop.fire.oval_height(float(x),float(y),t,j))
			if f<=0.0:continue
			var heat=(1.-float(y)/27.)*.50+f*.42+.11*sin(float(y)*.46+float(x)*.25-t*5.)
			var c=Color("#9b3b22")
			if f>.14:c=Color("#d8662a")
			if heat>.42:c=Color("#f09835")
			if heat>.57:c=Color("#ffc05a")
			if heat>.73:c=Color("#ffe7a0")
			if f<.11 and y>9:c=Color("#b64f24")
			game.draw_rect(Rect2(p+Vector2(x,-y),Vector2.ONE),c)
	for i in range(14):
		var age=fposmod(t*(.42+.035*(i%4))+float(i)*.143,1.)
		var x=roundf(p.x-15.+float(i%8)*4.+sin(float(i)+age*6.)*age*4.)
		var y=roundf(p.y-3.-age*(20.+float(i%5)*3.))
		if y<201. or x<294. or x>346.:continue
		var c=Color("#ffc16c") if i%3==0 else Color("#d77637")
		c.a=(1.-age)*.86
		game.draw_rect(Rect2(x,y,1 if i%5 else 2,1),c)
func _draw_camera101():
	var mentor=tutorial_busy1214()
	var mix:float=master1214.camera_weight() if mentor else selection101.camera_mix()
	# At endpoints 1x and 3x exact integer authored pixels; during deliberate
	# zoom the native 640x360 viewport has nearest-filtered fractional scale,
	# with snapped pixel translation. No offscreen/full-image deformation.
	var zoom=lerpf(1.0,2.5 if mentor else CUT_ZOOM101,mix)
	if mix>0.0 and mix<1.0:zoom=roundf(zoom*64.0)/64.0
	var half=Vector2(320,180)/zoom
	var center=Vector2(320,180).lerp(Vector2(217,98) if mentor else camera_target101,mix).clamp(half,Vector2(640,360)-half)
	var offset=(Vector2(320,180)-center*zoom).round()
	game.draw_set_transform(offset,0,Vector2(zoom,zoom))
	game.draw_texture(Backdrop.BACK010,Vector2.ZERO)
	Portal10.draw_main(game,art,game.t,false)
	Portal10.draw_rush(game,art,game.t,false)
	_hearth_close101(game.t)
	_actors101(true)
	game.draw_set_transform(Vector2.ZERO)
	if mentor:
		var anchor=(TutorialLobby1214.POS*zoom+offset).round()
		_txt("Хакуэн — мастер",anchor.x,anchor.y-42*zoom,12,WARM_GOLD,156,true)
func _label101(s:String,x:float,y:float,size:int,c:Color,a:float,width:float):
	_txt(s,x,y,size,Color(c,a),width,false)
func _wrap101(text:String,width:float,size:int)->Array[String]:
	var result:Array[String]=[]
	var line=""
	for w in text.split(" ",false):
		var candidate=w if line.is_empty() else line+" "+w
		if game.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width and not line.is_empty():
			result.append(line);line=w
		else:line=candidate
	if not line.is_empty():result.append(line)
	return result
func _lines101(lines:Array,x:float,y:float,alpha:float,width:float,max_lines:int=3)->float:
	var cy=y;var count=0
	for s in lines:
		var wrapped=_wrap101(str(s),width,9)
		for row in wrapped:
			if count>=max_lines:return cy
			_label101(row,x,cy,9,WARM_MUTED,alpha,width);cy+=10;count+=1
	return cy
func _rule101(x:float,y:float,a:float):
	if theme101!=null:theme101.rule(game,Vector2(x,y),Vector2(x+206,y),Color(WARM_GOLD,.55*a))
	else:game.draw_line(Vector2(x,y),Vector2(x+206,y),Color(WARM_GOLD,.55*a),1)
# The inspector uses the very same binding API as live gameplay and HUD.
# Pad tap/hold gestures are different, so communicate both explicitly.
func ability_header127(action:String,seconds:float)->String:
	var hint:String=input.hint(action)
	if action=="skill":
		if input.pad_connected1225() and input.pad_bindings1225.shared_skill(input.pad_family1225()):hint+=" наж."
		return "НАВЫК ["+hint+"]  ·  %.1f с"%seconds
	return "УЛЬТА ["+hint+"]  ·  %.2f с"%seconds

func _inspect_overlay101(alpha:float):
	if alpha<=.001:return
	var id=selection101.inspected
	if id<0:return
	var p=profiles[id];var x=_panel_x101();var tx=x+11.0
	# Small, translucent text area over the actual room; no old modal,
	# opaque character portrait or decorative frame covering the actor.
	var r=Rect2(x,15,230,331)
	if theme101!=null:theme101.panel(game,r,Color.WHITE,5,.70*alpha)
	else:game.draw_rect(r,Color(.035,.027,.02,.72*alpha))
	game.draw_rect(Rect2(x,15,2,331),Color(WARM_GOLD,.82*alpha))
	_label101(game.NAMES[id],tx,31,16,WARM_INK,alpha,206)
	_label101(game.ROLES[id]+"  ·  ХАРАКТЕРИСТИКИ",tx,43,9,WARM_GOLD,alpha,206)
	_rule101(tx,48,alpha)
	_label101("Здоровье %.0f   •   Броня %.0f"%[p["hp"],p["armor"]],tx,60,10,WARM_INK,alpha,206)
	_label101("Энергия %.0f   •   Скорость %d"%[p["energy"],p["speed"]],tx,71,9,WARM_MUTED,alpha,206)
	_label101("Рывок %.2f с"%p["dash_cd"],tx,82,9,WARM_MUTED,alpha,206)
	_rule101(tx,88,alpha)
	var start_grade129=clampi(int(p["primary"][0]) if p["primary"].size()>0 else 0,0,3)
	_label101("Стартовое оружие · "+Catalog129.RANKS[start_grade129],tx,99,9,game.RARITY_COLORS[start_grade129],alpha,206)
	_label101(game.WEAPONS[int(p["weapon0"])],tx,112,12,WARM_INK,alpha,206)
	var w:PackedFloat32Array=p["primary"]
	if w.size()>=12:
		_label101("Урон %.2f   •   Интервал %.2f с"%[w[9],w[10]],tx,125,9,WARM_MUTED,alpha,206)
		var extra="Дальность +15%" if int(p["weapon0"])==16 else ("Магазин %d"%int(w[2]) if w[2]>0 else "Без перезарядки")
		if w[11]>0.0:extra="Энергия %.1f / удар"%w[11]
		_label101("Крит %.1f%%   •   "%w[5]+extra,tx,136,9,WARM_MUTED,alpha,206)
	_label101("Второй слот: пусто",tx,147,9,WARM_MUTED,alpha,206)
	_rule101(tx,153,alpha)
	preload("res://StatusSkill1212.gd").ability(game,Vector2(tx,154),id,false,true,alpha)
	_label101(ability_header127("skill",float(p["skill_cd"])),tx+27,164,9,WARM_GOLD,alpha,179)
	_label101(game.SKILLS[id],tx+27,177,11,WARM_INK,alpha,179)
	_lines101(SKILL_TEXT[id],tx,189,alpha,206,4)
	_rule101(tx,224,alpha)
	preload("res://StatusSkill1212.gd").ability(game,Vector2(tx,225),id,true,true,alpha)
	_label101(ability_header127("ultimate",float(Ult07.DURATIONS[id])),tx+27,235,9,WARM_GOLD,alpha,179)
	_label101(Ult07.NAMES[id],tx+27,248,11,WARM_INK,alpha,179)
	_lines101(Ult07.TEXT[id],tx,260,alpha,206,4)
	if selection101.phase==Selection101.INSPECT:
		if notice101>0.0:_label101("Анимация недоступна",tx,307,9,WARM_GOLD,alpha,206)
		_button(_button_rect101(0),("Назад" if selection101.inspect_self else "Выбрать")+" ["+input.hint("confirm")+"]",inspect_button101==0)
		_button(_button_rect101(1),"Назад ["+input.hint("back")+"]",inspect_button101==1)
func draw():
	if locked101():
		_draw_camera101()
		if selection101.inspecting():
			_inspect_overlay101(selection101.inspect_alpha())
		elif selection101.phase==Selection101.PREPARE:
			# Quiet feedback while completing the existing resting gesture;
			# only then run the separately authored standup animation.
			var id=selection101.chosen
			game.draw_rect(Rect2(12,327,208,20),Color(.03,.02,.014,.56))
			_txt(game.NAMES[id]+" готовится к пути",22,340,9,WARM_INK,190)
		return
	if loading:_draw_loading();return
	if tutorial_busy1214():
		_draw_camera101()
		master1214.draw_modal(self)
		return
	_draw_wide101()

func _draw_loading():
	if master1214==null or not master1214.launch:super._draw_loading();return
	var progress=clampf(load_age/LOAD_DURATION,0.,1.)
	Loading115.draw(game,load_age,false)
	_txt("Путь к обучению",320,305,13,GOLD,370,true)
	_txt(game.NAMES[load_hero]+"  •  "+game.ROLES[load_hero],320,317,10,INK,370,true)
	Theme101.bar(game,Vector2(179,322),282,8,progress,JADE)
	_txt("ОБУЧЕНИЕ  •  %d%%"%roundi(progress*100.),320,340,8,FAINT,370,true)
