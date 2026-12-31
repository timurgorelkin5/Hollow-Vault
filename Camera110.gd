extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
# Camera110: world-only projection. Physics remains native 640x360;
# one exact affine inverse cancels world zoom for the fixed-size HUD.
const MAX_TRANSLATION:float=260.0
const WORLD_ZOOM122:float=1.20
const VIEW_CENTER121=Vector2(320,180)
const LOOK_GAIN121:float=.16
const PLAYER_CENTER_GAIN121:float=.25
const Recoil122=preload("res://ShotRecoil122.gd")
# Camera impulse only: old authored hand/body recoil and native movement
# remain exactly as before. Class mass gives heavy weapons a real punch.
# Vector2 is peak impulse budget (logical pixels), release duration (seconds).
const GUN_SHAKE128={
	1:Vector2(3.8,.145),2:Vector2(6.6,.19),5:Vector2(3.6,.16),
	6:Vector2(8.0,.22),7:Vector2(18.0,.30),8:Vector2(4.8,.18),
	9:Vector2(23.0,.34),10:Vector2(9.5,.23),11:Vector2(6.2,.19),
	12:Vector2(12.5,.27),14:Vector2(8.0,.22),15:Vector2(27.0,.37),
	17:Vector2(5.4,.19),19:Vector2(20.0,.33),20:Vector2(7.3,.19),
}
const SLAM_KINDS=[4,9,10,11,15,20,26,28,30,33,35,39,44,46,48,50,53,54,56,59,62,64]
var game:Node2D
var origin=Vector2.ZERO
var offset=Vector2.ZERO
var zoom122:float=1.0
var look=Vector2.ZERO
var look_velocity124=Vector2.ZERO
var pulse=Vector2.ZERO
var pulse_age:float=1.0
var pulse_len:float=.15
var settle:float=0.0
var hit_edge:float=0.0
var hit_edge_arm:bool=false
var slam_lock:float=0.0
var active:bool=false
var look_enabled:bool=true
var shake_level:int=2
var last_native=PackedFloat32Array()
var previous_active:Dictionary={}
var room_token=Vector4i(-1,-1,-1,-1)
var damage_events:int=0
var recoil_events:int=0
var slam_events:int=0
var last_hit_serial:int=-1
var last_shot_serial128:int=-1
var last_shot_response128:Dictionary={}
var corridor_entry_bias120=Vector2.ZERO
var corridor_target_bias122=Vector2.ZERO

func _init(host:Node2D):
	game=host
	origin=host.position

func set_preferences(allow_look:bool,level:int):
	look_enabled=allow_look
	shake_level=clampi(level,0,2)
	if not look_enabled:look_velocity124=Vector2.ZERO
	if shake_level==0:
		pulse=Vector2.ZERO
		pulse_age=1.0;settle=0.0;hit_edge=0.0
	if not look_enabled and shake_level==0:reset_motion()

func context_active()->bool:
	if game==null or game.menu or game.paused or game.expanded or game.corridor_active:return false
	if game.state.size()<40 or game.ui03==null or not game.ui03.can_simulate():return false
	if game.hub05!=null and (game.hub05.loading or game.hub05.arrival>0.0):return false
	# Follow the cursor in every playable dungeon room, including shops.
	# Modal panels, hub zoom and loading sequences still keep a fixed view.
	var kind=int(game.state[10])
	return kind>=0 and kind<=13 and game.state[20]<=0.0 and game.state[21]<=0.0

func _center_shift122()->Vector2:return VIEW_CENTER121*(1.-zoom122)

func _apply_projection122(value:Vector2):
	offset=value.round()
	if is_instance_valid(game):
		var fit:float=.875 if game.tutorial_active1214 else 1.
		game.scale=Vector2.ONE*zoom122*fit
		game.position=origin+offset*fit+Vector2(320.*(1.-fit),0.)

