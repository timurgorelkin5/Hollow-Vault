extends "res://HeroAnim08.gd"
## 0.9: independent 20-frame articulated roll bank; all existing 88 action slots remain unchanged.
const RollData09=preload("HeroRoll09Frames.gd")
const ROLL_ROOT09="res://Artwork/HeroRollCels09/"
var roll_textures09:Dictionary={}
var roll_index09:int=0
var roll_prev09:bool=false
func _init(node:Node2D):
    super(node)
func reset():
    super()
    roll_index09=0;roll_prev09=false
func supply_roll(id:int,sector:int,tex:Texture2D):
    roll_textures09[str(id)+":"+view_name(sector)]=tex
func _roll_atlas09(id:int,sector:int)->Texture2D:
    var key=str(id)+":"+view_name(sector)
    if roll_textures09.has(key):return roll_textures09[key]
    var path=ROLL_ROOT09+"hero_%d_%s.png"%[id,view_name(sector)]
    if not ResourceLoader.exists(path):return null
    var tex:Texture2D=load(path)
    if tex==null or tex.get_width()!=480 or tex.get_height()!=96:return null
    roll_textures09[key]=tex
    return tex
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
    if s.size()<35:return
    var dash=s[34]>0.
    if dash and not roll_prev09:roll_index09=0
    roll_prev09=dash
    var old_phase09=walk_phase
    var travel09=Vector2(s[0],s[1]).distance_to(old_p) if observed else 0.
    super(dt,s,aim,moving,ud)
    # Deliberate native gait: about 2.5–3× slower frame advancement than the old
    # distance factor, independent of movement speed or damage timing.
    if actual_moving and travel09<22.:
        walk_phase=fposmod(old_phase09+travel09*.14,8.)
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
    var legacy=super(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
    if current_action=="roll":
        # Derive from the core's observed dash duration (0.27 s in 0.9),
        # not a second fake animation timer. A final recovery blends into standing.
        var total=maxf(.01,dash_total+.075)
        var elapsed=maxf(roll_age,dash_total-s[34]) if s[34]>0. else maxf(dash_total,roll_age)
        var next=clampi(int(elapsed/total*20.),0,19)
        roll_index09=maxi(roll_index09,next)
    else:
        roll_index09=0
    if current_action=="idle":
        current_frame=posmod(int(clock*4.5),8);legacy=current_frame
    return legacy
func _use_roll09(id:int,frame:int,sector:int)->bool:
    return current_action=="roll" and frame>=16 and frame<26 and _roll_atlas09(id,sector)!=null
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
    if _use_roll09(id,frame,sector):
        var tex=_roll_atlas09(id,sector)
        var r=roll_index09
        n.draw_texture_rect_region(tex,Rect2(snap(p)-Vector2(24,32),Vector2(48,48)),Rect2((r%10)*48,int(r/10)*48,48,48),c,false,true)
        return true
    return super(p,id,frame,sector,c)
func _frame_hand(id:int,frame:int,sector:int)->Vector2:
    if _use_roll09(id,frame,sector):
        return Vector2(RollData09.HAND[str(id)+":"+view_name(sector)][roll_index09])
    return super(id,frame,sector)
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
    var pose=super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
    if pose.is_empty() or pose.get("action","")!="roll":return pose
    var id=clampi(int(s[24]),0,4)
    var sector=int(pose.get("sector",facing_sector))
    var frame=int(pose.get("frame",16))
    if not _use_roll09(id,frame,sector):return pose
    var k=str(id)+":"+view_name(sector)
    var h=Vector2(RollData09.HAND[k][roll_index09])
    var sign09=-1. if sector in [3,4,5] else 1.
    if sector==6 and h.x<0:sign09=-1.
    var d=Vector2.from_angle(sector*PI*.25+float(RollData09.ANGLE[k][roll_index09])*sign09)
    pose["hand"]=snap(p+h)
    pose["draw_weapon"]=bool(RollData09.WEAPON[k][roll_index09])
    pose["weapon_dir"]=d
    pose["behind"]=d.y<-.32
    pose["roll09_frame"]=roll_index09
    return pose

func display_pose(p:Vector2,id:int,time:float,moving:bool,direction:Vector2)->Dictionary:
    return super(p,id,time*(.82 if moving else .75),moving,direction)
func display_direction(p:Vector2,id:int,time:float,moving:bool,direction:Vector2)->bool:
    return super(p,id,time*(.82 if moving else .75),moving,direction)