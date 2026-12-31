extends RefCounted
# Ordinary-enemy cel player for the native 640x360 world.
# No game logic, motion offsets, texture resize, shader distortion or bobbing.
# Each 56x56 cel has a 28,42 pivot; transparent padding is intentional.
const CELL := Vector2(56,56)
const PIVOT := Vector2(28,42)
const FRAMES := 12
const SOURCE_FACE := [1,1,-1, 1,1,1, 1,-1,1, 1,1,1, 1,-1,1, 1,-1,1, 1,1,1, -1,1,1, -1,-1,-1, 1,1,1]
const HOVERING := [2,7,9,10,11,13,17,18,19,20,27,28,29]
var atlas_root: String
var cache: Dictionary = {}
var previous: Dictionary = {}
var poses: Dictionary = {}

func _init(path: String = "res://Artwork/EnemyDirections081/") -> void:
	atlas_root = path if path.ends_with("/") else path + "/"

func reset() -> void:
	previous.clear()
	poses.clear()

func texture(b: int,k: int) -> Texture2D:
	var key: int = clampi(b,0,9)*3+clampi(k,0,2)
	if cache.has(key):
		return cache[key] as Texture2D
	var path: String = atlas_root+"enemy_dir8_%d_%d.png"%[b,k]
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex=load(path) as Texture2D
	if tex==null and FileAccess.file_exists(path):
		var image: Image=Image.load_from_file(path)
		if image!=null and not image.is_empty():
			tex=ImageTexture.create_from_image(image)
	if tex!=null and tex.get_width()==672 and tex.get_height()==1792:
		cache[key]=tex
		return tex
	return null

