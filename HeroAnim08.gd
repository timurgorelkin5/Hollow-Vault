extends "res://HeroAnim07.gd"
## Eight real projection sprites with the same 88 authored timing slots.
## North/South are actual front/back and diagonal/profile assets have their
## own seven art layers; no front texture is twisted to imitate another view.
const DirectionFrames=preload("Hero08Frames.gd")
const DIRECTIONS=["right","front_right","front","front_left","left","back_left","back","back_right"]
const DIR_ROOT="res://Artwork/HeroCels08/"
var direction_atlases:Dictionary={}
var facing_sector=2
var movement_sector=2
var roll_sector=2
var moving_lock=false
var last_body:Dictionary={}
func _init(node:Node2D):
	super(node)
func reset():
	super()
	facing_sector=2;movement_sector=2;roll_sector=2;moving_lock=false;last_body.clear()
func supply_view(id:int,view:String,tex:Texture2D):
	if view=="front":
		supply(id,tex)
	else:direction_atlases[str(id)+":"+view]=tex
func sector_for(dir:Vector2,previous:int=-1,hysteresis:float=.105)->int:
	if dir.length_squared()<.001:return previous if previous>=0 else 2
	var angle=dir.angle()
	var next=posmod(roundi(angle/(PI*.25)),8)
	if previous>=0:
		var old_angle=previous*PI*.25
		var distance=absf(wrapf(angle-old_angle,-PI,PI))
		if distance<PI*.125+hysteresis:return previous
	return next
func view_name(sector:int)->String:
	return DIRECTIONS[posmod(sector,8)]
func _view_atlas(id:int,sector:int)->Texture2D:
	var view=view_name(sector)
	if view=="front":return _atlas(id)
	var key=str(id)+":"+view
	if direction_atlases.has(key):return direction_atlases[key]
	var path=DIR_ROOT+"hero_%d_%s.png"%[id,view]
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_width()!=528 or tex.get_height()!=384:return null
	direction_atlases[key]=tex
	return tex
func has_direction(id:int,sector:int)->bool:
	return _view_atlas(id,sector)!=null
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	if s.size()<35:return
	var p=Vector2(s[0],s[1])
	var delta=p-old_p if observed else Vector2.ZERO
	var was_dash=last_dash>0.
	super(dt,s,aim,moving,ud)
	var dash=s[34]>0.
	var real_motion=delta.length_squared()>.0004 and delta.length_squared()<484.
	if dash:
		if not was_dash:
			roll_sector=sector_for(delta if real_motion else aim,-1)
		facing_sector=roll_sector
		moving_lock=true
	elif roll_age<dash_total+.075:
		facing_sector=roll_sector;moving_lock=true
	elif moving:
		if real_motion:movement_sector=sector_for(delta,movement_sector)
		elif not moving_lock:movement_sector=facing_sector
		facing_sector=movement_sector;moving_lock=true
	else:
		moving_lock=false
		facing_sector=sector_for(aim,facing_sector)
	face=-1. if facing_sector in [3,4,5] else 1.
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
	var tex=_view_atlas(id,sector)
	if tex==null:return false
	n.draw_texture_rect_region(tex,Rect2(snap(p)-Vector2(24,32),Vector2(48,48)),Rect2((frame%11)*48,int(frame/11)*48,48,48),c,false,true)
	return true
func _body(p:Vector2,id:int,frame:int,dir:float,c:Color)->bool:
	# Override the old body helper so inherited Ren's real blink echo uses
	# the chosen actual orientation, never the default front sprite.
	return _draw_for(p,id,frame,facing_sector,c)
func echo_sector(p:Vector2,id:int,sector:int,life:float)->bool:
	return _draw_for(p,id,current_frame,sector,Color(.54,.69,.78,clampf(life,0,1)*.27))
func echo(p:Vector2,id:int,dir:float,life:float)->bool:
	return echo_sector(p,id,facing_sector,life)
