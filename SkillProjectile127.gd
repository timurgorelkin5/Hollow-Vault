extends RefCounted
## F skill projectile bank, visual tags only. No bullets are emitted here.
## Every direction & temporal cel is independently rasterized at native scale.
const ROOT127="res://Artwork/SkillProjectile127/"
const SIZES127={72:48,73:32,74:40}
const FRAMES127:int=12
const DIRECTIONS127:int=16
var n:Node2D
var textures:Dictionary={}
var failed:Dictionary={}
func _init(canvas:Node2D):
	n=canvas
func _bank127(variant:int)->Texture2D:
	if not SIZES127.has(variant):return null
	if textures.has(variant):return textures[variant]
	if failed.has(variant):return null
	var path:String=ROOT127+"skill_%d.png"%variant
	var cell:int=int(SIZES127[variant])
	var t:Texture2D=load(path) if ResourceLoader.exists(path) else null
	if t==null or Vector2i(t.get_size())!=Vector2i(cell*FRAMES127,cell*DIRECTIONS127):
		failed[variant]=true
		return null
	textures[variant]=t
	return t
func prepare()->void:
	for id in SIZES127:_bank127(int(id))
func draw_projectile(variant:int,p:Vector2,v:Vector2,clock:float)->bool:
	if not SIZES127.has(variant):return false
	var t:Texture2D=_bank127(variant)
	if t==null:return false
	var cell:int=int(SIZES127[variant])
	var d:int=posmod(roundi(v.angle()/TAU*DIRECTIONS127),DIRECTIONS127) if v.length_squared()>.001 else 0
	var f:int=posmod(floori(maxf(0.,clock)*12.),FRAMES127)
	var size:=Vector2(cell,cell)
	n.draw_texture_rect_region(t,Rect2(p.round()-size*.5,size),Rect2(f*cell,d*cell,cell,cell),Color.WHITE,false,true)
	return true

