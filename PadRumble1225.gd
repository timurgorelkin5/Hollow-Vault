extends RefCounted
## Low-latency, bounded standard two-motor controller haptics.
## Independent of sound & screen shake. Does not use model-specific APIs.
## backend injection makes behaviour testable without physical hardware.

const DEFAULT_LEVEL:int=1
const MAX_LEVEL:int=2
const MAX_MOTOR:float=.62
const MAX_PULSE:float=.20
const MIN_REST:float=.045
const CHARGE_THRESHOLDS:Array[float]=[.33,.66,.995]

class GodotBackend:
	extends RefCounted
	func connected(device:int)->bool:
		return device>=0 and Input.get_connected_joypads().has(device)
	func start(device:int, weak:float, strong:float, duration:float):
		Input.start_joy_vibration(device,weak,strong,duration)
	func stop(device:int):
		Input.stop_joy_vibration(device)

var _backend:RefCounted
var _owns_backend:bool
var level:int=DEFAULT_LEVEL
var _device:int=-1
var _playing:bool=false
var _remaining:float=0.
var _rest:float=0.
var _snapshot:Dictionary={}
var _priority:int=0

func _init(backend:RefCounted=null):
	_owns_backend=backend==null
	_backend=GodotBackend.new() if backend==null else backend
	if _owns_backend:
		Input.joy_connection_changed.connect(_connection_changed)

func configure(new_level:int):
	new_level=clampi(new_level,0,MAX_LEVEL)
	if new_level==level:return
	stop()
	level=new_level

func _connection_changed(device:int,connected:bool):
	# A reused numeric controller ID never inherits the old event/history.
	if not connected and device==_device:
		stop()

func _halt():
	if _playing and _device>=0:
		_backend.stop(_device)
	_playing=false
	_remaining=0.
	_priority=0

func stop():
	_halt()
	_device=-1
	_rest=0.
	_snapshot.clear()

func frame(delta:float,device:int,permit:bool)->bool:
	# Caller runs this before ALL early returns. Menus, pause, disconnected
	# pads, keyboard activity and focus-out cancel rather than defer effects.
	if not permit or level==0 or device<0 or not _backend.connected(device):
		stop()
		return false
	if device!=_device:
		stop()
		_device=device
	# Positive finite hardware durations also ensure a stall never leaves
	# vibration running. A silent interval bounds automatic-fire duty cycle.
	var dt:float=maxf(delta,0.) if is_finite(delta) else .25
	if _playing:
		if dt>=_remaining:
			var overshoot:float=dt-_remaining
			_halt()
			_rest=maxf(0.,MIN_REST-overshoot)
		else:
			_remaining-=dt
	else:
		_rest=maxf(0.,_rest-dt)
	return true

func _candidate(weak:float,strong:float,length:float,priority:int)->Dictionary:
	return {"weak":weak,"strong":strong,"length":length,"priority":priority}

func _choose(previous:Dictionary,next:Dictionary)->Dictionary:
	if previous.is_empty():return next
	var old_priority:int=int(previous["priority"])
	var new_priority:int=int(next["priority"])
	if new_priority!=old_priority:return next if new_priority>old_priority else previous
	var old_size:float=maxf(float(previous["weak"]),float(previous["strong"]))
	var new_size:float=maxf(float(next["weak"]),float(next["strong"]))
	return next if new_size>old_size else previous

func _emit(event:Dictionary)->bool:
	if event.is_empty() or level==0 or _device<0 or not _backend.connected(_device):return false
	var priority:int=int(event["priority"])
	var duration:float=clampf(float(event["length"]),.035,MAX_PULSE)
	if _playing:
		# Do not restart or indefinitely extend a pulse. Only an actual damage
		# hit may interrupt an earlier low-priority pulse; bound it by the
		# original pulse's remaining time, rather than resetting its timer.
		if priority<5 or _priority>=5 or _remaining<.035:return false
		duration=minf(duration,_remaining)
	elif _rest>0.:
		return false
	var gain:float=.55 if level==1 else 1.
	var weak:float=clampf(float(event["weak"])*gain,0.,MAX_MOTOR)
	var strong:float=clampf(float(event["strong"])*gain,0.,MAX_MOTOR)
	if weak<=0. and strong<=0.:return false
	_backend.start(_device,weak,strong,duration)
	_playing=true
	_remaining=duration
	_priority=priority
	return true

static func shot_profile(response:Dictionary, damage:float, charge_before:float)->Vector3:
	# Camera observer exposes the unscaled shot's amplitude and exact native
	# accepted charge power even when screen shake is disabled. A valid
	# accepted-shot serial is checked before using it. Fallback: actual damage.
	var punch:float=clampf((maxf(damage,0.)-.5)/18.,0.,1.)
	if response.has("amplitude"):
		punch=maxf(punch*.4,clampf(float(response["amplitude"])/34.,0.,1.))
		# For charged releases amplitude already includes actual native
		# accepted energy-limited power; do not multiply charge power twice.
	elif charge_before>0.:
		punch*=clampf(charge_before,.40,1.)
	return Vector3(lerpf(.18,.44,punch),lerpf(.06,.57,punch),lerpf(.052,.15,punch))

