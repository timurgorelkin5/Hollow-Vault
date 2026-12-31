extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## The permanent field journal is a purely read-only view of real discovery
## data. Unknown entries remain unknown; unlocks appear in their own list.
const MetaTheme=preload("res://UITheme101.gd")
const OldData=preload("res://UI04.gd")
const MetaData=preload("res://Meta110.gd")
const TABS=["Открытия","Арсенал","Реликвии","Бестиарий","Спасённые"]
const VISIBLE=6
const TAB_START=32
const TAB_W=112
const TAB_GAP=4
const ROW_TOP=103
const ROW_H=31
const ROW_W=338
const ROW_X=32
const BACK=Rect2(224,314,192,25)
const PREV=Rect2(32,292,40,18)
const NEXT=Rect2(330,292,40,18)
const DETAIL=Rect2(382,103,226,207)
const UNLOCK_DESC=[
	"Холодный болт. Попадание по охлаждённой цели вызывает цепь молний.",
	"Блок пули заряжает следующий режущий удар.",
	"Ядовитые заряды заражают цель.",
	"После переката выпускает усиленный пробивающий снаряд.",
	"Охлаждённые цели проводят молнии.",
	"Следующий удар после блока усилен.",
	"Заражённые враги взрываются при смерти.",
	"Перекат повышает крит следующей атаки.",
	"Серия восьми прямых попаданий восстанавливает энергию.",
	"Зачистка без урона восстанавливает броню.",
	"Усиливает последний патрон в магазине.",
	"Смена между ближним и дальним оружием усиливает следующий удар."
]
const OLD_WEAPON_DESC=[
	"Рунный клинок с комбо. Взмах блокирует летящие пули.",
	"Быстрые одиночные выстрелы из магазина. Требует перезарядки.",
	"Медленный мощный пробивающий болт. Несколько целей на одной линии.",
	"Круговой взмах блокирует пули и замедляет врагов.",
	"Быстрые взмахи блокируют пули вблизи. Сильный финал комбо.",
	"Цепная молния поражает соседние цели, расходуя энергию.",
	"Рикошетный выстрел отскакивает от стен. Высокая вероятность крита.",
	"Шестизарядный залп дробью. Особенно опасен вблизи.",
	"Ледяная сфера замедляет врага. Использует энергию.",
	"Мощный быстрый пробивающий луч. Малый магазин и расход энергии.",
	"Три волны давления пронзают врагов и отталкивают цель.",
	"Два проклятых заряда, усиливающихся при ограниченных рикошетах.",
	"Три луча с преломлением, цепным уроном и охлаждением.",
	"Широкий взмах блокирует пули. Финал комбо выпускает шипы.",
	"Разъедающий снаряд раскалывается при попадании на замедляющие осколки.",
	"Зарядите звезду хаоса удержанием атаки. Столкновение вызывает взрыв и осколки.",
	"Чёрная катана Каина: блок пуль и увеличенная дальность удара."
]
const MELEE_WEAPON_DESC126=[
	"Копьё: узкий дальний выпад сквозь несколько врагов, парирование в направлении удара.",
	"Двуручный меч: широкая дуга с отражением снарядов, завершающий удар расширяет дистанцию.",
	"Секира: мощный рубящий сектор, завершающий удар комбо усиливает урон и ошеломление.",
	"Рапира: быстрый точный выпад, высокая вероятность критического удара и узкое парирование.",
	"Булава: дробящий сектор, кратковременное замедление врагов и парирование.",
	"Боевая коса: широкий сектор, крюк поражает несколько врагов; внешний край сильнее ближнего."
]
const ENEMY_NAMES=[
	"Костяной воин","Костяной охотник","Заклинатель костей",
	"Корневой ползун","Споровый мотылёк","Вздутый гриб",
	"Железный страж","Печной бегун","Заклинатель шлака",
	"Око бездны","Осколочный охотник","Лучевая сфера",
	"Глубинный пловец","Извивающийся угорь","Утонувший заклинатель",
	"Песчаный ритуалист","Проклятый шакал","Алтарный обелиск",
	"Око наблюдателя","Звёздный дозорный","Пространственный призрак",
	"Тёмный отпрыск","Шипастый ползун","Осквернённый зверь",
	"Тяжёлый отпрыск","Червеобразная личинка","Плюющийся слизень",
	"Атомный осколок","Слепой дух","Ползучий рой щупалец"
]
const ENEMY_DESC=[
	"Сближается с героем и наносит удар в ближнем бою.","Обходит с фланга и резко прыгает к цели.","Держит дистанцию и бросает костяные снаряды.",
	"Ползёт по полу и атакует корнями.","Кружит вокруг героя, рассыпая споры.","Медленно приближается и выбрасывает облако спор.",
	"Тяжёлый противник с сильным ударом молота.","Быстро меняет позицию и сближается.","Держит дальнюю дистанцию и метает раскалённые снаряды.",
	"Летит вокруг героя и выплёскивает космические заряды.","Быстро смещается и атакует с фланга.","Неподвижнее других; опасен дистанционными лучами.",
	"Сближается, чтобы атаковать вблизи.","Извивается сбоку и резко меняет курс.","Обстреливает героя с дальней дистанции.",
	"Держит расстояние и вызывает ритуальные атаки.","Обходит с фланга и стремительно сближается.","Неподвижный дальний заклинатель.",
	"Кружит вокруг героя, удерживая дистанцию.","Медленно смещается и атакует издалека.","Ищет удобную позицию сбоку.",
	"Массивный лесной монстр ближнего боя.","Медленно приближается, атакуя шипами.","Ускоряется и атакует с разбега.",
	"Тяжёлое порождение глубин, опасно вблизи.","Быстро ползёт с переменчивой траекторией.","Держит дистанцию и выплёвывает заряды.",
	"Плавает по кругу на расстоянии от цели.","Смещается и атакует издали.","Приближается, извиваясь и меняя направление."
]
const ELITE_NAMES=["Щитоносец","Лекарь","Фланговый охотник","Призыватель","Стрелок подавления","Чемпион испытания"]
const ELITE_DESC=[
	"Лобовой щит поглощает попадания. Его можно сломать или обойти сбоку.",
	"Лечит ближайших союзников. Уничтожьте его прежде остальных.",
	"Резко обходит героя с фланга. Следите за перемещением.",
	"Призывает ограниченное число подкреплений, оставаясь в бою.",
	"Выпускает веер из пяти снарядов. Ищите пространство между ними.",
	"Усиленный противник в рискованной комнате. Награда за реальную победу."
]
const BOSS_DESC=[
	"Охраняет склеп. Размашистая коса, призывы и преследующие костяные жнецы.",
	"Правит грибным садом. Сеет споры, корни и вылупляющиеся ростки.",
	"Защитник кузни. Молот, магнитное притяжение и следы расплавленного металла.",
	"Повелитель пустоты. Лучи и вращающиеся связанные осколки.",
	"Владыка моря. Приливные гребни и удары длинными щупальцами.",
	"Владыка масок. Фантомы, проклятые заряды и преследующие маски.",
	"Страж ворот пространства. Порталы, лучи и созвездия.",
	"Владычица чёрного леса. Растущие корни и порождения.",
	"Исток нечисти. Подвижные сгустки, разливающаяся слизь и разделение.",
	"Владыка хаоса. Орбитальные глаза, гравитационные воронки и волны."
]
var game
var input
var meta
var tab:int=0
var selection:int=0
var scroll:int=0
func _init(host:Node2D,controls,tracker):
	game=host;input=controls;meta=tracker
