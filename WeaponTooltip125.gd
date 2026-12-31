extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## One contextual native-UI plate for a real nearby weapon, read-only.
## Positions, statuses, prices and current ammo all come from VaultCore.
const Theme125=preload("res://UITheme101.gd")
const Rush125=preload("res://RushState09.gd")
const RANK_COLOR=[Color("#d5c9b5"),Color("#8cbce0"),Color("#c8a9e3"),Color("#efc17d")]
const RANK_NAME=Catalog129.RANKS
const PICK_RADIUS=30.0
const WIDTH_MIN=142.0
const WIDTH_MAX=190.0
const SAFE_LEFT=6.0
const SAFE_RIGHT=634.0
const SAFE_TOP=98.0
const SAFE_BOTTOM=320.0
var g
var trace:Dictionary={}
func _init(host):g=host
static func _add(candidates:Array,p:Vector2,id:int,rank:int,source:String,price:int=-1,mag:int=-1,reserve:int=-2):
	if id<0 or rank<0 or rank>3:return
	candidates.append({"p":p,"id":id,"rank":rank,"source":source,"price":price,"mag":mag,"reserve":reserve})
static func choose(candidates:Array,player:Vector2)->Dictionary:
	# Ties favor a physically dropped weapon (E attempts that first).
	var out:Dictionary={}
	var distance=PICK_RADIUS*PICK_RADIUS
	for item in candidates:
		var d=player.distance_squared_to(item.p)
		if d<=distance and (out.is_empty() or d<distance or (item.source=="ground" and out.source!="ground")):
			out=item;distance=d
	return out
func collect_candidates(ground:PackedFloat32Array,allowed:bool)->Array:
	var a:Array=[]
	if g.get("core")==null or g.get("ui03")==null or not g.ui03.can_simulate() or g.ui03.in_corridor():return a
	if g.state.size()<22 or g.state[20]>0. or g.state[21]>0.:return a
	var core=g.core
	var rush=Rush125.read(core)
	if not rush.is_empty():
		# Rush chests are opaque until opened; the selected reward is equipped.
		return a
	if not allowed or g.state[13]<=0.:return a
	for i in range(0,ground.size()-7,8):
		_add(a,Vector2(ground[i],ground[i+1]),int(ground[i+2]),int(ground[i+3]),"ground",-1,int(ground[i+4]),int(ground[i+5]))
	var shop=Rush125.campaign_shop(core)
	for i in range(0,shop.size()-6,7):
		if int(shop[i+2])==0 and int(shop[i+6])==0:
			_add(a,Vector2(shop[i],shop[i+1]),int(shop[i+3]),int(shop[i+4]),"shop",int(shop[i+5]))
	var chest=Rush125.campaign_chest(core)
	# A defeated mimic is exposed loot, not a closed chest.
	if chest.size()==5 and int(chest[4])==0 and core.has_method("mimic_corpse1210"):
		var corpse:PackedFloat32Array=core.mimic_corpse1210()
		if corpse.size()==6 and corpse[5]<=0.:
			_add(a,Vector2(corpse[1],corpse[2]),int(chest[2]),int(chest[3]),"chest")
	return a
static func describe(item:Dictionary,stats:PackedFloat32Array,name:String,action:String,coins:int)->Dictionary:
	if stats.size()<14:return {}
	var id=int(item.id);var mag_cap=maxi(0,roundi(stats[4]))
	var per="Урон %.2f"%stats[0]
	if int(stats[12])>1:per="Урон %.2f/сн. · %d сн."%[stats[0],int(stats[12])]
	var interval=("КД %.2f с · заряд"%stats[1]) if Catalog129.charged(id) else ("Интервал %.2f с"%stats[1])
	var lines:Array=[per,interval]
	if float(item.get("charge129",0.))>0.:lines.append("Заряд %.2f с"%float(item.charge129))
	var resources:Array[String]=[]
	if stats[3]>0.:resources.append("Мана %.1f"%stats[3])
	if mag_cap>0:
		var magic_mag=(int(item.reserve)==-3) if item.source=="ground" else (int(item.get("mode129",4 if Catalog129.magic_mag(id) else 3))==4)
		var loaded=clampi(int(item.mag),0,mag_cap) if item.source=="ground" else mag_cap
		if magic_mag:
			resources.append("Заряды %d/%d"%[loaded,mag_cap])
		elif item.source=="ground":
			var reserve=int(item.reserve)
			var extra=" + ∞" if reserve==-1 else (" + %d"%maxi(0,reserve))
			resources.append("Патроны %d/%d%s"%[loaded,mag_cap,extra])
		elif item.source=="rush":resources.append("Патроны %d · ∞"%mag_cap)
		else:resources.append("Магазин %d"%mag_cap)
		if stats[5]>0.:resources.append("Перез. %.2f с"%stats[5])
	elif resources.is_empty():resources.append("Без расхода")
	var last=action
	if item.source=="shop":last="Цена %d мон. · %s"%[int(item.price),action]
	return {"name":name,"title":name+" · "+RANK_NAME[clampi(int(item.rank),0,3)],"rarity":RANK_NAME[clampi(int(item.rank),0,3)],"rows":lines,"resources":resources,"action":last,"affordable":item.source!="shop" or coins>=int(item.price)}