func display_pose(p:Vector2,id:int,time:float,moving:bool,direction:Vector2)->Dictionary:
	var frame=(8+posmod(int(time*9.0),8)) if moving else posmod(int(time*6.0),8)
	var sector=sector_for(direction,-1)
	var q=snap(p);id=clampi(id,0,4)
	var col=Color(1.05,1.05,1.05)
	if not _draw_for(q,id,frame,sector,col):return {}
	last_body={"p":q,"id":id,"frame":frame,"sector":sector,"color":col}
	var hand=snap(q+_frame_hand(id,frame,sector))
	var d=Vector2.from_angle(sector*PI*.25)
	var sign=-1. if sector in [3,4,5] else 1.
	var weapon_dir=d.rotated(-.50*sign)
	return {"hand":hand,"weapon_dir":weapon_dir,"behind":weapon_dir.y<-.32,"sector":sector}
func display_direction(p:Vector2,id:int,time:float,moving:bool,direction:Vector2)->bool:
	var frame=(8+posmod(int(time*9.0),8)) if moving else posmod(int(time*6.0),8)
	var sector=sector_for(direction,-1)
	return _draw_for(p,clampi(id,0,4),frame,sector,Color(1.05,1.05,1.05))
func display(p:Vector2,id:int,time:float,moving:bool,dir:float)->bool:
	return display_direction(p,id,time,moving,Vector2(dir if absf(dir)>.01 else 1.,0.))
func _frame_hand(id:int,frame:int,sector:int)->Vector2:
	var view=view_name(sector)
	if view=="front":return Vector2(Frames.HAND[id][frame])
	var key=str(id)+":"+view
	if DirectionFrames.HAND.has(key):return Vector2(DirectionFrames.HAND[key][frame])
	return Vector2.ZERO
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	if s.size()<35:return {}
	var id=clampi(int(s[24]),0,4)
	var frame=select_pose(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	var d=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
	if current_action in ["skill","melee"]:d=attack_dir.normalized() if attack_dir.length_squared()>.001 else d
	if current_action=="ultimate" and ultimate.size()>=13:
		var ud=Vector2(ultimate[7],ultimate[8])
		if ud.length_squared()>.001:d=ud.normalized()
	# Moving characters always face the actual walking vector, even while
	# shooting in a different direction. The hand remains independently aimed.
	if current_action=="roll":
		facing_sector=roll_sector
	elif not moving_lock and not moving:
		facing_sector=sector_for(d,facing_sector)
	var sector=facing_sector
	if _view_atlas(id,sector)==null:return {}
	var q=snap(p)
	for dy in range(-2,3):
		var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
		n.draw_rect(Rect2(q.x-r,q.y+5+dy,r*2+1,1),Color(0,0,0,.24))
	var tint=Color(1.05,1.05,1.05)
	if s[28]>0:tint=tint.lerp(Color(1.5,1.24,1.22),clampf(s[28]/.22,0,1))
	_draw_for(q,id,frame,sector,tint)
	last_body={"p":q,"id":id,"frame":frame,"sector":sector,"color":tint}
	var h=_frame_hand(id,frame,sector)
	var sign= -1. if sector in [3,4,5] else 1.
	if sector==6 and h.x<0:sign=-1.
	var offset=float(Frames.ANGLE[id][frame])
	var weapon_dir=d.rotated(offset*sign)
	if current_action=="roll":weapon_dir=Vector2.from_angle(sector*PI*.25+offset*sign)
	# If weapon points away into the back half of the screen it belongs
	# under body pixels; the caller re-paints this exact opaque pose after it.
	var behind=weapon_dir.y<-.32
	return {"hand":snap(q+h),"weapon_dir":weapon_dir,"draw_weapon":bool(Frames.WEAPON[id][frame]),"action":current_action,"frame":frame,"aim":d,"sector":sector,"view":view_name(sector),"behind":behind}
func redraw_last_body():
	if last_body.is_empty():return
	_draw_for(last_body["p"],int(last_body["id"]),int(last_body["frame"]),int(last_body["sector"]),last_body["color"])