func reset():
	tab=0;selection=0;scroll=0
func count()->int:
	match tab:
		0:return 12
		1:return game.WEAPONS.size()
		2:return 18
		3:return 31 # 18 mythos creatures + 6 gods + mimic + six specialist roles
		4:return rescue_count()
	return 0
func rescue_count()->int:return 5
func _tab_rect(index:int)->Rect2:return Rect2(TAB_START+index*(TAB_W+TAB_GAP),61,TAB_W,24)
func _row_rect(index:int)->Rect2:return Rect2(ROW_X,ROW_TOP+index*ROW_H,ROW_W,ROW_H-2)
func set_tab(n:int):
	tab=posmod(n,TABS.size());selection=0;scroll=0
func nav(n:int):
	selection=clampi(selection+n,0,maxi(0,count()-1))
	scroll=clampi(scroll,0,maxi(0,count()-VISIBLE))
	if selection<scroll:scroll=selection
	elif selection>=scroll+VISIBLE:scroll=selection-VISIBLE+1
func command(cmd:String,mouse:Vector2)->bool:
	if cmd in ["back","pause","cancel_skill","map","home"]:return false
	if cmd=="left":set_tab(tab-1)
	elif cmd=="right":set_tab(tab+1)
	elif cmd=="up":nav(-1)
	elif cmd=="down":nav(1)
	elif cmd=="wheel_up":nav(-3)
	elif cmd=="wheel_down":nav(3)
	elif cmd=="click":
		if BACK.has_point(mouse):return false
		if PREV.has_point(mouse):nav(-VISIBLE);return true
		if NEXT.has_point(mouse):nav(VISIBLE);return true
		for i in range(TABS.size()):
			if _tab_rect(i).has_point(mouse):set_tab(i);return true
		for i in range(VISIBLE):
			if _row_rect(i).has_point(mouse) and scroll+i<count():selection=scroll+i
	return true
