extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## Two balanced pages for all 18 run relic slots, and live read-only weapon
## stats for each equipped slot. This does not equip, switch or change stats.
const Theme110=preload("res://UITheme101.gd")
const OldData=preload("res://UI04.gd")
const ArchiveData=preload("res://MetaArchive110.gd")
const MetaData=preload("res://Meta110.gd")
const PAGE0=Rect2(398,149,91,19)
const PAGE1=Rect2(496,149,100,19)
const BACK=Rect2(225,322,190,24)
const RARITY_NAME=Catalog129.RANKS
const RARITY_COL=[Color("#cad5d8"),Color("#75b5e3"),Color("#b594e3"),Color("#ecc478")]
const OLD_SHORT=[
	"Блок пуль • комбо","Быстрые одиночные выстрелы","Пробивающий болт",
	"Круговой удар • замедление","Быстрая серия • комбо","Цепная молния",
	"Рикошет от стен","Дробь • ближняя дистанция","Ледяное замедление",
	"Пробивающий луч","Три волны • отталкивание","Двойной заряд • рикошет",
	"Три луча • цепь • холод","Шипастый взмах • комбо","Разъедающие осколки",
	"Удержание атаки • взрыв звезды","Блок пуль • длинный клинок"
]
const NEW_SHORT=["Холод → цепь молний","Блок пуль → усиленный взмах","Ядовитые заряды","Перекат → пробивающий снаряд"]
const MELEE_SHORT126=[
	"Дальний выпад · пробитие",
	"Широкая дуга · отражение",
	"Рубящий сектор · сильный финиш",
	"Точный выпад · высокий крит",
	"Дробящий удар · замедление",
	"Широкий крюк · сильный внешний край"
]
const NEW_RELIC_SHORT=[
	"Охлаждение → цепная молния","После блока усиливает следующий удар","Заражённые враги взрываются при смерти",
	"Перекат повышает крит следующей атаки","8 прямых попаданий дают энергию","Чистая зачистка восстанавливает броню",
	"Усиливает последний патрон в магазине","Смена ближнего/дальнего усиливает удар"
]
var game
var input
var meta
var archive
var page:int=0
func _init(host,controls,tracker,archive_view):
	game=host;input=controls;meta=tracker;archive=archive_view
func reset():page=0
func command(cmd:String,mouse:Vector2)->bool:
	if cmd in ["back","pause","cancel_skill","inventory"]:return false
	if cmd in ["left","right","wheel_up","wheel_down"]:page=1-page
	if cmd=="click":
		if BACK.has_point(mouse):return false
		if PAGE0.has_point(mouse):page=0
		if PAGE1.has_point(mouse):page=1
	return true
func _text(s:String,x:float,y:float,size:int,c:Color=Theme110.INK,width:float=0.,center:bool=false):
	var font=game.font
	while width>0. and size>7 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
	if center:x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	game.label(s,x,y,size,c)
func _button(r:Rect2,s:String,active:bool=false):
	var hover=not input.using_pad() and r.has_point(game.get_local_mouse_position())
	Theme110.panel(game,r,Color.WHITE,1 if active or hover else 2)
	_text(s,r.get_center().x,r.position.y+r.size.y*.66,10,Theme110.INK,r.size.x-10,true)
func _name(id:int)->String:
	if id>=17 and id<=20:return MetaData.FALLBACK_NAMES[id-17]
	if id>=0 and id<game.WEAPONS.size():return str(game.WEAPONS[id])
	return "Пусто"
func _draw_texture(name:String,r:Rect2,col:Color=Color.WHITE)->bool:
	var tex:Texture2D=game.art.asset(name)
	if tex==null:return false
	var sz=tex.get_size()
	if sz.x<=0. or sz.y<=0.:return false
	var factor=minf(r.size.x/sz.x,r.size.y/sz.y)
	if factor>=1.:factor=floorf(minf(2.,factor))
	var fit=(sz*factor).round()
	game.draw_texture_rect(tex,Rect2((r.get_center()-fit*.5).round(),fit),false,col)
	return true
