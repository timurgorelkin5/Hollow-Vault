extends "res://HeroAnim123.gd"
## Six newly authored 12-cel attacks, every hero and eight directions.
const M126=preload("res://HeroMelee126Frames.gd")
const MELEE_ROOT126="res://Artwork/HeroMeleeCels126/"
const MELEE_IDS126=[21,22,23,24,25,26]
var melee_atlases126:Dictionary={}
var melee_ready126:String=""
var melee_lru126:Array[String]=[]
var melee_sample126:int=0
var melee_weapon126:int=-1
var last_melee126:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
func reset():
	super()
	melee_sample126=0;melee_weapon126=-1;melee_ready126="";last_melee126.clear()
func _melee_atlas126(id:int,sector:int,k:int)->Texture2D:
	var key="%d:%s:%d"%[id,view_name(sector),k]
	if not melee_atlases126.has(key):
		var path=MELEE_ROOT126+"hero_%d_%s_%d.png"%[id,view_name(sector),k]
		if not ResourceLoader.exists(path):return null
		var t:Texture2D=load(path)
		if t==null or t.get_size()!=Vector2(576,48):return null
		melee_atlases126[key]=t
	melee_lru126.erase(key);melee_lru126.append(key)
	while melee_lru126.size()>24:melee_atlases126.erase(melee_lru126.pop_front())
	return melee_atlases126[key]
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	super(dt,s,aim,moving,ud)
	if s.size()<35:return
	var id=clampi(int(s[24]),0,4)
	var k=int(s[14+clampi(int(s[16]),0,1)])
	if k in MELEE_IDS126:
		var key="%d:%d"%[id,k]
		if key!=melee_ready126:
			melee_ready126=key
			# Load the eight relatively small sheets once at equip time,
			# not during the initial accepted strike; keep bounded cache.
			for sector in 8:_melee_atlas126(id,sector,k)
	else:melee_ready126=""
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
	var old=super(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	if s.size()<35:
		melee_weapon126=-1;return old
	# Existing death/ultimate/skill/roll/damage priority is unchanged.
	if attack_weapon in MELEE_IDS126 and int(s[14+clampi(int(s[16]),0,1)])==attack_weapon and attack_len>0. and attack_age>=0. and attack_age<attack_len and not attack_skill and not current_action in ["death","ultimate","skill","roll","damage"]:
		melee_weapon126=attack_weapon
		var pr=clampf(attack_age/attack_len,0.,.99999)
		melee_sample126=clampi(floori(pr*12.),0,11)
		current_action="melee"
		# Legacy body/metadata slots remain valid; native artwork uses 12
		# precise samples independently from the legacy 8-frame table.
		current_frame=26+clampi(floori(pr*8.),0,7)
		return current_frame
	melee_weapon126=-1;melee_sample126=0
	return old
func _use_melee126(id:int,frame:int,sector:int)->bool:
	return current_action=="melee" and melee_weapon126 in MELEE_IDS126 and frame>=26 and frame<34 and _melee_atlas126(id,sector,melee_weapon126)!=null
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
	if _use_melee126(id,frame,sector):
		var tex=_melee_atlas126(id,sector,melee_weapon126)
		var src=Rect2(melee_sample126*48,0,48,48)
		var target=Rect2(snap(p)-Vector2(24,32),Vector2(48,48))
		n.draw_texture_rect_region(tex,target,src,c,false,true)
		last_melee126={"hero":id,"sector":sector,"view":view_name(sector),"weapon":melee_weapon126,"sample":melee_sample126,"source":src,"target":target}
		return true
	return super(p,id,frame,sector,c)
func _frame_hand(id:int,frame:int,sector:int)->Vector2:
	if _use_melee126(id,frame,sector):
		return M126.HAND["%d:%s:%d"%[id,view_name(sector),melee_weapon126]][melee_sample126]
	return super(id,frame,sector)
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	var pose=super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	if pose.is_empty() or s.size()<35 or pose.get("action","")!="melee" or melee_weapon126 not in MELEE_IDS126:return pose
	var id=clampi(int(s[24]),0,4)
	var sector=int(pose.get("sector",facing_sector))
	var frame=int(pose.get("frame",26))
	if not _use_melee126(id,frame,sector):return pose
	var key="%d:%s:%d"%[id,view_name(sector),melee_weapon126]
	var q=snap(p);var f=melee_sample126
	var hand=snap(q+M126.HAND[key][f])
	var sup=snap(q+M126.SUPPORT[key][f])
	# Art poses and weapon atlas use the *actual* selected 8-view actor pose,
	# with the authored wrist swing offset. Native collision still uses its
	# continuous aim direction, unchanged.
	var attack_base=attack_dir.normalized() if attack_dir.length_squared()>.001 else Vector2.from_angle(sector*PI*.25)
	var d=attack_base.rotated(float(M126.ANGLE[key][f]))
	pose["hand"]=hand;pose["support_hand126"]=sup
	pose["weapon_dir"]=d;pose["draw_weapon"]=true;pose["behind"]=d.y<-.32
	pose["melee126_weapon"]=melee_weapon126;pose["melee126_frame"]=f
	pose["melee126_twohand"]=melee_weapon126 in [21,22,23,26]
	pose["weapon_attack126"]=f
	last_body["melee126_weapon"]=melee_weapon126;last_body["melee126_frame"]=f
	last_melee126["hand"]=hand;last_melee126["support"]=sup
	return pose


