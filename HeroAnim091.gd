extends "res://HeroAnim09.gd"
## Physically held weapons: active attacks turn the authored body projection toward the
## attack only while actual arm animation runs. Ordinary movement still follows real travel.
const Kain091=preload("Kain091Frames.gd")
const Ranged091=preload("Ranged091Frames.gd")
func _init(canvas:Node2D):
    super(canvas)
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
    # Katana uses the actual melee action timing, never a firearm recoil frame.
    var vs=s
    if s.size()>=35:
        var k=14+clampi(int(s[16]),0,1)
        if int(s[k])==16:
            vs=s.duplicate();vs[k]=0
    return super(vs,aim,moving,attack_age,attack_len,attack_skill,0 if attack_weapon==16 else attack_weapon,recoil_age)
func _frame_hand(id:int,frame:int,sector:int)->Vector2:
    if frame>=34 and frame<48:
        return Vector2(Ranged091.HAND[str(id)+":"+view_name(sector)][frame-34])
    if id==0:
        var view=view_name(sector)
        if _use_roll09(id,frame,sector):return Vector2(Kain091.ROLL_HAND[view][roll_index09])
        return Vector2(Kain091.BODY_HAND[view][frame])
    return super(id,frame,sector)
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
    if s.size()<35:return {}
    select_pose(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
    var old_lock=moving_lock
    var act=current_action
    # Physical upper body / grip aligns to attacks, not arbitrary opposite movement aim.
    # Roll retains the locked direction, and idle/walk continue the original directional logic.
    if act in ["melee","ranged","recoil","skill","ultimate","reload"]:
        var d=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
        if act in ["melee","skill","ranged","recoil"] and attack_dir.length_squared()>.001:d=attack_dir.normalized()
        if act=="ultimate" and ultimate.size()>=13:
            var u=Vector2(ultimate[7],ultimate[8])
            if u.length_squared()>.001:d=u.normalized()
        facing_sector=sector_for(d,facing_sector,.035);moving_lock=true
    var render_aim=attack_dir if act in ["ranged","recoil"] and attack_dir.length_squared()>.001 else aim
    var result=super(s,p,render_aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
    moving_lock=old_lock
    if result.is_empty():return result
    var id=clampi(int(s[24]),0,4)
    var sector=int(result["sector"])
    var act09:String=result["action"]
    var view=view_name(sector)
    var sign091=-1. if sector in [3,4,5] else 1.
    var f091=int(result["frame"])
    if f091>=34 and f091<48:
        var k=str(id)+":"+view
        var hand=Vector2(Ranged091.HAND[k][f091-34])
        if sector==6 and hand.x<0:sign091=-1.
        var d=Vector2(result.get("aim",Vector2.RIGHT)).rotated(float(Ranged091.ANGLE[k][f091-34])*sign091)
        result["hand"]=snap(p+hand)
        result["weapon_dir"]=d
        result["draw_weapon"]=true
        result["behind"]=d.y<-.32
    elif id==0:
        var f=int(result["frame"])
        var r=int(result.get("roll09_frame",-1))
        var hand=Vector2(Kain091.ROLL_HAND[view][r] if r>=0 else Kain091.BODY_HAND[view][f])
        if sector==6 and hand.x<0:sign091=-1.
        var off=float(Kain091.ROLL_ANGLE[view][r] if r>=0 else Kain091.BODY_ANGLE[view][f])*sign091
        var d=Vector2(result.get("aim",Vector2.RIGHT))
        if act09 in ["walk","roll"]:d=Vector2.from_angle(sector*PI/4.)
        d=d.rotated(off)
        result["hand"]=snap(p+hand)
        result["weapon_dir"]=d
        result["draw_weapon"]=bool(Kain091.ROLL_WEAPON[view][r] if r>=0 else Kain091.BODY_WEAPON[view][f])
        result["behind"]=d.y<-.32
    elif act09=="walk":
        var d=Vector2.from_angle(sector*PI/4.)
        var f=int(result["frame"])
        var off=float(Frames.ANGLE[id][f])*sign091
        result["weapon_dir"]=d.rotated(off)
        result["behind"]=result["weapon_dir"].y<-.32
    return result
