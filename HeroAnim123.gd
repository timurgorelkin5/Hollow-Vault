extends "res://HeroAnim118.gd"
## User-approved original signature-cast drawings: 12 native cels per hero/view.
## Gameplay timing, pulse hits, target direction, native stats remain authoritative.
const ULTIMATE_ROOT123="res://Artwork/HeroUltimateCels123/"
const ULTIMATE_CELS123=12
var ultimate_atlases123:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
func _ultimate_atlas123(id:int,sector:int)->Texture2D:
	var key="%d:%s"%[id,view_name(sector)]
	if not ultimate_atlases123.has(key):
		var path=ULTIMATE_ROOT123+"hero_%d_%s.png"%[id,view_name(sector)]
		if not ResourceLoader.exists(path):return null
		var t:Texture2D=load(path)
		if t==null or t.get_size()!=Vector2(576,48):return null
		ultimate_atlases123[key]=t
	return ultimate_atlases123[key]
func supply_ultimate123(id:int,sector:int,t:Texture2D):
	if t!=null and t.get_size()==Vector2(576,48):
		ultimate_atlases123["%d:%s"%[id,view_name(sector)]]=t
func _use_ultimate123(id:int,frame:int,sector:int)->bool:
	return current_action=="ultimate" and frame>=70 and frame<82 and _ultimate_atlas123(id,sector)!=null
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
	var old=super(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	if current_action=="ultimate" and ultimate.size()>=13 and ultimate[5]>0. and s.size()>=35:
		# Use the actual native ultimate progress, keeping each sequential authored pose.
		# Native damage/pulses and separate effects remain exclusively from the existing core.
		current_frame=70+clampi(floori(clampf(ultimate[6],0.,1.)*float(ULTIMATE_CELS123)),0,11)
		return current_frame
	return old
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
	if _use_ultimate123(id,frame,sector):
		var tex=_ultimate_atlas123(id,sector)
		# Legacy parent uses these fields to publish the drawn sector; keep
		# parent bookkeeping aligned with our replacement native artwork.
		ult_sector102=sector;ult_pose_sample102=frame-70
		last_ult102={"hero":id,"sector":sector,"view":view_name(sector),"frame":frame-70,"center":snap(p),"weapon_baked":true}
		# Artwork contacts ground at y43; pivot y36 preserves original y39 / y32 relation.
		n.draw_texture_rect_region(tex,Rect2(snap(p)-Vector2(24,36),Vector2(48,48)),Rect2((frame-70)*48,0,48,48),c,false,true)
		return true
	return super(p,id,frame,sector,c)
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	var pose=super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	if pose.is_empty() or s.size()<35 or pose.get("action","")!="ultimate":return pose
	var id=clampi(int(s[24]),0,4)
	var sector=int(pose.get("sector",facing_sector))
	var frame=int(pose.get("frame",70))
	if _use_ultimate123(id,frame,sector):
		# The special cast contains its own drawn signature weapon in hand:
		# no duplicate equipped weapon layer. Actual equipped slot is unchanged,
		# and normal draw immediately resumes on the following action.
		pose["draw_weapon"]=false
		pose["signature_ultimate123"]=true
		pose["ultimate123_frame"]=frame-70
		pose["ult102_frame"]=frame-70
		pose["sector"]=sector;pose["view"]=view_name(sector)
	return pose

