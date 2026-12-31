extends "res://BossAttack102.gd"
## 0.11.2 original, high-contrast native attack sprites for ordinary enemies
## AND every boss. All geometry is exactly the existing live Rust packet.
const ATTACK112=preload("EnemyAttack112Manifest.gd")
const PATH112="res://Artwork/EnemyAttacks112/"
var native112:Dictionary={}
var drawn112:int=0
var skipped112:int=0
func _init(canvas:Node2D):
	super(canvas)
	for row in ATTACK112.ENTRIES:
		var b:int=int(row["biome"])
		var key:String=str(row["key"])
		var uid:String=_id(b,key)
		entries[uid]=row
		native112[uid]=true
func reset():
	super()
	textures.clear()
	drawn112=0;skipped112=0
func prepare_biome(b:int):
	if b==selected_biome:return
	# All native animation cells are small. Keep only the current biome bank.
	textures.clear();selected_biome=b
	if b<0 or b>=10:return
	for uid in native112.keys():
		if str(uid).begins_with(str(b)+":"):
			_texture(b,str(uid).get_slice(":",1))
func _texture(b:int,key:String)->Texture2D:
	var uid:String=_id(b,key)
	if not native112.has(uid):return super(b,key)
	if textures.has(uid):return textures[uid]
	if failed.has(uid):return null
	var e:Dictionary=entries[uid]
	var path:String=PATH112+str(e["file"])
	if not ResourceLoader.exists(path):
		failed[uid]=true;push_warning("EnemyAttack112 missing "+uid);return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_width()!=int(e["cw"])*12 or tex.get_height()!=int(e["ch"]) or int(e["frames"])!=12:
		failed[uid]=true;push_warning("EnemyAttack112 bad atlas "+uid);return null
	textures[uid]=tex
	return tex
func coverage112(load_all:bool=false)->Dictionary:
	var missing:Array=[]
	var present:int=0
	for uid in native112.keys():
		var b=int(str(uid).get_slice(":",0))
		var key=str(uid).get_slice(":",1)
		if load_all and _texture(b,key)==null:missing.append(uid)
		else:present+=1
	return {"present":present,"missing":missing}
func draw_hazard(b:int,kind:int,shape:int,p:Vector2,q:Vector2,r:float,w:float,warning_left:float,active_left:float,active_total:float)->bool:
	if warning_left>0.0 or active_left<=0.0 or kind==17 or (kind==32 and shape==3):
		skipped112+=1
		# Preserve the existing instrumentation and no-warning behavior.
		if kind>=45:return super(b,kind,shape,p,q,r,w,warning_left,active_left,active_total)
		skip_count+=1
		return true
	# Every older melee cleave maps one continuous actual active crescent,
	# not repeated wedge tiles. Latest kind45 already has this native path.
	if kind<45 and shape==3:
		var key:String="h%ds%d"%[kind,shape]
		var e:Dictionary=_entry(b,key)
		var tex:Texture2D=_texture(b,key)
		if e.is_empty() or tex==null:return false
		_sector_once102(p,q,maxf(.5,r),w,e,_frame(maxf(0.,active_total-active_left)),tex)
		_note(b,key);drawn112+=1;return true
	var ok=super(b,kind,shape,p,q,r,w,warning_left,active_left,active_total)
	if ok:drawn112+=1
	return ok
func draw_projectile(b:int,kind:int,p:Vector2,v:Vector2,clock:float)->bool:
	# The hostile palette is derived from the native shot ID, not guessed
	# from owner order. All 40 variants, including summoned ordinary mobs.
	var family=clampi(floori(float(kind)/4.),0,9)
	var ok=super(family,kind,p,v,clock)
	if ok:drawn112+=1
	return ok