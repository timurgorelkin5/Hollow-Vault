extends RefCounted
## Native event objects. Draw only data exposed by VaultCore, never introduce
## a fake reward/actor or cover geometry.
const Theme110=preload("res://UITheme101.gd")
const ObstacleCover112=preload("res://ObstacleArt112.gd")
const MimicVisual126=preload("res://MimicVisual126.gd")
var mimic126:RefCounted
var flipped_cover112:RefCounted
var environment1212:RefCounted
const NAMES=["Проклятый сундук","Зал испытаний","Обет чемпиона","Алтарь","Пленник","Тайное святилище"]
const NPC_NAMES=["Архивист","Кузнец","Алхимик","Картограф","Страж"]
const COLS=[Color("#d288a8"),Color("#cba971"),Color("#d78b6e"),Color("#9ac3a1"),Color("#8ebcc2"),Color("#ba9bd0")]
const EVENT_TEXT={30:"Не хватает здоровья для жертвы",31:"Испытание началось",32:"Испытание пройдено: забери награду",33:"Награда получена",35:"Сундук ожил! Мимик",36:"Благословение получено",37:"Освободи пленника: победи стражу",38:"Пленник спасён · ключ и монеты",39:"Мимик повержен · забери награду",41:"Нет места для укрытия",42:"Укрытие перевёрнуто",43:"Тайный переход",44:"Тайное святилище очищено",45:"Стража повержена · освободи пленника"}
var g:Node2D
var tex:Dictionary={}
func _init(host:Node2D):
	g=host
	mimic126=MimicVisual126.new(g)
func update_mimic126(dt:float):
	mimic126.update(dt)
func draw_mimic_death126():
	mimic126.draw_death()
	# The persistent corpse is the reward anchor; never display a second
	# chest after the actual fight. Loot icons only while unclaimed.
	var body1210:Variant=_data("mimic_corpse1210")
	if body1210.size()!=6 or body1210[5]>0. or mimic126.death_active():return
	var p:=Vector2(body1210[1],body1210[2])
	var chest1210:Variant=_data("campaign_chest_data")
	var reward1210:Variant=_data("campaign_reward_data")
	if chest1210.size()==5 and chest1210[4]==0. and int(chest1210[2])>=0 and int(chest1210[2])<g.WEAPONS.size():
		g.art.weapon_at(p+Vector2(-9,-32),Vector2.RIGHT,int(chest1210[2]))
	elif reward1210.size()==6 and reward1210[5]==0.:
		var typ:int=int(reward1210[2])
		if typ==0:
			g.draw_circle(p-Vector2(0,30),4,Color("#d2ab5d"));g.draw_circle(p-Vector2(0,30),2,Color("#956a3d"))
		elif g.ui03!=null:g.ui03._shop_icon09(p-Vector2(0,30),1 if typ==1 else 3,-1,0)
	if g.ui03!=null and g.ui03.show_hints and _near(p,42.):
		_text(_hint()+" - забрать добычу",p+Vector2(0,27),Theme110.GOLD,9)
static func name_for(kind:int)->String:
	return NAMES[kind-8] if kind>=8 and kind<=13 else ""
static func color_for(kind:int)->Color:
	return COLS[kind-8] if kind>=8 and kind<=13 else Theme110.MUTED
static func event_for(code:int)->String:
	if code==47:return "Такое оружие уже экипировано"
	if code==48:return "Оружие оставлено на полу"
	return str(EVENT_TEXT.get(code,""))
func _data(method:String)->Variant:
	if g.core==null or not g.core.has_method(method):return PackedFloat32Array()
	return g.core.call(method)
func _texture(file:String)->Texture2D:
	if tex.has(file):return tex[file] as Texture2D
	var path="res://Artwork/World110/"+file+".png"
	var out:Texture2D=load(path) as Texture2D if ResourceLoader.exists(path) else null
	tex[file]=out
	return out
func _sprite(file:String,p:Vector2,size:Vector2,frame:int=0):
	var t:Texture2D=_texture(file)
	if t==null:return
	var origin=(p-size*.5).round()
	g.draw_texture_rect_region(t,Rect2(origin,size),Rect2(Vector2(frame*size.x,0),size),Color.WHITE,false,true)
