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

func _init(path: String = "res://Artwork/EnemyAnim06/") -> void:
	atlas_root = path if path.ends_with("/") else path + "/"

func reset() -> void:
	previous.clear()
	poses.clear()

func texture(b: int,k: int) -> Texture2D:
	var key: int = clampi(b,0,9)*3+clampi(k,0,2)
	if cache.has(key):
		return cache[key] as Texture2D
	var path: String = atlas_root+"enemy_anim_%d_%d.png"%[b,k]
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex=load(path) as Texture2D
	if tex==null and FileAccess.file_exists(path):
		var image: Image=Image.load_from_file(path)
		if image!=null and not image.is_empty():
			tex=ImageTexture.create_from_image(image)
	if tex!=null and tex.get_width()==672 and tex.get_height()==224:
		cache[key]=tex
		return tex
	return null

# Exact optional native data stride 8 implemented by a read-only Rust query:
# [stable_z, wind_remaining, attack_code, motion_remaining, cool, slow, aim_x, aim_y].
# When exact native pose data is unavailable, real player-visible warnings,
# cooldown release and actual hostile projectile positions determine the pose.
# No decorative/random attacks are selected.
func update(clock: float, actors: PackedFloat32Array, live: Array, hazards: PackedFloat32Array,
		shots: PackedFloat32Array, native: PackedFloat32Array=PackedFloat32Array()) -> void:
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
		if flash>0.0 and (float(old.get("flash",0.0))<=0.0 or flash>float(old.get("flash",0.0))+0.035):
			hit_begin=clock
		var row: int=0
		var cel: int=posmod(floori(clock*8.0+ident*0.371),FRAMES)
		if moving:
			row=1
			cel=posmod(floori(gait*1.5),FRAMES)
		if attack_state:
			row=2
			cel=clampi(floori(attack_progress*5.0),0,4)
		elif motion>0.0 or clock-release<0.30:
			row=2
			cel=clampi(5+floori(maxf(0.0,clock-release)*23.34),5,11)
		if flash>0.0 or clock-hit_begin<0.18:
			row=3
			cel=clampi(floori(maxf(0.0,clock-hit_begin)*66.67),0,11)
		poses[index]={"row":row,"cel":cel,"face":face,"flash":flash,"moving":moving}
		next[ident]={"kind":k,"p":p,"wind":wind,"cool":cool,"motion":motion,"total":total,"release":release,
			"attack_begin":attack_begin,"hit_begin":hit_begin,"flash":flash,"active_hazard":_active_at(p,hazards)}
	previous=next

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
# Facing changes are integer-scale mirrors; no arbitrary-angle rotation.
func draw(n: Node2D,p: Vector2,b: int,k: int,index: int,clock: float,rec: Dictionary={},flash: float=0.0) -> bool:
	var tex: Texture2D=texture(b,k)
	if tex==null:
		return false
	var id: int=clampi(b,0,9)*3+clampi(k,0,2)
	var selected: Dictionary=poses.get(index,{})
	var row: int=int(selected.get("row",1 if bool(rec.get("moving",false)) else 0))
	var cel: int=int(selected.get("cel",posmod(floori(clock*8.0+id*0.37),FRAMES)))
	var face: float=float(selected.get("face",rec.get("face",1.0)))
	var hit: float=maxf(flash,float(selected.get("flash",0.0)))
	var flip: float=-1.0 if face*float(SOURCE_FACE[id])<0.0 else 1.0
	var anchor := p.round()
	n.draw_set_transform(anchor+Vector2(0,5),0.0,Vector2(1.0,0.32))
	n.draw_circle(Vector2.ZERO,9.0 if id in HOVERING else 8.0,Color(0,0,0,0.32 if id in HOVERING else 0.39))
	n.draw_set_transform(anchor,0.0,Vector2(flip,1.0))
	var color := Color.WHITE.lerp(Color(1.25,1.16,1.13),clampf(hit/0.15,0.0,1.0)*0.45)
	n.draw_texture_rect_region(tex,Rect2(-PIVOT,CELL),Rect2(Vector2(cel*56,row*56),CELL),color,false,true)
	n.draw_set_transform(Vector2.ZERO)
	return true
