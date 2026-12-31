extends RefCounted
## Only the actual native weapon packet selects a distinct authored bank.
## All assets are 64 logical pixels, 12 separate native cels × 16 directions.
## No projectile physics, skill, ultimate, or hostile-reflection semantics.
const ROOT1211="res://Artwork/LegacyProjectile1211/"
const IDS1211=[1,2,5,6,7,8,9,10,11,12,14,15,17,19,20]
const FRAMES1211=12
const DIRECTIONS1211=16
const CELL1211=64
var n:Node2D
var tex:Dictionary={}
var trace:Dictionary={}
var draws1211:int=0
func _init(canvas:Node2D):n=canvas
static func key1211(id:int,variant:int)->String:
	if variant<0:return "" # reflected hostile art has already been consumed
	if id==47 and variant==93:return "47_child"
	if id not in IDS1211:return ""
	if id==14:
		if variant==1:return "14_child"
		if variant>=20 and variant<=23:return "14"
		return ""
	if id==15:
		if variant==2:return "15_child"
		if variant>=10 and variant<=13:return "15"
		return ""
	if id==20 and variant==91:return "20_charge"
	if id==19:return "19" if variant==90 else ""
	return str(id) if variant==80 else ""
func _atlas1211(key:String)->Texture2D:
	if tex.has(key):return tex[key]
	var path:String=ROOT1211+"projectile_"+key+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=Vector2i(CELL1211*FRAMES1211,CELL1211*DIRECTIONS1211):return null
	tex[key]=t
	return t
func draw_projectile(id:int,variant:int,p:Vector2,v:Vector2,clock:float)->bool:
	var key:String=key1211(id,variant)
	if key.is_empty() or not p.is_finite():return false
	var t:Texture2D=_atlas1211(key)
	if t==null:return false
	var f:int=posmod(floori(maxf(0.,clock)*12.),FRAMES1211)
	var dir:int=posmod(roundi(v.angle()*DIRECTIONS1211/TAU),DIRECTIONS1211) if v.is_finite() and v.length_squared()>.0001 else 0
	var target:=Rect2(p.round()-Vector2(32.,32.),Vector2(CELL1211,CELL1211))
	var source:=Rect2(f*CELL1211,dir*CELL1211,CELL1211,CELL1211)
	n.draw_texture_rect_region(t,target,source,Color.WHITE,false,true)
	trace={"id":id,"variant":variant,"key":key,"direction":dir,"frame":f,"source":source,"target":target}
	draws1211+=1
	return true