func _stats(id:int,rank:int,equipped:bool,combat:PackedFloat32Array)->PackedFloat32Array:
	if game.core.has_method("weapon_stats110"):
		var native:PackedFloat32Array=game.core.weapon_stats110(id,rank)
		if native.size()>=14:return native
	# Compatibility with old cores for isolated native rendering. Never
	# switch a real weapon temporarily simply to read the inactive slot.
	if equipped and combat.size()>=12:return PackedFloat32Array([combat[9],combat[10],0.,combat[11],combat[2],0.,combat[5]/100.,0.,0.,0.,0.,0.,0.,0.])
	return PackedFloat32Array()
func _draw_weapon(slot:int,s:PackedFloat32Array,combat:PackedFloat32Array,ammo:PackedInt32Array,rush:PackedInt32Array):
	var x=44+slot*281;var r=Rect2(x,60,271,86)
	var id=int(s[14+slot]);var active=int(s[16])==slot
	var disabled=slot==1 and not rush.is_empty()
	Theme110.panel(game,r,Color.WHITE,1 if active and not disabled else 0)
	if disabled:
		_text("Слот 2 недоступен",x+12,82,12,Theme110.MUTED,247)
		_text("В битвах с боссами выбирается одно оружие.",x+12,102,9,Theme110.INK,247)
		return
	if id<0 or id>=game.WEAPONS.size():
		_text("Слот "+str(slot+1)+": пусто",x+12,82,12,Theme110.MUTED,247)
		_text("Найдите или купите оружие в походе.",x+12,102,9,Theme110.INK,247)
		return
	var rar=clampi(int(combat[slot]) if combat.size()>=2 else 0,0,3)
	_draw_texture("weapon_%d"%id,Rect2(x+8,68,39,26))
	_text("Слот "+str(slot+1)+": "+_name(id),x+53,78,11,Theme110.INK,204)
	_text(RARITY_NAME[rar]+(" • выбрано" if active else ""),x+53,91,9,RARITY_COL[rar],204)
	var v=_stats(id,rar,active,combat)
	Theme110.rule(game,Vector2(x+12,96),Vector2(x+259,96),RARITY_COL[rar])
	if v.size()>=14:
		_text("Урон %.2f  •  Перерыв %.2f с  •  Крит %.0f%%"%[v[0],v[1],v[6]*100.],x+12,109,9,Theme110.JADE,247)
	else:_text("Характеристики доступны при выборе",x+12,109,9,Theme110.MUTED,247)
	var q=slot*5
	var ammo_text=""
	if ammo.size()>=10:
		var mode=int(ammo[q+4])
		if mode in [2,3]:
			ammo_text="Магазин %d / %d • запас %s"%[int(ammo[q]),int(ammo[q+1]),"∞" if mode==2 else str(maxi(0,int(ammo[q+2])))]
		elif mode==4:ammo_text="Заряды %d / %d"%[int(ammo[q]),int(ammo[q+1])]
		elif mode==1:ammo_text="Без магазина"
	elif active and v.size()>=14 and v[4]>0.:
		ammo_text="Магазин %d / %d"%[int(s[30]),int(v[4])]
	if v.size()>=14 and v[3]>0.:
		ammo_text+=(" • " if not ammo_text.is_empty() else "")+"Энергия %.1f"%v[3]
	if Catalog129.charged(id) and game.core.has_method("weapon_charge_duration129"):
		ammo_text+=(" · " if not ammo_text.is_empty() else "")+"Заряд %.2f с"%float(game.core.weapon_charge_duration129(id,rar))
	if ammo_text.is_empty():ammo_text="Без расхода патронов" if id in [0,3,4,13,16,18,21,22,23,24,25,26] else "Дальнобойное оружие"
	_text(ammo_text,x+12,121,9,Theme110.MUTED,247)
	var detail:String=Catalog129.short_new(id) if Catalog129.new_id(id) else (OLD_SHORT[id] if id<17 else (NEW_SHORT[id-17] if id<=20 else MELEE_SHORT126[id-21]))
	_text(detail,x+12,135,9,Theme110.GOLD,247)
