extends "res://UI05.gd"
const Ult07=preload("res://Ultimate07.gd")
const HOLD_DEFAULT07=0.42
const HOLD_MIN07=0.30
const HOLD_MAX07=0.65
const SETTINGS_COUNT07=9
var hold_seconds07:float=HOLD_DEFAULT07
var ultimate_notice07:String=""
var ultimate_notice_age07:float=0.0

func _init(host,controls):
	super(host,controls)
	# Test flag is additive: old UI's QA flags stay supported.
	if "--qa-ui07" in OS.get_cmdline_user_args():persist_enabled=false
	apply_settings()

func load_settings():
	super.load_settings()
	var cfg=ConfigFile.new()
	if cfg.load(SETTINGS_PATH)==OK:
		var loaded=float(cfg.get_value("controls","ultimate_hold",HOLD_DEFAULT07))
		hold_seconds07=clampf(loaded,HOLD_MIN07,HOLD_MAX07) if is_finite(loaded) else HOLD_DEFAULT07

func save_settings():
	if not persist_enabled:return
	var cfg=ConfigFile.new()
	# Keep legacy settings and future/foreign sections intact.
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio","volume",volume);cfg.set_value("audio","muted",muted)
	cfg.set_value("display","fullscreen",fullscreen);cfg.set_value("display","vsync",vsync_enabled)
	cfg.set_value("controls","deadzone",deadzone);cfg.set_value("controls","aim_assist",aim_assist)
	cfg.set_value("controls","ultimate_hold",hold_seconds07)
	cfg.set_value("interface","minimap",show_minimap);cfg.set_value("interface","hints",show_hints)
	if cfg.save(SETTINGS_PATH)!=OK:push_warning("Hollow Vault: settings not saved")

func apply_settings():
	super.apply_settings()
	input.hold_seconds07=hold_seconds07

func change_setting(index:int,delta:int=1):
	if index!=8:
		super.change_setting(index,delta)
		return
	hold_seconds07=clampf(roundf((hold_seconds07+0.05*delta)*100.0)/100.0,HOLD_MIN07,HOLD_MAX07)
	apply_settings();save_settings()

func _setting_label(i:int)->String:
	return "Удержание для ульты" if i==8 else super._setting_label(i)

func _setting_value(i:int)->String:
	return "%.2f с"%hold_seconds07 if i==8 else super._setting_value(i)

func _settings_input(cmd:String)->bool:
	if _back_command(cmd) or cmd=="settings":close_settings();return true
	if cmd=="up":settings_selection=posmod(settings_selection-1,SETTINGS_COUNT07)
	elif cmd=="down":settings_selection=posmod(settings_selection+1,SETTINGS_COUNT07)
	elif cmd=="left":change_setting(settings_selection,-1)
	elif cmd=="right" or cmd=="confirm":change_setting(settings_selection,1)
	elif cmd=="click":
		for i in range(SETTINGS_COUNT07):
			var r=Rect2(102,61+i*26,436,23)
			if _hit(r):
				settings_selection=i
				change_setting(i,-1 if _mouse().x<420 and i in [0,4,8] else 1);return true
		if _hit(Rect2(225,306,190,27)):close_settings()
	return true

func draw_settings():
	_shade();_panel(Rect2(84,17,472,326),BG)
	_title("НАСТРОЙКИ","Звук  /  экран  /  управление")
	for i in range(SETTINGS_COUNT07):
		var r=Rect2(102,61+i*26,436,23)
		Theme101.panel(game,r,Color.WHITE,1 if settings_selection==i else 0)
		_text(_setting_label(i),r.position.x+9,r.position.y+15,10,INK,230)
		_text("‹",372,r.position.y+15,13,JADE,20,true)
		_text(_setting_value(i),449,r.position.y+15,11,GOLD,125,true)
		_text("›",523,r.position.y+15,13,JADE,20,true)
	_text(input.hint("skill")+" — навык; "+input.hint("ultimate")+" — ульта",320,302,9,MUTED,420,true)
	_button(Rect2(225,306,190,27),"Назад   ["+input.hint("back")+"]")
	_text(input.controller_name(),96,339,8,MUTED,118)

