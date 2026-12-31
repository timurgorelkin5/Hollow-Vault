extends "res://BossVisual113.gd"
## Grounded gait is tied to actual travelled distance, sampled on the original
## shared 12Hz native sprite clock. No artificial positional offset.
var gait_px118:float=0.
var gait_pos118=Vector2.ZERO
var gait_key118=Vector3i(-1,-1,-1)
var gait_observed118:bool=false
var action_packet118=PackedFloat32Array()
func reset():
	super()
	if internal_update113:return
	gait_px118=0.;gait_observed118=false;gait_key118=Vector3i(-1,-1,-1)
	action_packet118=PackedFloat32Array()
func set_action118(packet:PackedFloat32Array):
	action_packet118=packet if packet.size()>=10 else PackedFloat32Array()
func _candidate10(group:String,slot:int)->int:
	if group=="movement" and biome in [4,5,7]:
		return 8+posmod(floori(gait_px118/4.),8)
	return super(group,slot)
func _begin_turn113():
	# Grounded walking may turn while stepping. Do not pause the gait in an
	# idle turn cel when the native body is still traversing the arena.
	if native_moving10 and biome in [4,5,7]:
		body_dir113=requested_dir113;turn_from113=-1;turn_to113=-1;turn_age113=0.
		return
	super()
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
	if s.size()>=10:
		var at=-1
		for i in range(0,a.size()-7,8):
			if a[i+5]>0 and a[i+3]>0.:at=i;break
		if at>=0:
			var p=Vector2(a[at],a[at+1])
			var ph=2 if a[at+3]<=a[at+4]*.5 else 1
			var key=Vector3i(int(s[9]),int(s[8]),ph)
			if not gait_observed118 or gait_key118!=key:
				gait_px118=0.;gait_observed118=true;gait_key118=key
			else:
				var delta=p-gait_pos118
				var distance=delta.length()
				if distance>.035 and distance<14.:
					var f=Vector2(s[0],s[1])-p
					var backward=delta.dot(f.normalized())<-.20*distance if f.length_squared()>.01 else false
					gait_px118=fposmod(gait_px118+distance*(-1. if backward else 1.),32.)
			gait_pos118=p
		else:gait_observed118=false;gait_px118=0.
	super(dt,s,a,hazards,shots)
	if biome in [4,5,7] and body_packet113.size()>=8 and body_packet113[5]<=0. and native_moving10:
		native_moving10=false
		_sample_visual10()