func _weapon_name(id:int)->String:
	if id>=17 and id<=20:return MetaData.FALLBACK_NAMES[id-17]
	var names=game.WEAPONS
	return str(names[id]) if id>=0 and id<names.size() else "Оружие "+str(id+1)
func _relic_name(id:int)->String:
	if id>=10:return MetaData.FALLBACK_NAMES[4+id-10]
	return str(OldData.RELIC_NAMES[id])
func _mythos_entry117(i:int)->int:return i+12 if i<18 else i+16
func _name(i:int)->String:
	match tab:
		0:return MetaData.FALLBACK_NAMES[i]
		1:return _weapon_name(i) if known(i) else "Неизвестное оружие"
		2:return _relic_name(i) if known(i) else "Неизвестная реликвия"
		3:
			if not known(i):return "Неизвестное существо"
			i=_mythos_entry117(i)
			if i<30:return ENEMY_NAMES[i]
			if i<40:return str(game.BOSSES[i-30])
			if i==40:return "Мимик"
			return ELITE_NAMES[i-41]
		4:return rescue_name(i) if known(i) else "Неизвестный странник"
	return ""
func known(i:int)->bool:
	match tab:
		0:return meta.unlocked(i)
		1:return meta.discovered_weapon(i)
		2:return meta.discovered_relic(i)
		3:
			i=_mythos_entry117(i)
			if i<30:return meta.discovered_enemy(i/3,i%3)
			if i<40:return meta.discovered_boss(i-30)
			if i==40:return meta.discovered_mimic()
			return meta.discovered_elite(i-40)
		4:return meta.discovered_rescue(i)
	return false
func rescue_name(i:int)->String:return ["Архивист","Кузнец","Алхимик","Картограф","Страж"][i]
func rescue_text(i:int)->String:return ["Собирает забытые записи.","Ремонтирует снаряжение.","Изучает смеси и настои.","Исследует тайные проходы.","Защищает убежище."][i]
func rescue_asset(i:int)->String:return "World110/rescue_%d"%i
func _base_rarity129(id:int)->String:
	if game.core!=null and game.core.has_method("weapon_rarity_floor129"):
		var grade=int(game.core.weapon_rarity_floor129(id))
		if grade>=0 and grade<4:return "Базовая редкость: "+Catalog129.RANKS[grade]+". "
	return ""