func reset_run():
	super.reset_run()
	ultimate_notice07="";ultimate_notice_age07=0.0
	stats["ultimates"]=0

func observe(dt:float):
	super.observe(dt)
	ultimate_notice_age07=maxf(0.0,ultimate_notice_age07-clampf(dt,0.0,0.1))

func ultimate_data07()->PackedFloat32Array:
	if game.core!=null and game.core.has_method("ultimate_data"):
		var data:PackedFloat32Array=game.core.ultimate_data()
		if data.size()>=12:return data
	return PackedFloat32Array()

func try_ultimate07(aim:Vector2)->bool:
	if not can_simulate() or in_corridor():return false
	if game.hub05!=null and (game.hub05.loading or game.hub05.arrival>0.0):return false
	if game.core==null or not game.core.has_method("activate_ultimate"):return false
	var ud=ultimate_data07()
	if ud.size()<12:return false
	if bool(game.core.activate_ultimate(aim)):
		stats["ultimates"]=int(stats.get("ultimates",0))+1
		ultimate_notice07="";ultimate_notice_age07=0.0
		return true
	ultimate_notice07="Уже действует" if ud[5]>0.0 else ("Нужен заряд" if ud[0]+0.001<ud[1] else "Только в бою")
	ultimate_notice_age07=1.15
	return false

func draw_ultimate07():
	# Reserved bottom UI lane: the left panel is skill & dash, then this
	# panel begins at x526. Above y334 remains completely free gameplay.
	if game.menu or not state_ready():return
	var ud=ultimate_data07()
	if ud.size()<12:return
	var active:bool=ud[5]>0.0
	var charge=clampf(ud[0]/maxf(ud[1],1.0),0.0,1.0)
	var ready=not active and ud[0]+0.0001>=ud[1]
	var c:Color=Ult07.COLORS[clampi(int(ud[4]),0,4)]
	var combat=not in_corridor() and game.state[13]<=0.0
	var r=Rect2(525,334,112,23)
	Theme101.dark_panel122(game,r,1 if active or (ready and combat) else 0)
	var bars122=Theme101.Bars122
	var kind122:int=bars122.ULTIMATE+clampi(int(ud[4]),0,4)
	var title="УЛЬТА  %d%%"%floori(charge*100.0)
	if active:title="УЛЬТА  %.1f с"%maxf(0.0,ud[2])
	elif ready:title="УЛЬТА  •  ГОТОВО"
	preload("res://StatusSkill1212.gd").ability(game,Vector2(528,337),int(ud[4]),true,false,1. if active or ready else .7)
	_text(title,589,342,8,INK if active or ready else MUTED,88,true)
	var ratio=clampf(ud[2]/maxf(ud[3],0.001),0.0,1.0) if active else charge
	bars122.draw(game,Vector2(544,344),89,5,ratio,kind122)
	# Hold uses its own exact 1px marker, never replaces actual charge.
	var held:float=input.hold_progress07()
	if held>0.0:bars122.strip(game,Vector2(544,356),89,1,held,kind122)
	var hint=input.hint("ultimate")
	if active:hint=Ult07.NAMES[clampi(int(ud[4]),0,4)]
	elif ultimate_notice_age07>0.0:hint=ultimate_notice07
	elif ready and not combat:hint="В следующем бою"
	elif ready:hint=hint+" — пуск"
	else:hint=hint+" — ульта"
	_text(hint,589,355,8,c if active or ready else MUTED,89,true)

func draw_result():
	super.draw_result()
	# Just extend the existing skill statistic in its own row; all earlier
	# metrics, buttons and records keep their original layout.
	Theme101.panel(game,Rect2(330,204,217,20),Color.WHITE,5)
	_summary_line("Навыки / ульты",_num(stats.get("skills",0))+" / "+_num(stats.get("ultimates",0)),333,216)