func _text(s:String,p:Vector2,c:Color=Theme110.INK,size:int=9):
	var w:float=g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	g.label(s,p.x-w*.5,p.y,size,c)
func _banner(title:String,subtitle:String,c:Color):
	var r=Rect2(168,4,326,31)
	Theme110.panel(g,r,c,4,.86)
	Theme110.rule(g,r.position+Vector2(7,3),r.position+Vector2(319,3),c)
	_text(title,Vector2(331,16),c,11)
	_text(subtitle,Vector2(331,29),Theme110.INK,9)
func _near(p:Vector2,d:float=52.0)->bool:
	return g.player.distance_to(p)<=d
func _hint()->String:
	return g.input03.hint("interact0") if g.input03!=null else ""
func handle_interact(choice:int)->bool:
	if choice!=0 or g.menu or g.corridor_active or g.ui03==null or not g.ui03.can_simulate():return false
	var kind:int=int(g.state[10])
	if kind in [8,9,10,11,12,13]:
		g.core.interact(0);g.refresh();g.ui03.observe(0.0);return true
	var sec:Variant=_data("secret_floor_data")
	if sec.size()>=7 and g.player.distance_to(Vector2(sec[3],sec[4]))<=30.0 and ((sec[0]>0 and int(g.state[9])==14) or sec[0]<=0 and sec[2]<3):
		g.core.interact(0);g.refresh();g.ui03.observe(0.0);return true
	var body1210:Variant=_data("mimic_corpse1210")
	if body1210.size()==6 and body1210[5]<=0. and _near(Vector2(body1210[1],body1210[2]),30.):
		g.core.interact(0);g.refresh();g.ui03.observe(0.0);return true
	# Combat chest UI used to swallow F while its reward was locked. A
	# physically close unflipped crate is a distinct action during combat.
	if kind==1 and g.player.distance_to(Vector2(320,188))>30.0:
		var cover:Variant=_data("cover_flip_data")
		for i in range(0,cover.size()-6,7):
			if cover[i+3]==0 and _near(Vector2(cover[i],cover[i+1]),29.0):
				g.core.interact(0);g.refresh();g.ui03.observe(0.0);return true
	# Locked/animated chest handling passes to the native transaction rather
	# than the old UI's precondition/status interpretation.
	var cl:Variant=_data("chest_lock_data")
	if cl.size()>=6 and _near(Vector2(cl[0],cl[1]),30.0):
		g.core.interact(0);g.refresh();g.ui03.observe(0.0);return true
	return false
func draw_mimic(a:PackedFloat32Array,i:int,b:int)->bool:
	if mimic126!=null and mimic126.draw_live(a,i,b):
		return true
	var md:Variant=_data("mimic_data")
	if md.size()!=6 or a[i+5]>0:return false
	if Vector2(a[i],a[i+1]).distance_squared_to(Vector2(md[0],md[1]))>0.01 or absf(a[i+4]-md[3])>.02:return false
	var p=Vector2(md[0],md[1])
	if g.fx==null or g.fx.enemy_anim06==null or not g.fx.enemy_anim06.draw_mimic_hurt112(g,p,b,floori(i/8.0)):
		_sprite("mimic_"+str(b),p,Vector2(64,64),posmod(floori(g.t*12),12))
	_text("Мимик",p-Vector2(0,23),Color("#efa1b1"),9)
	return true
func champion_mark(a:PackedFloat32Array,i:int):
	var d:Variant=_data("champion_data")
	if d.size()<7:return
	var p=Vector2(a[i],a[i+1])
	if p.distance_squared_to(Vector2(d[0],d[1]))>.01 or absf(a[i+4]-d[4])>.02:return
	var c=Color("#efba78")
	# Low-profile physical badge, no duplicate actor or copied boss sprite.
	var q=(p+Vector2(0,-29)).round()
	g.draw_rect(Rect2(q.x-3,q.y-2,6,3),c.darkened(.45))
	g.draw_rect(Rect2(q.x-3,q.y-4,1,2),c);g.draw_rect(Rect2(q.x,q.y-5,1,3),c);g.draw_rect(Rect2(q.x+2,q.y-4,1,2),c)
	_text("Чемпион",q-Vector2(0,8),c,8)