func _description(i:int)->String:
	match tab:
		0:return UNLOCK_DESC[i]
		1:
			if i<17:return _base_rarity129(i)+OLD_WEAPON_DESC[i]
			if i<=20:return _base_rarity129(i)+UNLOCK_DESC[i-17]
			if Catalog129.new_id(i):
				var desc=Catalog129.long_new(i)
				if game.core!=null and game.core.has_method("weapon_rarity_floor129"):
					var grade=int(game.core.weapon_rarity_floor129(i))
					if grade>=0 and grade<4:desc="Базовая редкость: "+Catalog129.RANKS[grade]+". "+desc
				return desc
			return _base_rarity129(i)+MELEE_WEAPON_DESC126[i-21] if i-21<MELEE_WEAPON_DESC126.size() else ""
		2:
			if i<10:return str(OldData.RELIC_TEXT[i])
			return UNLOCK_DESC[4+i-10]
		3:
			i=_mythos_entry117(i)
			if i<30:return ENEMY_DESC[i]
			if i<40:return BOSS_DESC[i-30]
			if i==40:return "Мимик маскируется под сундук. При попытке открыть его оживает и атакует."
			return ELITE_DESC[i-41]
		4:return rescue_text(i)
	return ""
func _asset(i:int)->String:
	match tab:
		0:return ("weapon_%d"%MetaData.ITEM_ID[i]) if i<4 else ("relic_%d"%MetaData.ITEM_ID[i])
		1:return "weapon_%d"%i
		2:return "relic_%d"%i
		3:
			i=_mythos_entry117(i)
			if i<30:return "enemy_%d_%d"%[i/3,i%3]
			if i<40:return "boss_%d_phase1"%(i-30)
			if i==40 and meta.mimic_biome()>=0:return "World110/mimic_%d"%meta.mimic_biome()
			return ""
		4:return rescue_asset(i)
	return ""
func _type_label(i:int)->String:
	match tab:
		0:return "Оружие" if i<4 else "Реликвия"
		1:return "Оружие"
		2:return "Реликвия"
		3:
			i=_mythos_entry117(i)
			if i<30:return str(game.BIOMES[i/3])
			if i<40:return "Хранитель • "+str(game.BIOMES[i-30])
			return "Особый противник"
		4:return "Спасённый странник"
	return ""
func _text(s:String,x:float,y:float,size:int,c:Color=MetaTheme.INK,width:float=0.,center:bool=false):
	var font=game.font
	while width>0. and size>8 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:size-=1
	if center:x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	game.label(s,x,y,size,c)
func _wrapped(s:String,x:float,y:float,w:float,max_lines:int,size:int=10,c:Color=MetaTheme.INK)->float:
	var line="";var lines=0
	for word in s.split(" ",false):
		var candidate=word if line.is_empty() else line+" "+word
		if not line.is_empty() and game.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
			_text(line,x,y,size,c,w);y+=size+3;lines+=1;line=word
			if lines>=max_lines:return y
		else:line=candidate
	if not line.is_empty() and lines<max_lines:_text(line,x,y,size,c,w);y+=size+3
	return y
func _button(r:Rect2,s:String,active:bool=false):
	var hovered=not input.using_pad() and r.has_point(game.get_local_mouse_position())
	MetaTheme.panel(game,r,Color.WHITE,1 if active or hovered else 2)
	_text(s,r.get_center().x,r.position.y+r.size.y*.66,10,MetaTheme.INK,r.size.x-10,true)
