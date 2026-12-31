extends "res://Boss101.gd"
## New real boss hazard kinds 45..64. Derive action association from the
## fixed core ABI, preserving inherited 12Hz body/gaze presentation.
var direct_kind102:int=-1
var direct_fraction102:float=0.
func reset():
	super()
	direct_kind102=-1;direct_fraction102=0.
func _related(b:int,k:int,p:Vector2,q:Vector2)->bool:
	if k>=45 and k<=64:return floori(float(k-45)/2.0)==b
	return super(b,k,p,q)
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
	var direct=-1
	var fraction=0.
	var best=-1.0
	var at=-1
	for i in range(0,a.size()-7,8):
		if a[i+5]>0:at=i;break
	if at>=0 and s.size()>8:
		var b=int(s[8])
		var pos=Vector2(a[at],a[at+1])
		for i in range(0,hazards.size()-11,12):
			var k=int(hazards[i]);var shape=int(hazards[i+1])
			if not k in [45,50,51,54,59] or floori(float(k-45)/2.)!=b:continue
			if hazards[i+8]>0. or hazards[i+10]<=0.:continue
			var p=Vector2(hazards[i+2],hazards[i+3]);var q=Vector2(hazards[i+4],hazards[i+5])
			# Direct effects genuinely linked to the present boss: moving trail
			# or tip may outlive the lunge and must not freeze its next cast.
			var dist=pos.distance_to(p)
			if shape==1 and k in [50,54]:
				dist=pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,p,q))
			var reach=76. if k in [50,54] else 55.
			if dist>reach:continue
			var score=hazards[i+10]/maxf(hazards[i+11],.01)
			if score>best:
				best=score;direct=k;fraction=clampf(1.-score,0.,1.)
	# Group selection occurs inside the inherited exact 12Hz sampler. No
	# second visual epoch or independent frame clock can be introduced.
	direct_kind102=direct;direct_fraction102=fraction
	super(dt,s,a,hazards,shots)
	# Inherited internal reset can happen on first boss appearance. Resample
	# its first direct pose next true tick only (no additional render switch).
	direct_kind102=direct;direct_fraction102=fraction
func _group10()->String:
	if direct_kind102>=45 and not action_now in ["hit","transition","windup"]:
		return "linked_strike102"
	return super()
func _candidate10(group:String,slot:int)->int:
	if group=="linked_strike102":
		# Scythe/ray/root use sustained moving gestures during actual active
		# geometry. Lunge/impact cels remain tied to real lifetime progress.
		if direct_kind102==45:return [20,21,22,23,22,21,22,23][posmod(slot,8)]
		if direct_kind102 in [51,59]:return [20,21,22,23,22,23,22,21][posmod(slot,8)]
		return 20+clampi(floori(direct_fraction102*4.),0,3)
	return super(group,slot)
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
	var ok=super(a,i,b,rec)
	if ok:
		last_draw10["direct_attack102"]=direct_kind102
		last_draw10["direct_fraction102"]=direct_fraction102
	return ok