func _set_offset(value:Vector2):
	var pan=value.clamp(Vector2.ONE*-MAX_TRANSLATION,Vector2.ONE*MAX_TRANSLATION)
	_apply_projection122(_center_shift122()+pan)

func set_world_zoom122(value:float):
	zoom122=value
	_set_offset(look)

func _player_bias122(player:Vector2)->Vector2:
	return (VIEW_CENTER121-player)*zoom122*.60

func set_corridor_target122(arrival:Vector2):
	corridor_target_bias122=_player_bias122(arrival).clamp(Vector2.ONE*-MAX_TRANSLATION,Vector2.ONE*MAX_TRANSLATION)

func reset_motion(clear_samples:bool=true):
	active=false
	look=Vector2.ZERO;look_velocity124=Vector2.ZERO;pulse=Vector2.ZERO
	pulse_age=1.0;settle=0.0;hit_edge=0.0;slam_lock=0.0
	_set_offset(Vector2.ZERO)
	if clear_samples:
		last_native=PackedFloat32Array();previous_active.clear()

func reset_run():
	zoom122=WORLD_ZOOM122
	reset_motion()
	corridor_entry_bias120=Vector2.ZERO;corridor_target_bias122=Vector2.ZERO
	room_token=Vector4i(-1,-1,-1,-1)
	last_hit_serial=-1
	damage_events=0;recoil_events=0;slam_events=0
	last_shot_serial128=-1;last_shot_response128.clear()

func changed_room(s:PackedFloat32Array,corridor:bool,seed_value:int):
	if s.size()<40:return
	# Seed changes are reset explicitly on run entry; stable token uses exact
	# logical floor/biome/room and corridor state, including same-room exits.
	var token=Vector4i(int(s[7]),int(s[8]),int(s[9]),1 if corridor else 0)
	if token==room_token:return
	# Preserve the existing visual offset at the source threshold. When
	# backing out, restore exactly that source bias; on entry the pan ends
	# at the destination origin. No orthogonal jump or HUD displacement.
	var was_corridor=room_token.w==1
	var same_room=token.z==room_token.z and token.x==room_token.x and token.y==room_token.y
	var prior=offset-_center_shift122()
	var source_bias=corridor_entry_bias120
	var target_bias=corridor_target_bias122
	room_token=token
	reset_motion()
	if corridor and not was_corridor:
		corridor_entry_bias120=prior
		corridor_target_bias122=Vector2.ZERO
	elif was_corridor and not corridor:
		corridor_entry_bias120=Vector2.ZERO;corridor_target_bias122=Vector2.ZERO
		look=source_bias if same_room else target_bias
		_set_offset(look)
	else:
		# Fresh floor or teleport: keep the actual hero near the visible center.
		look=_player_bias122(Vector2(s[0],s[1]));_set_offset(look)
	last_native=s.duplicate()
	last_hit_serial=int(s[39])

func bridge113(value:Vector2,progress:float=.03):
	# Called at every render update, not at animation-sprite frame rate.
	# Bias fades out smoothly as both room origins pan past the screen.
	var u=preload("res://Passage113.gd").camera_ease120(progress)
	# Borrow the source and destination look bias, while translating both
	# native room origins at the same constant zoom. Exact endpoint match.
	_apply_projection122(value*zoom122+_center_shift122()+corridor_entry_bias120.lerp(corridor_target_bias122,u))

func sync_context():
	if game.menu:
		zoom122=1.;reset_motion();return
	if game.corridor_active:return
	# Opening pause/map/settings must keep the same world view, rather than
	# snapping out of zoom underneath the fixed-size interface.
	if not context_active():active=false;look_velocity124=Vector2.ZERO

func world_mouse()->Vector2:
	# Godot's inverse node/canvas/stretch transform already includes the
	# world camera translation and integer viewport letterboxing.
	return game.get_local_mouse_position()

func ui_mouse()->Vector2:
	# UI draw is inverse-translated; mouse must use the same fixed coordinates.
	return world_mouse()*zoom122+offset