func _glyph(p:Vector2,kind:int,c:Color):
	# A compact engraved fallback for old relics that previously had no
	# individual item PNG, and for unknown entries. This is not a fake sprite.
	var q=p.round()
	for v in [Vector2(-6,0),Vector2(0,-6),Vector2(6,0),Vector2(0,6)]:
		game.draw_rect(Rect2(q+v-Vector2.ONE,Vector2(3,3)),Color(c,.7))
	var poly=PackedVector2Array([q+Vector2(-10,0),q+Vector2(0,-10),q+Vector2(10,0),q+Vector2(0,10),q+Vector2(-10,0)])
	game.draw_polyline(poly,Color(c,.52),1,false)
	if kind<0:_text("?",q.x,q.y+4,12,c,20,true)
	else:
		var s=kind%5
		if s==0:
			game.draw_rect(Rect2(q-Vector2(2,5),Vector2(4,10)),c)
			game.draw_rect(Rect2(q-Vector2(5,2),Vector2(10,4)),c)
		elif s==1:
			game.draw_line(q-Vector2(5,5),q+Vector2(5,5),c,2)
			game.draw_line(q+Vector2(5,-5),q+Vector2(-5,5),c,2)
		elif s==2:
			game.draw_rect(Rect2(q-Vector2(4,4),Vector2(8,8)),c,false,1)
			game.draw_rect(Rect2(q-Vector2(2,2),Vector2(4,4)),c)
		elif s==3:
			game.draw_polyline(PackedVector2Array([q+Vector2(-5,5),q+Vector2(-2,-4),q+Vector2(2,1),q+Vector2(5,-5)]),c,2)
		else:
			game.draw_line(q+Vector2(0,-6),q+Vector2(0,6),c,2)
			game.draw_line(q+Vector2(-5,-1),q+Vector2(5,-1),c,2)
func _icon(i:int,r:Rect2,large:bool=false):
	var reveal=tab==0 or known(i)
	if not reveal:_glyph(r.get_center(),-1,MetaTheme.MUTED.darkened(.25));return
	var id=_asset(i)
	var tex:Texture2D=game.art.asset(id) if not id.is_empty() else null
	var col=Color.WHITE if known(i) else Color(.66,.62,.56,.58)
	if tex==null:_glyph(r.get_center(),i,MetaTheme.GOLD if known(i) else MetaTheme.MUTED);return
	var first_mimic=tab==3 and _mythos_entry117(i)==40 and tex.get_width()==768 and tex.get_height()==64
	var wh=Vector2(64,64) if first_mimic else tex.get_size()
	if wh.x<=0. or wh.y<=0.:return
	var factor=minf(r.size.x/wh.x,r.size.y/wh.y)
	# Exact integer upscaling for small native sprite art. Larger boss art
	# is fitted into a static archive thumbnail, nearest on the native canvas.
	if factor>=1.:factor=floorf(minf(2. if large else 1.,factor))
	var fit=(wh*factor).round()
	var dest=Rect2((r.get_center()-fit*.5).round(),fit)
	if first_mimic:game.draw_texture_rect_region(tex,dest,Rect2(0,0,64,64),col,false,true)
	else:game.draw_texture_rect(tex,dest,false,col)
func _status(i:int)->String:
	if tab==0:
		var stat=meta.progress(i)
		return "Открыто" if known(i) else "%d / %d"%[mini(int(stat["current"]),int(stat["need"])),int(stat["need"])]
	return "Записано" if known(i) else "Не встречено"
func _draw_details():
	if count()<=0:
		_text("Пока нет спасённых",DETAIL.get_center().x,165,14,MetaTheme.GOLD,204,true)
		_wrapped("Найдите и освободите странников в подземелье. Только реальные спасения появятся в летописи.",DETAIL.position.x+13,190,200,5,11,MetaTheme.MUTED)
		return
	var i=selection;var on=known(i)
	var title=_name(i)
	_text(title,DETAIL.get_center().x,122,13,MetaTheme.GOLD if on or tab==0 else MetaTheme.MUTED,208,true)
	_text(_type_label(i) if on or tab==0 else "Не открыто",DETAIL.get_center().x,134,9,MetaTheme.MUTED,209,true)
	MetaTheme.rule(game,Vector2(394,139),Vector2(596,139),MetaTheme.GOLD)
	_icon(i,Rect2(399,145,192,78),true)
	MetaTheme.rule(game,Vector2(394,226),Vector2(596,226),MetaTheme.GOLD)
	if tab==0:
		var stat=meta.progress(i)
		var message=meta.requirement(i)+" • %d / %d"%[mini(int(stat["current"]),int(stat["need"])),int(stat["need"])]
		_text(message,DETAIL.get_center().x,240,10,MetaTheme.JADE if on else MetaTheme.GOLD,204,true)
		MetaTheme.bar(game,Vector2(400,245),190,4,float(stat["current"])/maxf(1.,float(stat["need"])),MetaTheme.JADE if on else MetaTheme.GOLD)
		_wrapped(_description(i),394,261,202,3,10,MetaTheme.INK)
		_text("В пуле следующего похода" if on else "Откройте выполнением условия",DETAIL.get_center().x,303,9,MetaTheme.JADE if on else MetaTheme.MUTED,205,true)
	elif on:
		_wrapped(_description(i),394,241,202,4,10,MetaTheme.INK)
		if tab==3 and i>=18 and i<24 and meta.flawless_boss(_mythos_entry117(i)-30):
			_text("Побеждён без урона",DETAIL.get_center().x,303,10,MetaTheme.JADE,205,true)
		else:_text("Реальная находка в походе",DETAIL.get_center().x,303,9,MetaTheme.JADE,205,true)
	else:
		_wrapped("Впервые встретите или подберёте этот объект в походе, и запись откроется.",394,243,202,4,10,MetaTheme.MUTED)