# Exact optional native data stride 8 implemented by a read-only Rust query:
# [stable_z, wind_remaining, attack_code, motion_remaining, cool, slow, aim_x, aim_y].
# When exact native pose data is unavailable, real player-visible warnings,
# cooldown release and actual hostile projectile positions determine the pose.
# No decorative/random attacks are selected.
func update(clock: float, actors: PackedFloat32Array, live: Array, hazards: PackedFloat32Array,
		shots: PackedFloat32Array, native: PackedFloat32Array=PackedFloat32Array(), target: Vector2=Vector2.INF) -> void:
	poses.clear()
	var next: Dictionary = {}
	for i in range(0,actors.size()-7,8):
		var index: int=int(i/8.0)
		if actors[i+5]>0:
			continue
		var p := Vector2(actors[i],actors[i+1])
		var k: int=clampi(int(actors[i+2]),0,2)
		var rec: Dictionary=live[index] if index<live.size() else {}
		var moving: bool=bool(rec.get("moving",false))
		var gait: float=float(rec.get("phase",0.0))
		var face: float=float(rec.get("face",1.0))
		var flash: float=maxf(0.0,actors[i+6])
		var cool: float=actors[i+7]
		var exact: bool=native.size()>=i+8
		var ident: int=int(native[i]) if exact else index+10000
		var old: Dictionary=previous.get(ident,{})
		if not exact and not old.is_empty() and (int(old.get("kind",-1))!=k or Vector2(old.get("p",p)).distance_to(p)>30.0):
			old={}
		var old_w: float=float(old.get("wind",0.0))
		var total: float=float(old.get("total",0.0))
		var old_cool: float=float(old.get("cool",cool))
		var release: float=float(old.get("release",-1000.0))
		var attack_begin: float=float(old.get("attack_begin",-1000.0))
		var hit_begin: float=float(old.get("hit_begin",-1000.0))
		var wind: float=0.0
		var motion: float=0.0
		var attack_state: bool=false
		var attack_progress: float=0.0
		if exact:
			wind=maxf(0.0,native[i+1])
			motion=maxf(0.0,native[i+3])
			if absf(native[i+6])>0.08 and (wind>0.0 or motion>0.0):
				face=signf(native[i+6])
			if wind>0.0001:
				if old_w<=0.0001:
					total=wind
					attack_begin=clock
				else:
					total=maxf(total,wind)
				attack_progress=clampf(1.0-wind/maxf(0.001,total),0.0,1.0)
				attack_state=true
			elif old_w>0.0001:
				release=clock
			elif motion>0.0 and float(old.get("motion",0.0))<=0.0:
				release=clock
		else:
			var warned := _warning_at(p,hazards)
			if warned.x>0.0 and cool<0.24:
				wind=warned.x
				total=warned.y
				attack_progress=clampf(1.0-wind/maxf(0.001,total),0.0,1.0)
				attack_state=true
			elif not moving and cool<=0.015:
				if old_w<=0.0001:
					attack_begin=clock
				wind=maxf(0.01,0.64-(clock-attack_begin))
				total=0.64
				attack_progress=clampf(1.0-wind/total,0.0,1.0)
				attack_state=true
			elif old_w>0.0001 or (old_cool<0.13 and cool>old_cool+0.38):
				release=clock
			elif warned.z>0.0 and bool(old.get("active_hazard",false))==false and cool>0.20:
				release=clock
			# A fresh outgoing projectile can verify attack-release if it is
			# right next to this actor and the cooldown has just restarted.
			if old_cool<0.18 and cool>0.35 and _shot_at(p,shots):
				release=clock
		var hp:float=actors[i+3]
		var real_hit:bool=not old.is_empty() and hp<float(old.get("hp",hp))-0.001
		if real_hit or flash>0.0 and (float(old.get("flash",0.0))<=0.0 or flash>float(old.get("flash",0.0))+0.035):
			hit_begin=clock-0.022
		var row: int=0
		var cel: int=posmod(floori(clock*7.0+ident*0.371),FRAMES)
		if moving:
			row=1
			cel=posmod(floori(gait*0.58),FRAMES)
		if attack_state:
			row=2
			cel=clampi(floori(attack_progress*5.0),0,4)
		elif motion>0.0 or clock-release<0.30:
			row=2
			cel=clampi(5+floori(maxf(0.0,clock-release)*23.34),5,11)
		if flash>0.0 or clock-hit_begin<0.26:
			row=3
			cel=clampi(floori(maxf(0.0,clock-hit_begin)*46.15),0,11)
		var heading: Vector2=Vector2(old.get("heading",Vector2.DOWN))
		var delta: Vector2=p-Vector2(old.get("p",p))
		# Attack intent has priority while an actual native wind-up/release
		# occurs. Otherwise real motion is authoritative, including retreat.
		if exact and (attack_state or motion>0.0 or clock-release<0.30):
			var aim:=Vector2(native[i+6],native[i+7])
			if aim.length_squared()>0.01:heading=aim.normalized()
		elif attack_state or clock-release<0.30:
			var attack_heading:=_attack_heading(p,hazards,shots)
			if attack_heading.length_squared()>0.01:
				heading=attack_heading
			elif target.is_finite() and p.distance_squared_to(target)>0.01:
				heading=(target-p).normalized()
		elif moving and delta.length_squared()>0.000225:
			heading=delta.normalized()
		elif moving and Vector2(rec.get("heading",Vector2.ZERO)).length_squared()>0.01:
			heading=Vector2(rec.get("heading")).normalized()
		elif old.is_empty() and target.is_finite() and p.distance_squared_to(target)>0.01:
			heading=(target-p).normalized()
		if row==3 and not old.is_empty():
			heading=Vector2(old.get("heading",heading))
		var direction:int=_direction(heading,int(old.get("dir",-1)))
		poses[index]={"row":row,"cel":cel,"dir":direction,"face":face,"flash":flash,"moving":moving}
		next[ident]={"kind":k,"p":p,"wind":wind,"cool":cool,"motion":motion,"total":total,"release":release,
			"attack_begin":attack_begin,"hit_begin":hit_begin,"flash":flash,"hp":hp,"active_hazard":_active_at(p,hazards),"heading":heading,"dir":direction}
	previous=next

# Godot's +Y means front (towards the viewer). Dir 0 right, then clockwise
# through down-right, down, down-left, left, up-left, up, up-right.
func _direction(heading:Vector2,last:int=-1)->int:
	if heading.length_squared()<0.0001:return last if last>=0 else 2
	var angle:float=heading.angle()
	if last>=0:
		var old_angle:float=float(last)*TAU/8.0
		# Small angular hysteresis prevents nervous flickering on a sector edge.
		if absf(wrapf(angle-old_angle,-PI,PI))<PI*0.153:
			return last
	return posmod(roundi(angle/(TAU/8.0)),8)