static func placement(anchor:Vector2,width:float,height:float,notice:bool=false)->Rect2:
	var bottom=SAFE_BOTTOM
	# Existing temporary notice occupies y294..313 around the center.
	if notice and absf(anchor.x-320.)<width*.5+110.:bottom=292.
	var x=clampf(anchor.x-width*.5,SAFE_LEFT,SAFE_RIGHT-width)
	var y=maxf(SAFE_TOP,anchor.y+10.)
	if y+height>bottom:
		y=bottom-height
		# The bottom edge exception uses a lateral place so a panel never
		# covers the actual weapon/hero when there is no vertical clearance.
		if y<anchor.y+8. and y+height>anchor.y-18.:
			var side_right=anchor.x+20.
			var side_left=anchor.x-width-20.
			if side_right+width<=SAFE_RIGHT:x=side_right
			elif side_left>=SAFE_LEFT:x=side_left
			else:x=clampf(x,SAFE_LEFT,SAFE_RIGHT-width)
	return Rect2(Vector2(roundf(x),roundf(y)),Vector2(roundf(width),roundf(height)))
func _tw(text:String,fs:int)->float:return g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
func _font_size(text:String,width:float,size:int)->int:
	while size>8 and _tw(text,size)>width:size-=1
	return size
func _line(text:String,r:Rect2,baseline:float,size:int,col:Color):
	var fs=_font_size(text,r.size.x-14.,size)
	var x=r.get_center().x-_tw(text,fs)*.5
	g.draw_string(g.font,Vector2(roundf(x),roundf(baseline)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)
func _pack(parts:Array,max_width:float,size:int)->Array[String]:
	var rows:Array[String]=[]
	var line=""
	for part in parts:
		var next=String(part) if line.is_empty() else line+" · "+String(part)
		if not line.is_empty() and _tw(next,size)>max_width:
			rows.append(line);line=String(part)
		else:line=next
	if not line.is_empty():rows.append(line)
	return rows
func draw(ground:PackedFloat32Array,player:Vector2,allowed:bool):
	trace.clear()
	var item=choose(collect_candidates(ground,allowed),player)
	if item.is_empty() or not g.core.has_method("weapon_stats110"):return
	var stats:PackedFloat32Array=g.core.weapon_stats110(int(item.id),int(item.rank))
	if g.core.has_method("weapon_ammo_mode129"):item["mode129"]=int(g.core.weapon_ammo_mode129(int(item.id)))
	if g.core.has_method("weapon_charge_duration129"):item["charge129"]=float(g.core.weapon_charge_duration129(int(item.id),int(item.rank)))
	if stats.size()<14:return
	var name=String(g.WEAPONS[int(item.id)]) if int(item.id)<g.WEAPONS.size() else "Оружие №%d"%int(item.id)
	var hint=String(g.input03.hint("interact0")) if g.input03!=null else ""
	var verb="Взять"
	if item.source=="shop":
		hint=String(g.ui03._shop_buy_hint09());verb="Купить"
	elif item.source=="rush":verb="Выбрать"
	elif item.source=="ground" and int(g.state[14])>=0 and int(g.state[15])>=0:verb="Заменить"
	var desc=describe(item,stats,name,(hint+" · " if not hint.is_empty() else "")+verb,int(g.state[6]))
	if desc.is_empty():return
	# Keep the middle row short and wrap only real resources, never invent
	# a value or clip it to force a fixed width.
	var middle=_pack(desc.rows,WIDTH_MAX-14.,9)
	var resource=_pack(desc.resources,WIDTH_MAX-14.,9)
	var all:Array[String]=[]
	all.append_array(middle);all.append_array(resource)
	var width=WIDTH_MIN
	for text in all:width=maxf(width,_tw(text,9)+16.)
	width=clampf(maxf(width,maxf(maxf(_tw(desc.name,10),_tw(desc.rarity,9))+16.,_tw(desc.action,9)+16.)),WIDTH_MIN,WIDTH_MAX)
	var height=26.+float(all.size())*11.+13.
	var camera=g.get("camera110")
	var anchor:Vector2=item.p
	if camera!=null:anchor=camera.world_to_screen(anchor)
	var notice=(g.get("loot_timer")!=null and float(g.loot_timer)>0.)
	var rect=placement(anchor,width,height,notice)
	# Paint in fixed logical screen pixels, so aiming/zoom does not stretch
	# the little plaque or move it into the top/bottom HUD.
	if camera!=null:camera.begin_hud()
	Theme125.panel(g,rect,Color.WHITE,4,.91)
	var rank_color:Color=RANK_COLOR[int(item.rank)]
	Theme125.rule(g,rect.position+Vector2(5,2),Vector2(rect.end.x-6,rect.position.y+2),rank_color)
	g.draw_rect(rect.grow(-1),Color(rank_color,.78),false,1)
	_line(desc.name,rect,rect.position.y+13.,10,rank_color)
	_line(desc.rarity,rect,rect.position.y+24.,9,rank_color)
	var y=rect.position.y+35.
	for text in all:
		_line(text,rect,y,9,Theme125.INK)
		y+=11.
	_line(desc.action,rect,rect.end.y-4.,9,Theme125.GOLD if desc.affordable else Theme125.DANGER)
	if camera!=null:camera.begin_world()
	trace={"item":item.duplicate(),"stats":stats.duplicate(),"rect":rect,"anchor":anchor,"name":desc.name,"title":desc.title,"rows":all,"action":desc.action}