func draw():
	MetaTheme.shade(game,.70)
	MetaTheme.panel(game,Rect2(18,16,604,328))
	_text("ЛЕТОПИСЬ ПРИЮТА",320,35,18,MetaTheme.GOLD,566,true)
	_text("Открытия из настоящих походов • новые предметы не дают постоянных бонусов",320,49,10,MetaTheme.MUTED,568,true)
	for j in range(TABS.size()):_button(_tab_rect(j),TABS[j],j==tab)
	var cnt=count();var found=0
	for j in range(cnt):
		if known(j):found+=1
	var header="Открыто %d из %d"%[found,cnt] if tab==0 else "Записано %d из %d"%[found,cnt]
	if tab==0:header+="  •  хранители %d / 6"%meta.active_boss_count117()
	if tab==3:header+="  •  без урона %d"%meta.value("campaign_flawless_bosses")
	if tab==4:header+="  •  спасено %d"%(meta.value("campaign_rescues")+meta.value("rush_rescues"))
	_text(header,ROW_X,97,10,MetaTheme.GOLD,ROW_W)
	MetaTheme.panel(game,DETAIL,Color.WHITE,0)
	if cnt<=0:
		_text("Нет записей",ROW_X+ROW_W*.5,171,13,MetaTheme.MUTED,ROW_W-10,true)
	else:
		selection=clampi(selection,0,cnt-1)
		scroll=clampi(scroll,0,maxi(0,cnt-VISIBLE))
		for j in range(mini(VISIBLE,cnt-scroll)):
			var i=scroll+j;var r=_row_rect(j);var on=known(i);var active=i==selection
			MetaTheme.panel(game,r,Color.WHITE,1 if active else 5,.88 if active else .76)
			_icon(i,Rect2(r.position+Vector2(6,2),Vector2(33,25)))
			_text("%02d • "%(i+1)+_name(i),r.position.x+44,r.position.y+13,11,MetaTheme.INK if on or tab==0 else MetaTheme.MUTED,ROW_W-132)
			_text(_type_label(i) if tab==0 or on else "Запись появится после находки",r.position.x+44,r.position.y+24,8,MetaTheme.MUTED,ROW_W-53)
			_text(_status(i),r.end.x-47,r.position.y+13,10,MetaTheme.JADE if on else MetaTheme.GOLD if tab==0 else MetaTheme.MUTED,84,true)
	_draw_details()
	_button(PREV,"◀");_button(NEXT,"▶")
	if cnt>0:_text("%d–%d / %d"%[scroll+1,mini(cnt,scroll+VISIBLE),cnt],201,304,10,MetaTheme.MUTED,230,true)
	_button(BACK,"Закрыть ["+input.hint("back")+"]")
	_text(input.hint("navigate")+" — вкладки / список",104,330,8,MetaTheme.MUTED,188,true)
	_text("С 0.11.0",548,330,8,MetaTheme.MUTED,106,true)



