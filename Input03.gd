extends RefCounted
# Game-facing input, independent of Godot project InputMap and of controller brand.
# Godot's SDL/XInput mapping normalises the standard Xbox, DualShock, DualSense
# and generic controller layout. The current connected device wins on real activity.
var game
var bindings122=preload("res://Bindings122.gd").new()
var pad_bindings1225=preload("res://PadBindings1225.gd").new()
const PadGlyphs=preload("res://PadGlyphs1225.gd")
var known_pads1225=PackedInt32Array()
var down1225:Dictionary={}
var nav_axis1225:Dictionary={}
var pad_event_code1225:int=0
var pad_pressed1225:bool=false
var pad_released1225:bool=false
var mode: String = "keyboard"
var active_device: int = -1
var deadzone: float = 0.18
var aim_assist: bool = false
var pad_aim: Vector2 = Vector2.RIGHT
var crosshair: Vector2 = Vector2(365,188)
var reload_pending: bool = false
var suppress_actions: bool = false
var had_connected_pad: bool = false

func _init(host):
	game=host
	known_pads1225=connected_devices1225()
	if not known_pads1225.is_empty():
		active_device=known_pads1225[0];mode="gamepad";had_connected_pad=true

# Wrappers are also used by deterministic simulated-input tests.
func connected_devices1225()->PackedInt32Array:return Input.get_connected_joypads()
func device_name1225(id:int)->String:return Input.get_joy_name(id)
func device_guid1225(id:int)->String:return Input.get_joy_guid(id)
func device_info1225(id:int)->Dictionary:return Input.get_joy_info(id)
func axis1225(device:int,axis:int)->float:return Input.get_joy_axis(device,axis)
static func identify_pad1225(name:String,guid:String,info:Dictionary)->String:
	var n=(name+" "+str(info.get("raw_name",""))).to_lower()
	var g=guid.to_lower()
	var vid=int(info.get("vendor_id",0));var pid=int(info.get("product_id",0))
	if "dualsense" in n or "ps5" in n or (vid==0x054c and pid in [0x0ce6,0x0df2,0x0e5f]) or "4c050000e60c" in g or "4c050000f20d" in g:return "ps5"
	if "dualshock" in n or "ps4" in n or "playstation" in n or "sony" in n or vid==0x054c or "4c050000" in g:return "ps4"
	if "xbox" in n or "xinput" in n or vid==0x045e or "5e040000" in g or info.has("xinput_index"):return "xbox"
	return "generic"
func family_of1225(id:int)->String:
	if id<0:return "xbox"
	return identify_pad1225(device_name1225(id),device_guid1225(id),device_info1225(id))
func pad_connected1225()->bool:return not connected_devices1225().is_empty()
func pad_family1225()->String:
	var pads=connected_devices1225()
	if pads.has(active_device):return family_of1225(active_device)
	if not pads.is_empty():return family_of1225(pads[0])
	# A synthetic or just-arriving event may report before the backend list updates.
	return family_of1225(active_device)
func poll_connection1225():
	var pads=connected_devices1225()
	var lost=active_device>=0 and known_pads1225.has(active_device) and not pads.has(active_device)
	if lost:
		var was_pad=using_pad()
		mode="keyboard";active_device=-1;had_connected_pad=false
		down1225.clear();nav_axis1225.clear();suppress_until_release()
		if was_pad and game!=null and not game.menu:game.paused=true
	for id in pads:
		if not known_pads1225.has(id):
			if not lost and (mode!="gamepad" or not pads.has(active_device)):
				active_device=id;mode="gamepad";had_connected_pad=true;suppress_until_release()
			break
	if not pads.has(active_device) and not pads.is_empty():active_device=pads[0]
	if pads.is_empty() and not known_pads1225.is_empty():
		active_device=-1;mode="keyboard";had_connected_pad=false
	known_pads1225=pads
func _activity1225(device:int):
	if mode!="gamepad" or active_device!=device:
		down1225.clear();nav_axis1225.clear()
	mode="gamepad";active_device=device
	had_connected_pad=connected_devices1225().has(device)
func button_code_held1225(device:int,c:int)->bool:
	if device<0:return false
	if c==-1:return axis1225(device,JOY_AXIS_TRIGGER_LEFT)>.55
	if c==-2:return axis1225(device,JOY_AXIS_TRIGGER_RIGHT)>.55
	return c>0 and _button(device,c-1)
