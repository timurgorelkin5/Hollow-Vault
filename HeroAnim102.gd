extends "res://HeroAnim091.gd"
## Gameplay only. The native core still activates, moves, aims, deals damage
## and advances every combat tick. A new complete native body+signature
## weapon sprite is selected at exactly 12Hz from actual elapsed ult time.
const ULT_ROOT102="res://Artwork/HeroUlt102/"
const ULT_FRAMES102=[26,21,32,15,19]
const ULT_FPS102=12.0
const ULT_CELL102=Vector2(64,64)
const ULT_PIVOT102=Vector2(32,40)
const ULT_COLS102=8
var ult_textures102:Dictionary={}
var ult_cache_hero102:int=-1
var ult_index102:int=0
var ult_serial102:float=-1.
var ult_elapsed102:float=0.
var ult_sector102:int=-1
var ult_pose_sample102:int=-1
var last_ult102:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
func reset():
	super()
	ult_index102=0;ult_serial102=-1.;ult_elapsed102=0.;ult_sector102=-1;ult_pose_sample102=-1
	last_ult102.clear()
func _valid_ult102(id:int,tex:Texture2D)->bool:
	return tex!=null and id>=0 and id<5 and tex.get_width()==int(ULT_CELL102.x)*ULT_COLS102 and tex.get_height()==int(ULT_CELL102.y)*ceili(float(ULT_FRAMES102[id])/ULT_COLS102)
func _ult_atlas102(id:int,sector:int)->Texture2D:
	var key=str(id)+":"+view_name(sector)
	if ult_textures102.has(key):
		var got:Texture2D=ult_textures102[key]
		return got if _valid_ult102(id,got) else null
	var path=ULT_ROOT102+"hero_%d_%s.png"%[id,view_name(sector)]
	if not ResourceLoader.exists(path):return null
	var tex=load(path) as Texture2D
	if not _valid_ult102(id,tex):return null
	ult_textures102[key]=tex
	return tex
func supply_ult102(id:int,sector:int,tex:Texture2D)->bool:
	if not _valid_ult102(id,tex):return false
	ult_textures102[str(id)+":"+view_name(sector)]=tex
	return true
func _prepare_ult102(id:int):
	if id==ult_cache_hero102:return
	ult_cache_hero102=id
	for key in ult_textures102.keys():
		if not str(key).begins_with(str(id)+":"):ult_textures102.erase(key)
	# At normal play entry (not at the cast) load selected hero's 8 small
	# native directional sheets, then the active cast performs no disk I/O.
	for sector in range(8):_ult_atlas102(id,sector)
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	if s.size()>=25:_prepare_ult102(clampi(int(s[24]),0,4))
	super(dt,s,aim,moving,ud)
	if ud.size()<13 or ud[5]<=0.:
		ult_index102=0;ult_elapsed102=0.;ult_serial102=-1.;ult_sector102=-1;ult_pose_sample102=-1;last_ult102.clear()
		return
	var id=clampi(int(ud[4]),0,4)
	var elapsed=clampf(float(ud[3])-float(ud[2]),0.,maxf(0.,float(ud[3])))
	# The native [6] progress is authoritative too and avoids tiny countdown
	# accumulation errors; no artificial animation clock or cast freeze.
	var logical=clampf(float(ud[6]),0.,1.)*float(ud[3])
	elapsed=maxf(elapsed,logical)
	if ult_serial102!=ud[10]:
		ult_serial102=ud[10];ult_index102=0;ult_elapsed102=0.;ult_sector102=-1;ult_pose_sample102=-1
	ult_elapsed102=maxf(ult_elapsed102,elapsed)
	var next=clampi(floori(ult_elapsed102*ULT_FPS102+.00001),0,ULT_FRAMES102[id]-1)
	ult_index102=maxi(ult_index102,next)
func _new_ult102(id:int,frame:int,sector:int)->bool:
	return current_action=="ultimate" and frame>=70 and frame<82 and ultimate.size()>=13 and ultimate[5]>0. and int(ultimate[4])==id and _ult_atlas102(id,sector)!=null
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
	if not _new_ult102(id,frame,sector):return super(p,id,frame,sector,c)
	var actual=clampi(ult_index102,0,ULT_FRAMES102[id]-1)
	# Direction and posture switch on the same true 12Hz sample; actual
	# continuous aim and movement remain authoritative in the core.
	if ult_sector102<0 or ult_pose_sample102!=actual:
		ult_sector102=sector;ult_pose_sample102=actual
	var tex=_ult_atlas102(id,ult_sector102)
	if tex==null:return super(p,id,frame,sector,c)
	var source=Rect2((actual%ULT_COLS102)*64,floori(float(actual)/float(ULT_COLS102))*64,64,64)
	var target=Rect2(snap(p)-ULT_PIVOT102,ULT_CELL102)
	# One complete native artwork draw, real actor ground/center unchanged.
	# Its signature weapon is already at the animated actual hand grip.
	n.draw_texture_rect_region(tex,target,source,c,false,true)
	last_ult102={"hero":id,"sector":ult_sector102,"view":view_name(ult_sector102),"frame":actual,
		"elapsed":ult_elapsed102,"serial":ult_serial102,"source":source,"target":target,
		"center":snap(p),"weapon_baked":true}
	return true
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	var pose=super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	if pose.is_empty() or pose.get("action","")!="ultimate":return pose
	var id=clampi(int(s[24]),0,4)
	var sector=int(pose.get("sector",facing_sector))
	var legacy=int(pose.get("frame",70))
	if not _new_ult102(id,legacy,sector):return pose
	# Don't paste the old equipped weapon/finger patch over a signature
	# ultimate pose. Equipped normal combat weapon resumes after native ult.
	pose["draw_weapon"]=false
	pose["ult102_frame"]=ult_index102
	pose["ult102_baked_weapon"]=true
	pose["sector"]=ult_sector102;pose["view"]=view_name(ult_sector102)
	last_body["sector"]=ult_sector102
	last_body["ult102_frame"]=ult_index102
	return pose