func _attack_heading(p:Vector2,hazards:PackedFloat32Array,shots:PackedFloat32Array)->Vector2:
	for i in range(0,hazards.size()-11,12):
		var h:=Vector2(hazards[i+2],hazards[i+3])
		var q:=Vector2(hazards[i+4],hazards[i+5])
		var shape:int=int(hazards[i+1])
		if h.distance_squared_to(p)<=18.0*18.0 and shape in [1,3] and q.distance_squared_to(h)>0.01:
			return (q-h).normalized()
	for i in range(0,shots.size()-5,6):
		var q:=Vector2(shots[i],shots[i+1])
		var d:=Vector2(shots[i+2],shots[i+3])
		if shots[i+4]>0 and p.distance_squared_to(q)<20.0*20.0 and (q-p).dot(d)>0.0:
			return d.normalized()
	return Vector2.ZERO

func _warning_at(p: Vector2, data: PackedFloat32Array) -> Vector3:
	var found := Vector3.ZERO
	for i in range(0,data.size()-11,12):
		var kind: int=int(data[i])
		if kind<=3 or kind>=19 and kind<=24 or kind in [16,18,36]:
			continue
		var anchor := Vector2(data[i+2],data[i+3])
		if p.distance_squared_to(anchor)>18.0*18.0:
			continue
		var warn: float=maxf(0.0,data[i+8])
		if warn>found.x:
			found.x=warn
			found.y=maxf(0.001,data[i+9])
		if warn<=0.0 and data[i+10]>0.0:
			found.z=1.0
	return found

func _active_at(p: Vector2, data: PackedFloat32Array) -> bool:
	return _warning_at(p,data).z>0.0

func _shot_at(p: Vector2, shots: PackedFloat32Array) -> bool:
	for i in range(0,shots.size()-5,6):
		if shots[i+4]<=0:
			continue
		var q := Vector2(shots[i],shots[i+1])
		var v := Vector2(shots[i+2],shots[i+3])
		if p.distance_squared_to(q)<20.0*20.0 and (q-p).dot(v)>0.0:
			return true
	return false

# Call in the CanvasItem draw callback. This is native integer grid drawing:
# 1 source pixel = 1 world pixel, with an exact sprite pivot on p.round().
# Each heading uses its own authored native view; no flipping or rotation.
func draw(n: Node2D,p: Vector2,b: int,k: int,index: int,clock: float,rec: Dictionary={},flash: float=0.0) -> bool:
	var tex: Texture2D=texture(b,k)
	if tex==null:
		return false
	var id: int=clampi(b,0,9)*3+clampi(k,0,2)
	var selected: Dictionary=poses.get(index,{})
	var row: int=int(selected.get("row",1 if bool(rec.get("moving",false)) else 0))
	var cel: int=int(selected.get("cel",posmod(floori(clock*7.0+id*0.37),FRAMES)))
	var face: float=float(selected.get("face",rec.get("face",1.0)))
	var hit: float=maxf(flash,float(selected.get("flash",0.0)))
	var direction:int=int(selected.get("dir",2))
	var view:int=clampi(direction,0,7)
	var flip:float=1.0
	var anchor := p.round()
	n.draw_set_transform(anchor+Vector2(0,5),0.0,Vector2(1.0,0.32))
	n.draw_circle(Vector2.ZERO,9.0 if id in HOVERING else 8.0,Color(0,0,0,0.32 if id in HOVERING else 0.39))
	n.draw_set_transform(anchor,0.0,Vector2(flip,1.0))
	var color := Color.WHITE.lerp(Color(1.25,1.16,1.13),clampf(hit/0.15,0.0,1.0)*0.45)
	n.draw_texture_rect_region(tex,Rect2(-PIVOT,CELL),Rect2(Vector2(cel*56,(view*4+row)*56),CELL),color,false,true)
	n.draw_set_transform(Vector2.ZERO)
	return true
