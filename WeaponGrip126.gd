extends "res://WeaponGrip118.gd"
const Catalog129=preload("res://WeaponCatalog129.gd")
## 12 native action poses × 64 actual aim angles. Each cell has the same exact
## authored grip pivot (32,32) and is drawn as a 64×64 native raster, no runtime
## rotation, stretching or replacement of actual hand pixels.
const ATTACK_ROOT126="res://Artwork/WeaponAttack126/"
const ATTACK_CELL126:int=64
const ATTACK_FRAMES126:int=12
const ATTACK_ANGLES126:int=64
const ATTACK_SIZE126:=Vector2i(768,4096)
const MELEE126=[0,3,4,13,16,18,21,22,23,24,25,26,38]
const Recoil126=preload("res://ShotRecoil122.gd")
var attack_cache126:Dictionary={}
var attack_lru126:Array[int]=[]
var attack_missing126:Dictionary={}
var action129:Dictionary={}
var action_lru129:Array[String]=[]
func _action_atlas129(k:int,mode:String)->Texture2D:
	var key="%d:%s"%[k,mode]
	if action129.has(key):action_lru129.erase(key);action_lru129.append(key);return action129[key]
	var folder="WeaponReload129" if mode=="reload" else "WeaponCharge129"
	var path="res://Artwork/"+folder+"/weapon_%d.png"%k
	if not ResourceLoader.exists(path):return null
	var tex=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if tex==null or Vector2i(tex.get_size())!=ATTACK_SIZE126:return null
	action129[key]=tex;action_lru129.append(key)
	while action_lru129.size()>3:action129.erase(action_lru129.pop_front())
	return tex
func _attack_texture126(k:int)->Texture2D:
	if k<0 or k>=DATA.TIP.size():return null
	if attack_cache126.has(k):
		attack_lru126.erase(k);attack_lru126.append(k)
		return attack_cache126[k]
	if attack_missing126.has(k):return null
	var path=("res://Artwork/WeaponAttack129/" if Catalog129.new_id(k) else ATTACK_ROOT126)+"weapon_%d.png"%k
	if not ResourceLoader.exists(path):
		attack_missing126[k]=true
		return null
	var tex=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if tex==null or Vector2i(tex.get_size())!=ATTACK_SIZE126:
		attack_missing126[k]=true
		return null
	attack_cache126[k]=tex
	attack_lru126.append(k)
	while attack_lru126.size()>3:attack_cache126.erase(attack_lru126.pop_front())
	return tex
func _attack_rect126(frame:int,angle:int)->Rect2:
	return Rect2(clampi(frame,0,ATTACK_FRAMES126-1)*ATTACK_CELL126,posmod(angle,ATTACK_ANGLES126)*ATTACK_CELL126,ATTACK_CELL126,ATTACK_CELL126)
static func phase_sample126(age:float,duration:float)->int:
	if age<0. or duration<=0. or age>=duration:return -1
	return clampi(floori(age/duration*ATTACK_FRAMES126),0,ATTACK_FRAMES126-1)
func set_attack_pose126(k:int,pose:Dictionary,attack_age:float,attack_len:float,recoil_age:float,event_weapon:int,skill:bool):
	if pose.has("weapon_attack126"):return
	if Catalog129.new_id(k) and not pose.has("hurt118_sample") and str(pose.get("action","")) not in ["ultimate","roll","damage"]:
		var mode=str(pose.get("mode129",""))
		if mode in ["reload","charge"]:
			pose["weapon_action129"]=mode
			pose["weapon_attack126"]=clampi(floori(float(pose.get("action_progress129",0.))*12.),0,11)
			return
	if k!=event_weapon or skill or pose.has("hurt118_sample"):return
	var act:String=str(pose.get("action",""))
	if act in ["ultimate","roll","damage","reload"]:return
	var sample:int=-1
	if k in MELEE126:
		if act=="melee":sample=phase_sample126(attack_age,attack_len)
	else:
		var profile:Vector3=Recoil126.profile(k)
		var duration:float=maxf(.13,profile.z)
		if act in ["ranged","recoil","melee","idle","walk"]:sample=phase_sample126(recoil_age,duration)
	if sample>=0:pose["weapon_attack126"]=sample
func draw_weapon_attack126(k:int,hand:Vector2,d:Vector2,sample:int)->bool:
	var tex=_attack_texture126(k)
	if tex==null or sample<0:return false
	var a:int=angle_index(d)
	n.draw_texture_rect_region(tex,Rect2(hand.round()-Vector2(32,32),Vector2(64,64)),_attack_rect126(sample,a),Color.WHITE,false,true)
	return true
func draw(k:int,pose:Dictionary,rig):
	if k<0 or k>=DATA.TIP.size() or pose.is_empty():return
	# Fetch at draw-ready idle hand, before first attack; cache LRU keeps
	# weapon switching fast without allocating all 27 huge sheets.
	var tex=_attack_texture126(k)
	var sample:int=int(pose.get("weapon_attack126",-1))
	if pose.has("weapon_action129"):tex=_action_atlas129(k,str(pose.weapon_action129))
	if tex==null or sample<0 or pose.has("hurt118_sample"):
		super(k,pose,rig)
		return
	var hand:Vector2=Vector2(pose.get("hand",Vector2.ZERO)).round()
	var d:Vector2=Vector2(pose.get("weapon_dir",Vector2.RIGHT)).normalized()
	if d.length_squared()<.001:d=Vector2.RIGHT
	var a:int=angle_index(d)
	var body:Dictionary=rig.last_body
	var id:int=int(body.get("id",0))
	var sector:int=int(body.get("sector",pose.get("sector",2)))
	var view:String=rig.view_name(sector)
	var roll:int=int(pose.get("roll09_frame",-1))
	var mode:String="roll" if roll>=0 else "body"
	var f:int=roll if roll>=0 else int(body.get("frame",0))
	var key:String=str(id)+":"+view+":"+mode
	n.draw_texture_rect_region(tex,Rect2(hand-Vector2(32,32),Vector2(64,64)),_attack_rect126(sample,a),Color.WHITE,false,true)
	var behind:bool=bool(pose.get("behind",false)) or _depth(key,f,a)
	last_draw091={"weapon":k,"hero":id,"view":view,"mode":mode,"frame":f,"hand":hand,"angle":a,"behind":behind,"tip":tip(k,hand,d),"weapon_attack126":sample,"source126":_attack_rect126(sample,a),"native_attack126":true}
	if behind:rig.redraw_last_body()
	var patch=_patch_atlas(id,view,mode)
	if patch!=null:
		var cols:int=10 if mode=="roll" else 11
		var rect:=Rect2((f%cols)*9,floori(float(f)/float(cols))*9,9,9)
		var col:Color=body.get("color",Color.WHITE)
		n.draw_texture_rect_region(patch,Rect2(hand-Vector2(4,4),Vector2(9,9)),rect,col,false,true)