func screen_to_world(p:Vector2)->Vector2:
	# p is already in logical viewport units, not desktop/window pixels.
	return (p-offset)/zoom122

func world_to_screen(p:Vector2)->Vector2:
	return p*zoom122+offset

static func look_target121(player:Vector2,screen_cursor:Vector2)->Vector2:
	# Lean toward the player enough to retain edge visibility, then follow
	# mouse position linearly (not normalized to direction or snapped inward).
	# No arena rectangle clamp. Only the finite world-camera overscan bound
	# guards accidental pointer coordinates far outside an unfocused window.
	return (VIEW_CENTER121-player)*PLAYER_CENTER_GAIN121-(screen_cursor-player)*LOOK_GAIN121

static func look_target122(player:Vector2,screen_cursor:Vector2,zoom:float=WORLD_ZOOM122)->Vector2:
	var projected_player=VIEW_CENTER121+(player-VIEW_CENTER121)*zoom
	return (VIEW_CENTER121-player)*zoom*.60-(screen_cursor-projected_player)*LOOK_GAIN121

func _smooth_look124(desired:Vector2,dt:float):
	# Analytic critically damped spring: continuous position and velocity
	# even when the pointer rapidly reverses, independent of frame rate.
	var omega=13.0
	var delta=look-desired
	var joint=look_velocity124+omega*delta
	var decay=exp(-omega*dt)
	look=desired+(delta+joint*dt)*decay
	look_velocity124=(look_velocity124-omega*joint*dt)*decay
func before_frame(dt:float):
	if game.menu:
		zoom122=1.;reset_motion();return
	if game.corridor_active:return
	if not context_active():
		active=false
		return
	active=true
	var d=clampf(dt,0.0,.08)
	if not look_enabled and shake_level==0:
		# Cursor look disabled still tracks the hero in the smaller viewport.
		_smooth_look124(_player_bias122(game.player),d)
		_set_offset(look)
		return
	var desired=_player_bias122(game.player)
	if look_enabled:
		if game.input03!=null and game.input03.using_pad():
			var device=game.input03._get_device()
			var stick=Vector2.ZERO
			if device>=0:stick=game.input03.aim_stick1225(device)
			var pivot=VIEW_CENTER121+(game.player-VIEW_CENTER121)*zoom122
			var aim_offset=stick*Vector2(320,180)
			if device>=0 and game.input03.pad_bindings1225.autoaim_enabled(game.input03.pad_family1225()):
				var locked:Vector2=game.input03.nearest_hostile1225(game.player)
				if locked.length_squared()>0.0001:aim_offset=locked*zoom122
			desired=look_target122(game.player,pivot+aim_offset,zoom122)
		else:
			# Fixed screen pointer, deliberately never clamped to arena walls.
			# Exact signed proportional aim keeps following even across void.
			desired=look_target122(game.player,ui_mouse(),zoom122)
	# Brief camera-only settling on damage: never stop/scale core time,
	# animation clocks, movement, input, weapon clocks or simulation.
	if settle<=0.0:_smooth_look124(desired,d)
	settle=maxf(0.0,settle-d)
	pulse_age+=d
	hit_edge=maxf(0.0,hit_edge-d*6.4)
	slam_lock=maxf(0.0,slam_lock-d)
	var recoil=Vector2.ZERO
	if shake_level>0 and pulse_age<pulse_len:
		recoil=Recoil122.sample(pulse,pulse_age,pulse_len)
	_set_offset(look+recoil)

func explosion113(pos:Vector2):
	if not context_active():return
	var delta=game.player-pos
	if delta.length()<180.:_kick(delta,3.8*(1.-delta.length()/220.),.23)