func draw_cover(b:int)->bool:
	var data:Variant=_data("cover_flip_data")
	if environment1212==null:environment1212=preload("res://Environment1212.gd").new(g)
	var env_key1212:String=str(g.seed)+":"+str(int(g.state[7]))+":"+str(int(g.state[9]))
	if environment1212.draw_covers(g.core.crate_data(),data,b,env_key1212,g.t):
		for j in range(0,data.size()-6,7):
			var p1212=Vector2(data[j],data[j+1]).round()
			if int(data[j+3])==0 and _near(p1212,29.0) and g.player.distance_to(Vector2(320,188))>30.0 and g.ui03.show_hints:
				_text(_hint()+" - перевернуть",p1212+Vector2(0,24),Theme110.GOLD,8)
		return true
	if data.is_empty():return false
	var regular=PackedFloat32Array()
	var raw:PackedFloat32Array=g.core.crate_data()
	for i in range(0,raw.size()-5,6):
		var flipped=false
		for j in range(0,data.size()-6,7):
			if int(raw[i+5])==int(data[j+2]) and data[j+3]>0:flipped=true;break
		if not flipped:
			for z in range(6):regular.append(raw[i+z])
	g.fx.draw_crates(regular,b)
	for i in range(0,data.size()-6,7):
		var p=Vector2(data[i],data[i+1]).round()
		var status=int(data[i+3])
		if status==0:
			if _near(p,29.0) and g.player.distance_to(Vector2(320,188))>30.0 and g.ui03.show_hints:
				_text(_hint()+" — перевернуть",p+Vector2(0,24),Theme110.GOLD,8)
			continue
		var ratio:float=clampf(float(data[i+4])/maxf(.1,float(data[i+5])),0,1)
		if flipped_cover112==null:flipped_cover112=ObstacleCover112.new(g)
		flipped_cover112.draw_cover(b,p,int(data[i+6]),status,ratio,int(data[i+2]))
	return true
func _draw_portal(p:Vector2,active:bool,done:bool):
	var c=Color("#b79cce").darkened(.35 if done else 0.0)
	var a:float=g.t*.6
	g.art.glow(p,c,.40 if not done else .12,28)
	g.draw_arc(p,16,0,TAU,24,c.darkened(.44),2)
	g.draw_arc(p,21,a,a+TAU*.83,24,c,1)
	for i in range(6):
		var q=(p+Vector2.from_angle(i*TAU/6+a)*18).round()
		g.draw_rect(Rect2(q-Vector2.ONE,Vector2(3,3)),c.darkened(.15))
	if _near(p,65.0):
		var title="Тайное святилище пройдено" if done else ("Возврат в подземелье" if active else "Тайный разлом")
		_text(title,p+Vector2(0,31),c,10)
		if not done:_text(_hint()+" — войти" if not active else _hint()+" — вернуться",p+Vector2(0,42),Theme110.INK,8)
