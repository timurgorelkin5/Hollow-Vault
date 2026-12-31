extends "res://HeroAnim103.gd"
## 5 full artwork cels in 8 facing projections, not a color-only hit flash.
const HURT118=preload("res://HeroHurt118Frames.gd")
const HURT_ROOT118="res://Artwork/HeroHurt118/"
const HURT_DURATION118=5.0/12.0
var hurt_serial118:float=-1.
var hurt_age118:float=1.
var hurt_sector118:int=2
var hurt_active118:bool=false
var hurt_tex118:Dictionary={}
func _init(canvas:Node2D):
	super(canvas)
func reset():
	super()
	hurt_serial118=-1.;hurt_age118=1.;hurt_sector118=2;hurt_active118=false
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	super(dt,s,aim,moving,ud)
	if s.size()<40:
		hurt_active118=false
		return
	if s[39]!=hurt_serial118:
		hurt_serial118=s[39]
		hurt_age118=0. if hurt_serial118>0. and s[28]>.0001 else 1.
		hurt_sector118=move_sector103
	else:
		hurt_age118+=maxf(0.,dt)
	if s[20]>0. or s[34]>0. or (ud.size()>=13 and ud[5]>0.):
		hurt_age118=1.
	hurt_active118=hurt_age118<HURT_DURATION118
func hurt_frame118()->int:
	return clampi(floori(hurt_age118*12.),0,4)
func hurt_atlas118(id:int,sector:int)->Texture2D:
	var key="%d:%s"%[id,view_name(sector)]
	if not hurt_tex118.has(key):
		var path=HURT_ROOT118+"hero_%d_%s.png"%[id,view_name(sector)]
		if not ResourceLoader.exists(path):return null
		hurt_tex118[key]=load(path)
	return hurt_tex118[key]
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
	if hurt_active118 and frame>=56 and frame<=60:
		var t=hurt_atlas118(id,sector)
		if t!=null:
			n.draw_texture_rect_region(t,Rect2(snap(p)-Vector2(24,32),Vector2(48,48)),Rect2((frame-56)*48,0,48,48),c,false,true)
			return true
	return super(p,id,frame,sector,c)
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
	var old=super(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	if hurt_active118 and s.size()>=40 and s[20]<=0. and s[34]<=0.:
		current_action="damage";current_frame=56+hurt_frame118()
		return current_frame
	return old
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	if not hurt_active118 or s.size()<40 or s[20]>0. or s[34]>0.:
		return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	var id=clampi(int(s[24]),0,4)
	var sector=hurt_sector118
	var key="%d:%s"%[id,view_name(sector)]
	if not HURT118.HAND.has(key) or hurt_atlas118(id,sector)==null:
		return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
	current_action="damage";current_frame=56+hurt_frame118()
	facing_sector=sector
	face=-1. if sector in [3,4,5] else 1.
	var q=snap(p)
	for dy in range(-2,3):
		var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
		n.draw_rect(Rect2(q.x-r,q.y+5+dy,r*2+1,1),Color(0,0,0,.24))
	var tint=Color(1.05,1.05,1.05)
	_draw_for(q,id,current_frame,sector,tint)
	last_body={"p":q,"id":id,"frame":current_frame,"sector":sector,"color":tint}
	var sample=hurt_frame118()
	var hand=snap(q+HURT118.HAND[key][sample])
	var d=Vector2.from_angle(sector*PI*.25)
	var weapon_dir=d.rotated(.57*face)
	last_impact103={"serial":hurt_serial118,"sample":sample,"slot":current_frame,"sector":sector,"center":q,"remaining":maxf(0.,HURT_DURATION118-hurt_age118),"physical_remaining":s[38],"push":Vector2(s[36],s[37]),"hand":hand}
	return {"hand":hand,"weapon_dir":weapon_dir,"draw_weapon":true,"action":"damage","frame":current_frame,"aim":d,"sector":sector,"view":view_name(sector),"behind":weapon_dir.y<-.32,"hurt118_sample":sample}
