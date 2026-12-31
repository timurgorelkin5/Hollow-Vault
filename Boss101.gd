extends "res://Boss10.gd"
## Directional boss presentation. Only real native one-draw raster atlases
## are selected: no runtime flip, stretch, duplication or pupil overlay.
## World sectors: E,SE,S,SW,W,NW,N,NE. Entire visual pose (body + eyes) is
## chosen at Boss10's synchronized 12Hz sampling instant.
const DIRECTION_ROOT101="res://Artwork/BossFacing101/"
const SECTOR_WIDTH101=PI*0.25
const HYSTERESIS101=0.12
var direction101:int=0
var left101:bool=false
var facing_observed101:bool=false
var target101=Vector2.ZERO
var relative101=Vector2.ZERO
var current_key101=Vector2i(-1,-1)
var facing_cache101:Dictionary={}
var pending101:Dictionary={}
var chosen_path101:String=""
var requested_path101:String=""
var used_sector101:int=0
var used_left101:bool=false
var rendered_facing101:Dictionary={}
var preload_phase101:int=-1
var preload_biome101:int=-1
var prepared101:Dictionary={}
var observing_parent101:bool=false
var synchronous_loads101:int=0
var synchronous_ms101:float=0.
var peak_resident_bytes101:int=0
func _init(canvas:Node2D):
	super(canvas)
func reset():
	super()
	direction101=0;left101=false;facing_observed101=false
	target101=Vector2.ZERO;relative101=Vector2.ZERO
	current_key101=Vector2i(-1,-1)
	# Boss06 calls reset internally on first boss appearance. Preserve the
	# already asynchronously prepared current-biome art through that reset.
	if observing_parent101:return
	facing_cache101.clear()
	# Pending threaded requests remain polled/released instead of leaked.
	chosen_path101="";requested_path101="";rendered_facing101.clear()
	preload_phase101=-1;preload_biome101=-1;prepared101.clear()
	synchronous_loads101=0;synchronous_ms101=0.;peak_resident_bytes101=0
func asym101(b:int,ph:int)->bool:
	return b in [0,1,2] or (b==4 and ph==2) or (b==5 and ph==1) or (b==7 and ph==1)
func path101(b:int,ph:int,sector:int,left:bool)->String:
	var suffix="_left" if asym101(b,ph) and sector in [2,6] and left else ""
	return DIRECTION_ROOT101+"boss_%d_phase%d_gaze%d%s.png"%[b,ph,sector,suffix]
func classify101(d:Vector2,previous:int,initial:bool)->int:
	if d.length_squared()<9.0:return previous
	var a=d.angle()
	var candidate=posmod(roundi(a/SECTOR_WIDTH101),8)
	if initial:return candidate
	var distance=absf(wrapf(a-previous*SECTOR_WIDTH101,-PI,PI))
	return candidate if distance>SECTOR_WIDTH101*.5+HYSTERESIS101 else previous
func sample_target101(player:Vector2,boss:Vector2,force:bool=false):
	target101=player;relative101=player-boss
	if relative101.length_squared()<9.:
		return
	var initial=not facing_observed101 or force
	direction101=classify101(relative101,direction101,initial)
	var q=relative101.normalized()
	if initial:left101=q.x<0.
	elif q.x<-.19:left101=true
	elif q.x>.19:left101=false
	# Horizontal/diagonal sectors have a mathematically matching body
	# orientation; only vertical sectors retain hysteretic side memory.
	if direction101 in [3,4,5]:left101=true
	elif direction101 in [7,0,1]:left101=false
	facing_observed101=true
func provide101(b:int,ph:int,sector:int,left:bool,tex:Texture2D):
	if _shape_valid10(tex,b,ph):facing_cache101[path101(b,ph,sector,left)]=tex
func _request101(b:int,ph:int,sector:int,left:bool):
	var path=path101(b,ph,sector,left)
	if facing_cache101.has(path) or pending101.has(path):return
	if not ResourceLoader.exists(path):return
	var err=ResourceLoader.load_threaded_request(path,"Texture2D",false)
	if err==OK:pending101[path]=Vector2i(b,ph)
func _poll101():
	for path in pending101.keys():
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var t:Texture2D=ResourceLoader.load_threaded_get(path)
			var key:Vector2i=pending101[path]
			if key.x==preload_biome101 and _shape_valid10(t,key.x,key.y):facing_cache101[path]=t
			pending101.erase(path)
		elif status in [ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,ResourceLoader.THREAD_LOAD_FAILED]:
			pending101.erase(path)