func _relic_title(id:int)->String:return str(OldData.RELIC_NAMES[id]) if id<10 else MetaData.FALLBACK_NAMES[4+id-10]
func _relic_text(id:int)->String:return str(OldData.RELIC_TEXT[id]) if id<10 else NEW_RELIC_SHORT[id-10]
func _count_range(flags:int,first:int,last:int)->int:
	var count=0
	for i in range(first,last):
		if flags&(1<<i):count+=1
	return count
func draw(stats:Dictionary):
	if game.state.size()<35:return
	var s:PackedFloat32Array=game.state
	Theme110.shade(game,.66)
	Theme110.panel(game,Rect2(30,18,580,333))
	_text("ИНВЕНТАРЬ",320,35,18,Theme110.GOLD,555,true)
	_text("Герой: "+str(game.NAMES[clampi(int(s[24]),0,4)])+"  •  Этаж "+str(int(s[7])+1)+" / "+str(int(s[35]) if s.size()>35 else 10)+"  •  "+str(game.BIOMES[clampi(int(s[8]),0,9)]),320,50,10,Theme110.MUTED,555,true)
	var combat:PackedFloat32Array=game.core.combat_data() if game.core.has_method("combat_data") else PackedFloat32Array()
	var ammo:PackedInt32Array=game.core.ammo_data() if game.core.has_method("ammo_data") else PackedInt32Array()
	var rush:PackedInt32Array=game.core.boss_rush_data() if game.core.has_method("run_mode") and int(game.core.run_mode())==1 else PackedInt32Array()
	for slot in range(2):_draw_weapon(slot,s,combat,ammo,rush)
	var flags=int(s[32])&262143
	_text("Реликвии похода  •  %d / 18"%_count_range(flags,0,18),44,163,12,Theme110.GOLD,306)
	_button(PAGE0,"I • %d/10"%_count_range(flags,0,10),page==0)
	_button(PAGE1,"II • %d/8"%_count_range(flags,10,18),page==1)
	var start=page*10;var end=mini(18,start+10)
	var current_mask=int(game.core.meta_unlocks110()) if game.core.has_method("meta_unlocks110") else meta.unlock_mask
	for i in range(start,end):
		var k=i-start;var x=44+(k%2)*281;var y=174+(k/2)*26
		var r=Rect2(x,y,271,24)
		var owned=(flags&(1<<i))!=0
		Theme110.panel(game,r,Color.WHITE,0 if owned else 5,.9)
		if owned:
			game.draw_rect(Rect2(x+2,y+4,2,16),Theme110.GOLD)
			if not _draw_texture("relic_%d"%i,Rect2(x+7,y+1,23,22)):archive._glyph(Vector2(x+18,y+12),i,Theme110.GOLD)
			_text(_relic_title(i),x+35,y+11,10,Theme110.GOLD,229)
			_text(_relic_text(i),x+35,y+21,8,Theme110.INK,229)
		else:
			if i>=10 and not meta.relic_available(i):
				_text("Закрытая реликвия",x+10,y+11,9,Theme110.MUTED,250)
				_text(meta.requirement(4+i-10),x+10,y+21,8,Theme110.MUTED,250)
			elif i>=10 and (current_mask&(1<<(4+i-10)))==0:
				_text(_relic_title(i),x+10,y+11,9,Theme110.MUTED,250)
				_text("Добавится в пул следующего похода",x+10,y+21,8,Theme110.MUTED,250)
			else:
				_text("Не найдено",x+10,y+11,9,Theme110.MUTED,250)
				_text("Нет эффекта в этом походе",x+10,y+21,8,Theme110.MUTED,250)
	var elapsed=maxi(0,int(stats.get("seconds",0)))
	_text("Время %02d:%02d  •  Комнаты %d  •  Противники %d  •  Монеты %d"%[int(elapsed/60),elapsed%60,int(stats.get("visited",0)),int(stats.get("kills",0)),int(s[6])],44,313,10,Theme110.JADE,554)
	_button(BACK,"Закрыть ["+input.hint("back")+"]")
	_text(input.hint("navigate")+" — листать",130,337,9,Theme110.MUTED,168,true)
	_text("Эффекты только этого похода",513,337,9,Theme110.MUTED,166,true)

