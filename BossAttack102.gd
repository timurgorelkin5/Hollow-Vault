extends "res://BossAttack101.gd"
## New native animated attacks. Authoritative Rust hazard geometry is the
## only position, radius and active lifetime source. Never draw warning markers.
const MANIFEST102=preload("BossAttack102Manifest.gd")
const PATH102="res://Artwork/BossAttacks102/"
const REQUIRED102=[
	["h45s3","h46s0"],
	["h47s0","h48s0","h48s2"],
	["h49s0","h49s1","h50s1","h50s0"],
	["h51s1","h52s0","h52s1"],
	["h53s1","h54s1","h54s0"],
	["h55s0","h56s0"],
	["h57s0","h57s1","h58s0"],
	["h59s1","h60s0"],
	["h61s0","h61s0pool","h62s0","h62s0big"],
	["h63s0","h64s0","h64s2"]
]
var new_entries102:Dictionary={}
var player_target102=Vector2.ZERO
var packets102:Array[Dictionary]=[]
var last_packet102:Dictionary={}
var new_draws102:int=0
var warning_skips102:int=0
var invalid102:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
	for row in MANIFEST102.ENTRIES:
		var b:int=int(row["biome"])
		var key:String=str(row["key"])
		var uid:String=_id(b,key)
		entries[uid]=row
		new_entries102[uid]=true
func reset():
	super()
	packets102.clear();last_packet102.clear()
	new_draws102=0;warning_skips102=0;invalid102.clear()
	# Only a current biome's new active FX cache is retained.
	for uid in textures.keys():
		if new_entries102.has(uid):textures.erase(uid)
func begin_frame102():
	packets102.clear()
	last_packet102.clear()
func set_player102(p:Vector2):
	player_target102=p
func prepare_biome(b:int):
	if b==selected_biome:return
	# Existing bank is unchanged; old and new texture resources are tiny native
	# materials, and only the active biome's EXTRA textures are resident.
	for uid in textures.keys():
		if new_entries102.has(uid) and not str(uid).begins_with(str(b)+":"):textures.erase(uid)
	super(b)
	if b<0 or b>=REQUIRED102.size():return
	for raw in REQUIRED102[b]:_texture(b,str(raw))
	if b==9:
		for d in range(1,8):
			var k="h63s0g%d"%d
			if new_entries102.has(_id(b,k)):_texture(b,k)
func coverage102(load_all:bool=false)->Dictionary:
	var missing:Array=[]
	var present=0
	for b in range(REQUIRED102.size()):
		for raw in REQUIRED102[b]:
			var key:String=str(raw)
			if not new_entries102.has(_id(b,key)) or (load_all and _texture(b,key)==null):
				missing.append(_id(b,key))
			else:present+=1
	return {"present":present,"missing":missing,"entries":new_entries102.size()}
func _texture(b:int,key:String)->Texture2D:
	var uid:String=_id(b,key)
	if not new_entries102.has(uid):return super(b,key)
	if textures.has(uid):return textures[uid]
	if failed.has(uid):return null
	var e:Dictionary=entries[uid]
	var path:String=PATH102+str(e["file"])
	if not ResourceLoader.exists(path):
		failed[uid]=true
		push_warning("BossAttack102 missing "+uid+" "+path)
		return null
	var tex:Texture2D=load(path) as Texture2D
	if tex==null or tex.get_width()!=int(e["cw"])*12 or tex.get_height()!=int(e["ch"]) or int(e["frames"])!=12:
		failed[uid]=true
		push_warning("BossAttack102 invalid 12-cel atlas "+uid)
		return null
	textures[uid]=tex
	return tex
func supply102(b:int,key:String,tex:Texture2D):
	var uid=_id(b,key)
	if not new_entries102.has(uid) or tex==null:return
	var e=entries[uid]
	if tex.get_width()==int(e["cw"])*12 and tex.get_height()==int(e["ch"]):
		textures[uid]=tex
		failed.erase(uid)
func key102(b:int,kind:int,shape:int,p:Vector2,r:float)->String:
	var key:String="h%ds%d"%[kind,shape]
	# Same hit-shape IDs cover their real changing physical sizes. Preserve
	# distinctive motion/pool/daughter art instead of stretching one picture.
	if kind==61 and shape==0 and r<13.5:return "h61s0pool"
	if kind==62 and shape==0 and r>=14.0:return "h62s0big"
	if kind==63 and shape==0:
		var dir=player_target102-p
		if dir.length_squared()>.01:
			var sector=posmod(roundi(dir.angle()/(PI*.25)),8)
			if sector>0 and new_entries102.has(_id(b,"h63s0g%d"%sector)):
				return "h63s0g%d"%sector
	return key
func _sector_once102(p:Vector2,q:Vector2,r:float,theta:float,e:Dictionary,frame:int,tex:Texture2D):
	# A single continuous scythe arc: radial UV maps the entire actual sweep
	# from root to blade edge (not a grid of repeated wedge icons). Same shared
	# vertices at all angular boundaries. No geometric warning outline.
	var center=p.round()
	var delta=q-p
	var angle=delta.angle() if delta.length_squared()>.001 else 0.
	var half=clampf(theta,.04,PI)
	var count=clampi(ceili(2.*half*r/7.),6,56)
	for j in range(count):
		var v0=float(j)/float(count)
		var v1=float(j+1)/float(count)
		var a=Vector2.from_angle(angle-half+2.*half*v0)
		var z=Vector2.from_angle(angle-half+2.*half*v1)
		_polygon(PackedVector2Array([center,center+a*r,center+z*r]),
			PackedVector2Array([Vector2(0.,(v0+v1)*.5),Vector2(1.,v0),Vector2(1.,v1)]),e,frame,tex)
func draw_hazard(b:int,kind:int,shape:int,p:Vector2,q:Vector2,r:float,w:float,warning_left:float,active_left:float,active_total:float)->bool:
	if kind<45:return super(b,kind,shape,p,q,r,w,warning_left,active_left,active_total)
	if kind>64:return false
	if warning_left>0.0 or active_left<=0.0:
		skip_count+=1
		warning_skips102+=1
		return true
	var key=key102(b,kind,shape,p,r)
	var uid=_id(b,key)
	var e:Dictionary=_entry(b,key)
	if floori(float(kind-45)/2.0)!=b or e.is_empty():
		missing_count+=1
		if not invalid102.has(uid):
			invalid102[uid]=true;push_warning("Unexpected new active hazard "+uid)
		return false
	var tex=_texture(b,key)
	if tex==null:
		missing_count+=1
		return false
	var frame=_frame(maxf(0.,active_total-active_left))
	match shape:
		0:_disk(p,maxf(.5,r),e,frame,tex)
		1:_beam(p,q,maxf(.5,r),e,frame,tex)
		2:_ring(p,maxf(.1,r),maxf(.1,w),e,frame,tex)
		3:
			if kind==45:_sector_once102(p,q,maxf(.5,r),w,e,frame,tex)
			else:_sector(p,q,maxf(.5,r),w,e,frame,tex)
		_:return false
	_note(b,key)
	var rec={"biome":b,"kind":kind,"shape":shape,"key":key,"position":p,"target":q,
		"radius":r,"width":w,"frame":frame,"active_left":active_left,"active_total":active_total}
	packets102.append(rec)
	last_packet102=rec
	new_draws102+=1
	return true
