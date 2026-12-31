extends "res://HeroAnim102.gd"
## Accepted native impact serial drives the approved preauthored damage cels.
## No extra sprite displacement: the Rust actor's true p is authoritative.
## Move input controls neutral facing; actual combat action controls attack facing.
const IMPACT_FRAMES103=[56,59,61]
const IMPACT_DURATION103=.22
const IMPACT_FPS103=12.
var aim_sector103:int=2
var move_sector103:int=2
var move_input103=Vector2.ZERO
var input_pending103=false
var hit_serial103:float=-1.
var hit_sample103:int=-1
var hit_cancelled103:bool=false
var last_impact103:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
func reset():
	super()
	aim_sector103=2;move_sector103=2;move_input103=Vector2.ZERO;input_pending103=false;hit_serial103=-1.;hit_sample103=-1;hit_cancelled103=false;last_impact103.clear()
func set_move_input103(v:Vector2):
	move_input103=v
	input_pending103=true
func _direction103(s:PackedFloat32Array,aim:Vector2,moving:bool):
	if aim.length_squared()>.001:
		aim_sector103=sector_for(aim,aim_sector103,.035)
	var v=move_input103 if input_pending103 else Vector2.ZERO
	if not input_pending103 and moving and observed:
		v=Vector2(s[0],s[1])-old_p
	if v.length_squared()>.001:
		move_sector103=sector_for(v,move_sector103,.035)
	input_pending103=false
	if s.size()>=35 and (s[34]>0. or roll_age<dash_total+.075):
		facing_sector=roll_sector
	else:
		facing_sector=move_sector103
	moving_lock=true
	face=-1. if facing_sector in [3,4,5] else 1.
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	if s.size()<35:return
	var previous_phase=walk_phase
	if not input_pending103 and moving and observed and s.size()>=35:
		set_move_input103(Vector2(s[0],s[1])-old_p)
	super(dt,s,aim,moving,ud)
	_direction103(s,aim,moving)
	if s.size()<40:
		hit_serial103=-1.;hit_sample103=-1;hit_cancelled103=false;last_impact103.clear()
		return
	# Physical push is not a walking step; keep the gait phase stable during
	# forced recoil without affecting input, movement, or native action timing.
	if s[38]>.0001:walk_phase=previous_phase
	if s[39]!=hit_serial103:
		hit_serial103=s[39];hit_sample103=-1;hit_cancelled103=false;last_impact103.clear()
	# The native dodge and ultimate retain their separately authored action.
	# A hit that was superseded by either must not play stale recovery later.
	if s[20]>0. or s[34]>0. or (ud.size()>=13 and ud[5]>0.):
		hit_cancelled103=true;hit_sample103=-1;last_impact103.clear()
	elif not hit_cancelled103 and hit_serial103>0. and s[28]>.0001:
		var elapsed=clampf(IMPACT_DURATION103-float(s[28]),0.,IMPACT_DURATION103)
		hit_sample103=maxi(hit_sample103,clampi(floori(elapsed*IMPACT_FPS103+.00001),0,2))
	else:
		hit_sample103=-1;last_impact103.clear()
func _impact103(s:PackedFloat32Array)->bool:
	return s.size()>=40 and hit_serial103==s[39] and hit_serial103>0. and hit_sample103>=0 and not hit_cancelled103 and s[28]>.0001 and s[20]<=0. and s[34]<=0. and not (ultimate.size()>=13 and ultimate[5]>0.)
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
	var old=super(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	if _impact103(s):
		current_action="damage"
		current_frame=IMPACT_FRAMES103[hit_sample103]
		return current_frame
	# Legacy damage fallback remains for old core versions. In new core an
	# interrupted hit is not a second fake flinch when rolling/ulti finishes.
	if s.size()>=40 and current_action=="damage":
		var without=s.duplicate();without[28]=0.
		return super(without,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	return old
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	if s.size()<35:return {}
	select_pose(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	var attack_action=current_action in ["melee","ranged","recoil","skill","ultimate"]
	if current_action=="roll":
		facing_sector=roll_sector
	elif not attack_action:
		facing_sector=move_sector103
	moving_lock=true
	var render_aim=aim if attack_action else Vector2.from_angle(facing_sector*PI*.25)
	var pose=super(s,p,render_aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	face=-1. if facing_sector in [3,4,5] else 1.
	if pose.is_empty() or not _impact103(s) or pose.get("action","")!="damage":
		last_impact103.clear()
		return pose
	# Body and physical grip both refer to the same existing authored slot;
	# unlike a whole-sprite transform, no body/weapon offset is invented.
	var center=snap(p)
	last_impact103={"serial":hit_serial103,"sample":hit_sample103,"slot":int(pose["frame"]),"sector":int(pose["sector"]),
		"center":center,"remaining":s[28],"physical_remaining":s[38],"push":Vector2(s[36],s[37]),"hand":pose["hand"]}
	pose["impact103_sample"]=hit_sample103
	return pose