func resident_bytes101()->int:
	var total=0
	for tex in facing_cache101.values():
		if tex!=null:total+=tex.get_width()*tex.get_height()*4
	return total
func _prewarm101(b:int,ph:int):
	if b!=preload_biome101:
		# Exactly one biome's banks may be resident; old biome refcounts
		# released. In-flight old requests are polled and discarded.
		preload_biome101=b
		facing_cache101.clear();prepared101.clear()
		chosen_path101="";requested_path101=""
	var key=Vector2i(b,ph)
	if prepared101.has(key):return
	prepared101[key]=true;preload_phase101=ph
	for sector in range(8):
		_request101(b,ph,sector,false)
		if asym101(b,ph) and sector in [2,6]:_request101(b,ph,sector,true)
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
	var epoch_before=visual_epoch10
	var slot_before=visual_tick10
	var group_before=visual_group10
	observing_parent101=true
	super(dt,s,a,hazards,shots)
	observing_parent101=false
	_poll101()
	peak_resident_bytes101=maxi(peak_resident_bytes101,resident_bytes101())
	if s.size()<11:return
	var b=clampi(int(s[8]),0,9)
	var at=-1
	for i in range(0,a.size()-7,8):
		if a[i+5]>0:at=i;break
	if at<0:
		# Warm phase 1 during ordinary rooms before the actual confrontation.
		# No active boss is shown and there is no combat or state mutation.
		_prewarm101(b,1)
		current_key101=Vector2i(b,1)
		facing_observed101=false
		return
	var ph=2 if a[at+3]<=a[at+4]*.5 else 1
	var changed=current_key101!=Vector2i(b,ph)
	if changed or b!=preload_biome101:_prewarm101(b,ph)
	current_key101=Vector2i(b,ph)
	# Decode phase two well before the HP transition, not during the strike.
	if ph==1 and a[at+3]<=a[at+4]*.72:_prewarm101(b,2)
	var sampled=visual_epoch10!=epoch_before or visual_tick10!=slot_before or visual_group10!=group_before
	if changed or not facing_observed101 or sampled:
		sample_target101(Vector2(s[0],s[1]),Vector2(a[at],a[at+1]),changed)
		requested_path101=path101(b,ph,direction101,left101)
		_request101(b,ph,direction101,left101)
func _atlas(b:int,ph:int)->Texture2D:
	# Boss10's single native draw uses this texture, never an extra overlay.
	# Each requested direction is resolved at most once per 12Hz visual tick.
	var path=path101(b,ph,direction101,left101)
	requested_path101=path
	if facing_cache101.has(path):
		chosen_path101=path;used_sector101=direction101;used_left101=left101
		return facing_cache101[path]
	# Synchronous first pose only if its async resource isn't ready: avoid
	# presenting a wrong orientation. During subsequent changes the prepared
	# active-bank resources are already cached.
	var tex:Texture2D=null
	var started=Time.get_ticks_usec()
	if pending101.has(path):
		tex=ResourceLoader.load_threaded_get(path)
		pending101.erase(path)
	elif ResourceLoader.exists(path):tex=load(path)
	if _shape_valid10(tex,b,ph):
		synchronous_loads101+=1;synchronous_ms101+=float(Time.get_ticks_usec()-started)/1000.
		facing_cache101[path]=tex;chosen_path101=path
		peak_resident_bytes101=maxi(peak_resident_bytes101,resident_bytes101())
		used_sector101=direction101;used_left101=left101
		return tex
	# Safe legacy fallback, never return null or double draw. Native QA requires
	# all staged atlases to exist; release packaging checks the manifest.
	chosen_path101=ROOT10+"boss_%d_phase%d.png"%[b,ph]
	used_sector101=-1;used_left101=false
	return super(b,ph)
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
	var ok=super(a,i,b,rec)
	if ok:
		rendered_facing101={"target":target101,"relative":relative101,"sector":used_sector101,
			"left":used_left101,"atlas":chosen_path101,"requested":requested_path101,
			"frame":visual_frame10,"visual_tick":visual_tick10,"visual_epoch":visual_epoch10}
		last_draw10["facing101"]=rendered_facing101.duplicate()
	return ok


