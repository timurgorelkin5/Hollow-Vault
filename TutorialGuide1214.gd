extends RefCounted
## Compact real native training tasks. No guessed completion, no fake progress.
const GuideTheme1214=preload("res://UITheme101.gd")
const NAMES=["Движение и прицел","Кувырок и перезарядка","Оружие и заряд","Ближний бой","Навык и ультимейт","Подбор ресурсов","Сундук","Магазин","Комнаты и карта","Мини-босс","Босс и портал"]
const INK=Color("#eee3cd")
const GOLD=Color("#dfbc7d")
const MUTED=Color("#aaa193")
const JADE=Color("#b7d9a8")
const RED=Color("#d78b86")

var game
var data=PackedInt32Array()
func _init(host):game=host
func reset():data=PackedInt32Array()
func update():
	if game.core!=null and game.core.has_method("tutorial_data1214"):
		data=game.core.tutorial_data1214()
	else:data=PackedInt32Array()
func valid()->bool:return data.size()>=7 and data[0]>0
func stage()->int:return clampi(int(data[1]),0,NAMES.size()-1) if valid() else 0
func checked(bit:int)->bool:return valid() and (int(data[2])&bit)!=0
func completed()->bool:return valid() and data[4]>0
func finished()->bool:return valid() and data[6]>0
func dead()->bool:return game.state.size()>20 and game.state[20]>0.
func hint(action:String)->String:return game.input03.hint(action)
func tasks()->Array:
	match stage():
		0:return [[1,"Двигайтесь: "+hint("move")],[2,"Прицел "+hint("aim")+" · Атака "+hint("fire")]]
		1:return [[1,"Кувырок от атаки: "+hint("dash")],[2,"Выстрел → перезарядка: "+hint("reload")]]
		2:
			var out=[[1,"Смените оружие: "+hint("switch")],[2,"Удержите и отпустите: "+hint("fire")]]
			if valid() and (int(data[3])&4)!=0:out.append([4,"Подберите оружие: "+hint("interact0")])
			return out
		3:return [[1,"Три последовательных удара: "+hint("fire")],[2,"Обычное оружие: блок пули"],[4,"Редкое оружие: отражение пули"]]
		4:return [[1,"Используйте навык: "+hint("skill")],[2,"Примените ультимейт: "+hint("ultimate")]]
		5:return [[1,"Подберите золото рядом"],[2,"Подберите кристалл маны"],[4,"Подберите лечение"]]
		6:return [[1,"Подойдите и откройте: "+hint("interact0")]]
		7:return [[1,"Выберите товар: "+(hint("interact0") if game.input03.pad_connected1225() else hint("skill"))]]
		8:return [[1,"Войдите в соседний зал"],[2,"Зачистите все волны"],[4,"Откройте карту: "+hint("map")]]
		9:return [[1,"Победите мини-босса"]]
		10:return [[1,"Победите босса в двух фазах"],[2,"Пройдите через портал: "+hint("interact0")]]
	return []
func detail()->String:
	match stage():
		0:return "Прицел направляет атаки, а не движение."
		1:return "Кувырок защищает на короткое время."
		2:return "Заряд имеет предел. Второй слот независим."
		3:return "Смените редкость: "+hint("switch")+"."
		4:
			return ["Кайн: клинок и шквал ударов.","Сера: критический залп.","Вейл: стазис и магия.","Бран: барьер и мощный удар.","Рен: теневой рывок."][clampi(game.hero,0,4)]
		5:return "Ресурсы магнитятся на близком расстоянии."
		6:return "Сундукам не нужны ключи."
		7:return "Рядом видны урон, темп и редкость."
		8:return "На карте только уже изведанные комнаты."
		9:return "Руны предупреждают об атаке."
		10:return "Портал откроется после победы."
	return ""
func _fit(text:String,x:float,y:float,size:int,c:Color,width:float):
	var s=size
	while s>7 and game.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x>width:s-=1
	game.label(text,x,y,s,c)

func draw():
	update()
	if not valid():return
	# Screen-space gutters outside the 560 x 315 play viewport.
	game.draw_set_transform(-game.position/game.scale,0.,Vector2.ONE/game.scale)
	var bg=Color("#100f16")
	game.draw_rect(Rect2(0,0,40,315),bg)
	game.draw_rect(Rect2(600,0,40,315),bg)
	game.draw_rect(Rect2(0,315,640,45),bg)
	game.draw_rect(Rect2(0,315,640,1),GOLD.darkened(.5))
	_fit("ОБУЧЕНИЕ   %02d / 11"%(stage()+1),12,329,9,GOLD,148)
	_fit(NAMES[stage()],12,344,11,INK,151)
	for i in range(11):
		game.draw_rect(Rect2(12+13*i,351,10,2),JADE if i<stage() else GOLD if i==stage() else Color("#4b4447"))
	game.draw_rect(Rect2(165,322,1,32),GOLD.darkened(.65))
	if finished() or dead():
		_fit("Обучение завершено · Возвращаемся в лобби" if finished() else "Новая попытка…",182,342,12,JADE if finished() else RED,447)
	else:
		var rows=tasks()
		for i in range(rows.size()):
			var ok=checked(int(rows[i][0]))
			var x=179.+225.*(i%2)
			var y=332.+16.*floori(i/2.)
			var color=JADE if ok else INK
			game.draw_rect(Rect2(x,y-7,7,7),JADE if ok else GOLD.darkened(.25),ok)
			_fit(str(rows[i][1]),x+11,y,10,color,210)
		_fit("Выполнено" if completed() else detail(),404 if rows.size()>2 else 179,348,9,JADE if completed() else MUTED,223 if rows.size()>2 else 445)
	game.camera110.begin_hud()