func draw_world_loot(b:int,k:int)->bool:
	var sec:Variant=_data("secret_floor_data")
	if sec.size()>=7:
		if sec[0]<=0 or int(g.state[9])==14:_draw_portal(Vector2(sec[3],sec[4]),sec[0]>0,sec[2]>=3)
	var r:Variant=_data("risk_room_data")
	if r.size()>=14:
		var p=Vector2(r[2],r[3]);var phase=int(r[1]);var col:Color=color_for(k)
		if phase!=1:
			_sprite("ritual_"+str(b),p,Vector2(64,64),k-8)
			if phase==2:g.art.glow(p,col,.45+sin(g.t*3)*.10,34)
		if phase==0:
			var reward:String="Награда: "+str(int(r[6]))+" монет"
			if int(r[4])>=0 and int(r[4])<g.WEAPONS.size():reward+=" · "+g.WEAPONS[int(r[4])]
			var cost:String="Жертва: "+str(r[7])+" HP" if k==8 else ("3 волны · бонус за "+str(int(r[10]))+" с" if k==9 else "Редкий усиленный противник")
			_banner(name_for(k),cost+" · добровольный зал",col)
			if _near(p,88.0):
				_text(reward,p+Vector2(0,43),col,9)
				_text(_hint()+" — принять",p+Vector2(0,57),Theme110.INK,9)
		elif phase==1:
			var detail="Победи всех врагов"
			if k==9:detail="Волна "+str(int(r[8]))+"/"+str(int(r[9]))+" · "+("Бонус: "+str(ceili(float(r[10])))+" с" if r[10]>0 else "Бонус истёк, зал ещё можно пройти")
			_banner(name_for(k),detail,col)
		elif phase==2:
			_banner(name_for(k),"Испытание пройдено · награда ждёт",col)
			if _near(p,70.0):_text(_hint()+" — забрать награду",p+Vector2(0,43),col,10)
		elif _near(p,54.0):_text("Награда получена",p+Vector2(0,43),Theme110.MUTED)
		return true
	var wr:Variant=_data("world_room_data")
	if wr.size()>=8:
		var p=Vector2(wr[2],wr[3]);var phase:int=int(wr[1]);var col:Color=color_for(k)
		if k==11:
			_sprite("ritual_"+str(b),p,Vector2(64,64),3)
			_banner("АЛТАРЬ","Благословение · "+str(int(wr[5]))+" монет" if phase<3 else "Дар принят",col)
			if phase<3 and _near(p,70.0):_text(_hint()+" — поднести дар",p+Vector2(0,42),col)
		elif k==12:
			if phase<3:
				_sprite("rescue_"+str(clampi(int(wr[4]),0,4)),p,Vector2(32,40))
				if phase<2:
					# Iron cage in front of actual captive; releases only on native victory.
					var cage=Rect2(p-Vector2(21,27),Vector2(42,49))
					g.draw_rect(cage,Color("#292b32"),false,2)
					g.draw_rect(cage.grow(-2),Theme110.GOLD.darkened(.38),false,1)
					for x in range(-18,20,7):g.draw_line(p+Vector2(x,-24),p+Vector2(x,20),Color("#817a78"),1)
			var nm:String=NPC_NAMES[clampi(int(wr[4]),0,4)]
			var subtitle="Спаси пленника" if phase==0 else ("Победи стражу · волна "+str(int(wr[6]))+"/"+str(int(wr[7])) if phase==1 else ("Освободи пленника" if phase==2 else "Спасён"))
			_banner(nm,subtitle,col)
			if phase in [0,2] and _near(p,70.0):_text(_hint()+(" — помочь" if phase==0 else " — освободить"),p+Vector2(0,37),col)
		elif k==13:
			_banner("ТАЙНОЕ СВЯТИЛИЩЕ","Победи стражу и вернись" if g.state[13]<=0 else "Святилище очищено · награда за возвращение",col)
			if g.state[13]>0:_draw_portal(p,true,false)
		return true
	var locked:Variant=_data("chest_lock_data")
	if locked.size()>=6:
		var phase=int(locked[4])
		# Only the original enemy and its persistent corpse are rendered.
		# A claimed corpse stays inert and does not become an ordinary chest.
		if phase==1 or (mimic126!=null and (mimic126.death_active() or mimic126.has_corpse1210())):return true
	return false
func draw_hud():
	if g.menu or g.corridor_active or g.ui03.is_rush09():return
	var sec:Variant=_data("secret_floor_data")
	if sec.size()>=7 and sec[0]>0:g.label("ТАЙНОЕ СВЯТИЛИЩЕ",403,99,9,Color("#c4a8d7"))
	var d:Variant=_data("room_event_data")
	if d.size()>=4 and int(d[0])>0 and int(g.state[10])==1:
		var names=["","Засада","Подкрепление","Перекрёстный огонь"]
		var p:int=clampi(int(d[0]),0,3)
		_text(names[p],Vector2(331,12),Theme110.GOLD,10)