func action_held1225(action:String,device:int)->bool:
	return button_code_held1225(device,pad_bindings1225.value(action,family_of1225(device)))
func pad_held1225(device:int)->bool:
	for action in pad_bindings1225.ACTIONS:
		if action_held1225(action,device):return true
	return false
func aim_stick1225(device:int)->Vector2:
	if pad_bindings1225.swap_sticks(family_of1225(device)):return _stick(device,JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	return _stick(device,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
func move_stick1225(device:int)->Vector2:
	if pad_bindings1225.swap_sticks(family_of1225(device)):return _stick(device,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	return _stick(device,JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
func _nav_stick1225(event:InputEventJoypadMotion)->String:
	# Left stick and D-pad always navigate menus regardless of game bindings.
	if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return ""
	var k=Vector2i(event.device,event.axis)
	if absf(event.axis_value)<.35:nav_axis1225.erase(k)
	elif absf(event.axis_value)>.62 and not nav_axis1225.has(k):
		nav_axis1225[k]=true
		if event.axis==JOY_AXIS_LEFT_X:return "left" if event.axis_value<0 else "right"
		return "up" if event.axis_value<0 else "down"
	return ""
func _pad_edge1225(event:InputEvent)->int:
	pad_pressed1225=false;pad_released1225=false;pad_event_code1225=0
	var c:int=0;var press:bool=false
	if event is InputEventJoypadButton:
		c=event.button_index+1;press=event.pressed
	elif event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_TRIGGER_LEFT:c=-1
		elif event.axis==JOY_AXIS_TRIGGER_RIGHT:c=-2
		else:return 0
		if event.axis_value>=.6:press=true
		elif event.axis_value>.35:return 0
	if c==0:return 0
	var k=Vector2i(event.device,c)
	if press:
		if down1225.has(k):return 0
		_activity1225(event.device);down1225[k]=true;pad_pressed1225=true
	else:
		if not down1225.has(k):return 0
		down1225.erase(k);pad_released1225=true
	pad_event_code1225=c
	return c

static func radial_axis(value: Vector2, zone: float) -> Vector2:
	var z=clampf(zone,0.05,0.70)
	var length=value.length()
	if length<=z:return Vector2.ZERO
	return value.normalized()*clampf((length-z)/(1.0-z),0.0,1.0)

static func smooth_aim(previous:Vector2,target:Vector2,dt:float)->Vector2:
	if target.length_squared()<1e-6:return previous
	if previous.length_squared()<1e-6:return target.normalized()
	# Interpolate the angle, not a repeatedly normalised vector. The latter
	# cannot ever turn by exactly 180 degrees at normal frame rates.
	return Vector2.from_angle(lerp_angle(previous.angle(),target.angle(),1.0-exp(-maxf(0.0,dt)*26.0)))

func reset_run():
	pad_aim=Vector2.RIGHT
	reload_pending=false
	suppress_actions=true

func suppress_until_release():
	down1225.clear();nav_axis1225.clear()
	reload_pending=false
	suppress_actions=true

func request_reload():
	reload_pending=true

func using_pad() -> bool:
	return mode=="gamepad"

func controller_family()->String:
	return pad_family1225() if using_pad() else "keyboard"
func controller_name()->String:
	if not pad_connected1225():return "Клавиатура и мышь"
	return str({"ps4":"DualShock 4","ps5":"DualSense","xbox":"Xbox","generic":"Геймпад"}.get(pad_family1225(),"Геймпад"))
func hint(action:String)->String:
	var family=pad_family1225() if pad_connected1225() else "keyboard"
	if action in ["lobby_map","lobby_inventory"]:
		if family=="keyboard":return bindings122.display("map" if action=="lobby_map" else "inventory")
		if action=="lobby_inventory":return PadGlyphs.token(family,"l3")
		return PadGlyphs.token(family,"touchpad" if family in ["ps4","ps5"] else "back")
	if family=="keyboard":
		var actual=bindings122.hint(action)
		if actual!="":return actual
		var keys={"journal":"J","confirm":"Enter","back":"Esc","pause":"Esc","map":"M","settings":"F1","move":"WASD","aim":"мышь","fire":"ЛКМ","dash":"Пробел","skill":"F","interact0":"E","interact1":"Q","interact2":"X","switch":"1/2 / колесо","reload":"R","inventory":"Tab","navigate":"↑ ↓ ← →"}
		return str(keys.get(action,action))
	if action=="confirm":return PadGlyphs.token(family,"a")
	if action=="back":return PadGlyphs.token(family,"b")
	if action=="settings":return PadGlyphs.token(family,"start")
	if action=="navigate":return PadGlyphs.token(family,"dpad")
	if action in ["up","down","left","right"]:return PadGlyphs.token(family,"dpad_"+action)
	if action=="ultimate":
		return pad_bindings1225.display(action,family)+(" удерж." if pad_bindings1225.shared_skill(family) else "")
	if action=="skill" and pad_bindings1225.shared_skill(family):return pad_bindings1225.display(action,family)
	if action in pad_bindings1225.ACTIONS or action in ["move","aim"]:return pad_bindings1225.display(action,family)
	return action

func event_command(event: InputEvent) -> String:
	pad_pressed1225=false;pad_released1225=false;pad_event_code1225=0
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		var modal=menu_navigation122()
		if event is InputEventJoypadMotion and event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			if absf(event.axis_value)>maxf(deadzone,.30):_activity1225(event.device)
			return _nav_stick1225(event) if modal else ""
		var c=_pad_edge1225(event)
		if c==0 or not pad_pressed1225:return ""
		if modal:
			match c-1:
				JOY_BUTTON_A:return "confirm"
				JOY_BUTTON_B:return "cancel_skill"
				JOY_BUTTON_START:return "pause"
				JOY_BUTTON_DPAD_UP:return "up"
				JOY_BUTTON_DPAD_DOWN:return "down"
				JOY_BUTTON_DPAD_LEFT:return "left"
				JOY_BUTTON_DPAD_RIGHT:return "right"
			if game!=null and game.menu:
				match c-1:
					JOY_BUTTON_BACK,JOY_BUTTON_TOUCHPAD:return "map"
					JOY_BUTTON_LEFT_STICK:return "inventory"
		elif suppress_actions:return ""
		var action=pad_bindings1225.owner(c,pad_family1225())
		# Discrete menu-compatible shortcuts are only returned for relevant contexts.
		if modal and action not in ["map","inventory","pause","interact0","reload"]:return ""
		match action:
			"interact0","interact1","interact2","switch","map","inventory":return action
			"slot1":return "select_1"
			"slot2":return "select_2"
			"pause":return "pause"
			"reload":return "reload_or_retry"
		return ""
	if event is InputEventMouseMotion:
		if event.relative.length_squared()>4.0:mode="keyboard"
		return ""
	if event is InputEventMouseButton or event is InputEventKey:
		if not bindings122.pressed_event(event):return ""
		mode="keyboard"
		var c:int=bindings122.code(event)
		var modal:bool=menu_navigation122()
		# UI safety keys / left click always work in menus, independent of gameplay.
		if modal:
			match c:
				-MOUSE_BUTTON_LEFT:return "click"
				KEY_ESCAPE:return "back"
				KEY_ENTER,KEY_KP_ENTER:return "confirm"
				KEY_UP:return "up"
				KEY_DOWN:return "down"
				KEY_LEFT:return "left"
				KEY_RIGHT:return "right"
		match c:
			KEY_F1:return "settings"
			KEY_F10:return "mute"
			KEY_F11:return "fullscreen"
			KEY_BACKSPACE:return "home"
			KEY_ENTER,KEY_KP_ENTER:return "confirm"
			KEY_3:return "select_3" if modal else ""
			KEY_4:return "select_4" if modal else ""
			KEY_5:return "select_5" if modal else ""
		var action:String=bindings122.owner(c)
		match action:
			"up","down","left","right","interact0","interact1","interact2","switch","inventory","map":return action
			"pause":return "back"
			"slot1":return "select_1"
			"slot2":return "select_2"
			"reload":return "reload_or_retry"
			"dash":return "confirm" if modal and c==KEY_SPACE else ""
		if modal and c==KEY_SPACE:return "confirm"
	return ""

func menu_navigation122()->bool:
	if game==null:return false
	if game.menu or game.paused or game.expanded:return true
	if game.ui03==null:return false
	return game.ui03.settings_open or game.ui03.inventory_open or game.ui03.records_open or game.ui03.confirm_quit or game.ui03.is_terminal() or (game.ui03.has_method("archive_open110") and game.ui03.archive_open110())

func _get_device() -> int:
	var pads=connected_devices1225()
	if pads.has(active_device):return active_device
	return -1

func _button(device: int, button: int) -> bool:
	return device>=0 and Input.is_joy_button_pressed(device,button)

func _key(k: int) -> bool:
	return Input.is_physical_key_pressed(k)

func _keyboard_move() -> Vector2:
	return Vector2(float(bindings122.held("right"))-float(bindings122.held("left")),float(bindings122.held("down"))-float(bindings122.held("up"))).limit_length(1.0)

func _stick(device: int, xaxis: int, yaxis: int) -> Vector2:
	return radial_axis(Vector2(axis1225(device,xaxis),axis1225(device,yaxis)),deadzone)

func _aim_target(player: Vector2, direction: Vector2) -> Vector2:
	if not aim_assist or game.core==null:return direction
	var actors:PackedFloat32Array=game.core.actors()
	var best_score=0.86
	var best=direction
	for i in range(0,actors.size()-7,8):
		if actors[i+3]<=0.0:continue
		var delta=Vector2(actors[i],actors[i+1])-player
		if delta.length_squared()<1.0 or delta.length_squared()>38025.0:continue
		var candidate=delta.normalized()
		var alignment=direction.dot(candidate)
		var score=alignment-delta.length()/2000.0
		if score>best_score:
			best=candidate;best_score=score
	return direction.lerp(best,0.28).normalized()

func nearest_hostile1225(player:Vector2)->Vector2:
	if game==null or game.menu or game.core==null:return Vector2.ZERO
	if game.ui03==null or not game.ui03.can_simulate() or game.ui03.in_corridor():return Vector2.ZERO
	var actors:PackedFloat32Array=game.core.actors()
	var closest=Vector2.ZERO
	var best=INF
	# Native live hostile actor packet: [x,y,kind,hp,max,...]. Other rooms,
	# pickups and friendly lobby actors are not exported by actors().
	for i in range(0,actors.size()-7,8):
		if actors[i+3]<=0.0:continue
		var delta=Vector2(actors[i],actors[i+1])-player
		var dist=delta.length_squared()
		if dist>0.0001 and dist<best:
			best=dist;closest=delta
	return closest

func sample(dt: float, player: Vector2, mouse: Vector2) -> Dictionary:
	var device=_get_device()
	var move=_keyboard_move()
	var aim=(mouse-player).normalized()
	var fire=bindings122.held("fire")
	var dash=bindings122.held("dash")
	var skill=bindings122.held("skill")
	var reload=reload_pending
	reload_pending=false
	if device>=0 and using_pad():
		had_connected_pad=true
		var family=family_of1225(device)
		move=move_stick1225(device)
		var right=aim_stick1225(device)
		var locked=Vector2.ZERO
		if pad_bindings1225.autoaim_enabled(family):locked=nearest_hostile1225(player)
		if locked.length_squared()>0.0:
			pad_aim=locked.normalized()
		elif right.length_squared()>0.0:
			var target=_aim_target(player,right.normalized())
			pad_aim=smooth_aim(pad_aim,target,dt)
		aim=pad_aim
		fire=action_held1225("fire",device)
		dash=action_held1225("dash",device)
		skill=action_held1225("skill",device)
		crosshair=player+locked if locked.length_squared()>0.0 else (player+aim*48.0).clamp(Vector2(24,38),Vector2(616,326))
	else:
		if aim.length_squared()<1e-6:aim=pad_aim
		else:pad_aim=aim
		crosshair=mouse
	if suppress_actions:
		var held=(pad_held1225(device) if using_pad() and device>=0 else (fire or dash or skill or bindings122.held("reload") or bindings122.held("ultimate")))
		if not held:suppress_actions=false
		fire=false;dash=false;skill=false;reload=false
	return {"move":move,"aim":aim,"fire":fire,"dash":dash,"skill":skill,"reload":reload,"crosshair":crosshair}