func _kick(dir:Vector2,amplitude:float,length:float):
	if shake_level==0:return
	var v=dir.normalized()
	if v.length_squared()<.001:v=Vector2.DOWN
	var gain=.55 if shake_level==1 else 1.0
	# Stronger reaction has priority over background slams or rapid fire;
	# never add unlimited trauma, nor continually reset a larger hit.
	var remain=1.0-clampf(pulse_age/maxf(.001,pulse_len),0.0,1.0)
	var strength=amplitude*gain
	if pulse.length()*remain>strength+.12:return
	pulse=v*strength
	pulse_len=length
	pulse_age=0.0

static func gun_response128(weapon:int,rank:int,stats:PackedFloat32Array,base:PackedFloat32Array,power:float=1.)->Vector2:
	if not GUN_SHAKE128.has(weapon) and not Catalog129.IMPULSE.has(weapon):
		# Preserve all previous melee camera values, including hammer.
		var old:Vector3=Recoil122.profile(weapon)
		return Vector2(old.x,old.y)
	var response:Vector2=GUN_SHAKE128.get(weapon,Vector2(Catalog129.IMPULSE.get(weapon,Vector3.ZERO).x,Catalog129.IMPULSE.get(weapon,Vector3.ZERO).y))
	# Actual per-trigger damage includes pellet count. Native rarity increases
	# damage and sometimes pellets; compare with same weapon's rank-zero stats.
	# No scaling by the number of hit enemies (one impulse per accepted shot).
	var ratio:float=[1.,1.24,1.51,1.86][clampi(rank,0,3)]
	if stats.size()>=14 and base.size()>=14 and base[0]>0.:
		ratio=(stats[0]*maxf(1.,stats[12]))/(base[0]*maxf(1.,base[12]))
	response.x*=pow(clampf(ratio,.5,3.),.45)
	response.y*=1.+float(clampi(rank,0,3))*.035
	if Catalog129.charged(weapon):
		# Actual accepted charged star amount; a short release is not a full nova.
		var q=clampf(power,.44 if weapon==15 else .40,1.)
		# Cap the full-charge budget before scaling actual release power;
		# no high-charge plateau, full power stays within the same ceiling.
		response.x=minf(response.x,34.)*q;response.y*=.75+.25*q
	return Vector2(clampf(response.x,0.,34.),clampf(response.y,.10,.42))

func _charge_power128()->float:
	if game.core==null or not game.core.has_method("combat_fx_data"):return 1.
	# Native star release has max life .36 (windup sparks have .19) and
	# amount = exact accepted energy-limited power. Newest record only.
	var data:PackedFloat32Array=game.core.combat_fx_data()
	for i in range(data.size()-8,-1,-8):
		if int(data[i+4])==17 and absf(data[i+6]-.36)<.002 and data[i+5]>=.34:
			return clampf(data[i+7],.44,1.)
	return 1.

func _charge_power129(weapon:int)->float:
	if game.core==null or not game.core.has_method("combat_fx_data"):return 1.
	var data:PackedFloat32Array=game.core.combat_fx_data()
	var kind=140+weapon-27
	for i in range(data.size()-8,-1,-8):
		if int(data[i+4])==kind and absf(data[i+6]-.24)<.003 and data[i+5]>=.21:return clampf(data[i+7],.40,1.)
	return 1.
func _accepted_shot128(s:PackedFloat32Array,aim:Vector2,hit:bool,serial:int):
	if serial==last_shot_serial128:return
	last_shot_serial128=serial
	var slot=clampi(int(s[16]),0,1)
	var weapon=int(s[14+slot]);var rank=0
	var stats=PackedFloat32Array();var base=PackedFloat32Array()
	if game.core!=null and (GUN_SHAKE128.has(weapon) or Catalog129.IMPULSE.has(weapon)):
		var cd:PackedFloat32Array=game.core.combat_data()
		if cd.size()>=2:rank=clampi(int(cd[slot]),0,3)
		if game.core.has_method("weapon_stats110"):
			stats=game.core.weapon_stats110(weapon,rank);base=game.core.weapon_stats110(weapon,0)
	var power= _charge_power128() if weapon==15 else (_charge_power129(weapon) if Catalog129.charged(weapon) else 1.)
	var response=gun_response128(weapon,rank,stats,base,power)
	last_shot_response128={"serial":serial,"weapon":weapon,"rank":rank,"power":power,"amplitude":response.x,"duration":response.y,"setting":shake_level}
	if response.x>0.:
		recoil_events+=1
		if not hit:_kick(-aim,response.x,response.y)