static func boss_state(core:Object)->Dictionary:
	if core==null or not core.has_method("actors") or not core.has_method("enemy_identity112"):return {}
	var a:PackedFloat32Array=core.actors()
	var ids:PackedInt32Array=core.enemy_identity112()
	for i in range(0,a.size()-7,8):
		var idx:int=i/8
		if a[i+5]>0. and idx<ids.size():
			return {"id":ids[idx],"hp":a[i+3],"max":a[i+4]}
	return {}

func observe_native(core:Object,s:PackedFloat32Array,room_token:Variant,shot_response:Dictionary={},slam_serial:int=-1)->bool:
	# Read only: audio packet and attack actions are not consumed here.
	if _device<0 or level==0 or core==null or s.size()<40:return false
	if not core.has_method("combat_data") or not core.has_method("attack_serial113"):return false
	var combat:PackedFloat32Array=core.combat_data()
	var charge:float=clampf(combat[12],0.,1.) if combat.size()>=13 else 0.
	var damage:float=combat[9] if combat.size()>=10 else 1.
	# In live game one boss exists only in boss room (kind 4).
	var boss:Dictionary=boss_state(core) if int(s[10])==4 else {}
	# Always include actual core identity; training/run replacement cannot
	# generate false events even if the caller's room token repeats.
	var token:Array=[core.get_instance_id(),room_token,int(s[7]),int(s[8]),int(s[9])]
	return observe_snapshot(token,s,int(core.attack_serial113()),charge,damage,boss,shot_response,slam_serial)

func observe_snapshot(token:Variant,s:PackedFloat32Array,serial:int,charge:float,damage:float,boss:Dictionary={},shot_response:Dictionary={},slam_serial:int=-1)->bool:
	if _device<0 or level==0 or s.size()<40:return false
	if not _backend.connected(_device):
		stop()
		return false
	# First frame after pause/focus, entering a room/core, etc. establishes
	# a baseline. No stale charge, shot, knockback, or boss effect replays.
	var before:Dictionary=_snapshot
	var next:Dictionary={"token":token,"serial":serial,"hit":int(s[39]),"hp":s[2],"armor":s[4],"dash":s[17],"roll":s[34],"charge":charge,"boss":boss.duplicate(),"slam":slam_serial}
	_snapshot=next
	if before.is_empty() or before["token"]!=token:
		_halt()
		return false
	# One candidate per simulation frame, selected by actual event weight.
	# Damage priority > boss hit/slam > heavy shot > roll > charge threshold.
	var event:Dictionary={}
	var previous_serial:int=int(before["serial"])
	if serial>previous_serial:
		var matching:Dictionary=shot_response if int(shot_response.get("serial",-1))==serial else {}
		var shot:Vector3=shot_profile(matching,damage,float(before["charge"]))
		var pri:int=3 if maxf(shot.x,shot.y)>.30 else 1
		event=_choose(event,_candidate(shot.x,shot.y,shot.z,pri))
	if s[17]>float(before["dash"])+.07 and s[34]>0. and float(before["roll"])<=.001:
		event=_choose(event,_candidate(.18,.23,.09,2))
	# Charging feedback is a short pulse for each reached milestone, not a
	# continuous motor ramp. The highest newly crossed milestone wins.
	if charge>=float(before["charge"]) and serial==previous_serial:
		for i in range(CHARGE_THRESHOLDS.size()):
			var threshold:float=CHARGE_THRESHOLDS[i]
			if float(before["charge"])<threshold and charge>=threshold:
				event=_choose(event,_candidate([.12,.19,.31][i],[.045,.09,.19][i],[.045,.06,.10][i],1))
	var prior_boss:Dictionary=before["boss"]
	if not boss.is_empty() and not prior_boss.is_empty() and boss.get("id") == prior_boss.get("id") and is_equal_approx(float(boss.get("max",0.)),float(prior_boss.get("max",0.))):
		var dropped:float=float(prior_boss.get("hp",0.))-float(boss.get("hp",0.))
		var maximum:float=maxf(float(boss.get("max",0.)),.01)
		# Only a genuinely large damage chunk on the same living boss.
		if dropped>=maxf(5.,minf(13.,maximum*.028)):
			event=_choose(event,_candidate(.31,.43,.115,4))
	# The camera already filters nearby dangerous boss slams. This counter
	# advances even if camera shake is disabled. Edge only, never hazard life.
	if not boss.is_empty() and int(before["slam"])>=0 and slam_serial>int(before["slam"]):
		event=_choose(event,_candidate(.29,.48,.15,4))
	var hit:int=int(s[39])
	if hit!=int(before["hit"]):
		if s[2]<float(before["hp"])-.01:
			event=_choose(event,_candidate(.46,.60,.19,5))
		elif s[4]<float(before["armor"])-.01:
			event=_choose(event,_candidate(.35,.34,.12,5))
	return _emit(event)
