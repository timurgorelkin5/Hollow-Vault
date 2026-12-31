extends RefCounted
## Independently rasterized original native pixel cels. No runtime rotation/scaling.
const ROOT129="res://Artwork/RangedFX129/"
const FIRST129=27
const LAST129=50
const CELL129=64
const COUNT129=12
const DIRECTIONS129=16
var n:Node2D
var textures129:Dictionary={}
var last_draw129:Dictionary={}
func _init(canvas:Node2D):
	n=canvas
func _atlas129(id:int,kind:String)->Texture2D:
	if id<FIRST129 or id>LAST129:return null
	var key=kind+"_"+str(id)
	if textures129.has(key):return textures129[key]
	var path=ROOT129+key+".png"
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	var dirs=1 if kind=="hit" else DIRECTIONS129
	if tex==null or tex.get_size()!=Vector2(CELL129*COUNT129,CELL129*dirs):return null
	textures129[key]=tex
	return tex
func angle129(v:Vector2)->int:
	if not v.is_finite() or v.length_squared()<.0001:return 0
	return posmod(roundi(v.angle()*DIRECTIONS129/TAU),DIRECTIONS129)
func flight_frame129(clock:float)->int:
	return posmod(floori(maxf(0.,clock)*12.),COUNT129)
func event_frame129(life:float,total:float)->int:
	if life<=0. or total<=0.:return -1
	return clampi(floori(clampf(1.-life/total,0.,.99999)*COUNT129),0,COUNT129-1)
func _draw129(id:int,kind:String,p:Vector2,a:int,f:int)->bool:
	if f<0 or not p.is_finite():return false
	var tex=_atlas129(id,kind)
	if tex==null:return false
	var source=Rect2(f*CELL129,a*CELL129,CELL129,CELL129)
	var target=Rect2(p.round()-Vector2(32.,32.),Vector2(CELL129,CELL129))
	n.draw_texture_rect_region(tex,target,source,Color.WHITE,false,true)
	last_draw129={"id":id,"kind":kind,"frame":f,"sector":a,"source":source,"target":target}
	return true
func draw_projectile(id:int,p:Vector2,v:Vector2,clock:float)->bool:
	return _draw129(id,"projectile",p,angle129(v),flight_frame129(clock))
func draw_hit(id:int,p:Vector2,life:float,total:float)->bool:
	return _draw129(id,"hit",p,0,event_frame129(life,total))
func draw_muzzle(id:int,p:Vector2,q:Vector2,life:float,total:float)->bool:
	return _draw129(id,"muzzle",p,angle129(q-p),event_frame129(life,total))