func _slam_near(p:Vector2,q:Vector2,r:float,shape:int,player:Vector2)->bool:
	if shape==1:
		var seg=q-p
		var point=p+seg*clampf((player-p).dot(seg)/maxf(1.0,seg.length_squared()),0.0,1.0)
		return player.distance_to(point)<r+96.0
	if shape==2:return absf(player.distance_to(p)-r)<96.0
	return player.distance_to(p)<r+96.0

func observe_native(s:PackedFloat32Array,hazards:PackedFloat32Array,fx:RefCounted):
	if s.size()<40 or game.corridor_active:return
	if not context_active():
		active=false
		last_native=s.duplicate()
		last_hit_serial=int(s[39])
		return
	if last_native.size()<40:
		last_native=s.duplicate();last_hit_serial=int(s[39])
		return
	var hit=int(s[39])!=int(last_native[39])
	var hp_hit=hit and s[2]<last_native[2]-.01
	var armor_hit=hit and not hp_hit and s[4]<last_native[4]-.01
	last_hit_serial=int(s[39])
	var p=Vector2(s[0],s[1])
	var aim=game.direction
	if hp_hit or armor_hit:
		damage_events+=1
		var push=Vector2(s[36],s[37])
		_kick(-push,3.6 if hp_hit else 1.9,.215 if hp_hit else .12)
		if shake_level>0:
			settle=.028 if hp_hit else .014
			hit_edge=1.0 if hp_hit else .65
			hit_edge_arm=armor_hit
	# FX113 is true only on an authoritative native attack serial edge.
	# Deduplicate that serial explicitly even if this observer runs twice.
	# Holding fire during reload, empty mana or charge windup never shakes.
	if fx!=null and fx.fired113:_accepted_shot128(s,aim,hit,int(fx.serial113))
	var live:Dictionary={}
	for i in range(0,hazards.size()-11,12):
		if hazards[i+8]>.0001 or hazards[i+10]<=0.0:continue
		var kind=int(hazards[i]);var shape=int(hazards[i+1])
		if not kind in SLAM_KINDS:continue
		var key=Vector2i(kind,shape)
		live[key]=true
		if previous_active.has(key) or slam_lock>0.0:continue
		var q=Vector2(hazards[i+2],hazards[i+3])
		var z=Vector2(hazards[i+4],hazards[i+5])
		if _slam_near(q,z,hazards[i+6],shape,p):
			slam_events+=1;slam_lock=.24
			if not hit:_kick((q-p).normalized(),2.3,.19)
	previous_active=live
	last_native=s.duplicate()

func begin_world():
	game.draw_set_transform(Vector2.ZERO)

func begin_hud():
	game.draw_set_transform(-offset/zoom122,0.,Vector2.ONE/zoom122)

func draw_damage_feedback():
	# Static UI-side edge accent under HUD, not a full-screen flash or shake.
	# Completely disappears in Off mode or any modal; never obscures play.
	if not active or hit_edge<=0.0 or shake_level==0:return
	var c=Color("#73a9c9") if hit_edge_arm else Color("#bc4e59")
	var intensity=hit_edge*(.12 if shake_level==2 else .06)
	for i in range(8):
		var a=intensity*(1.0-float(i)/8.0)
		var ink=Color(c,a)
		game.draw_rect(Rect2(i,0,1,360),ink)
		game.draw_rect(Rect2(639-i,0,1,360),ink)
		game.draw_rect(Rect2(8,i,624,1),ink)
		game.draw_rect(Rect2(8,359-i,624,1),ink)


