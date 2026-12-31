extends RefCounted
## Pixel-exact standalone preparation poses. Phase and timing are read from
## the actual native enemy; no gameplay mutation or synthetic attack.
const CELL1212:=Vector2(64,64)
const PIVOT1212:=Vector2(32,46)
const FPS1212:float=12.
var cache:Dictionary={}
var trace:Dictionary={}
func reset():
	trace.clear()
func texture1212(b:int,k:int)->Texture2D:
	if b<4 or b>9 or k<0 or k>2:return null
	var key:int=b*3+k
	if cache.has(key):return cache[key]
	var path:String="res://Artwork/EnemyWindup1212/enemy_windup_%d_%d.png"%[b,k]
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_size()!=Vector2(768,512):return null
	cache[key]=tex
	return tex
func draw1212(n:Node2D,p:Vector2,b:int,k:int,dir:int,frame:int)->bool:
	var tex=texture1212(b,k)
	if tex==null:return false
	var f:int=clampi(frame,0,11);var d:int=posmod(dir,8)
	var src:=Rect2(Vector2(f*64,d*64),CELL1212)
	var dst:=Rect2(p.round()-PIVOT1212,CELL1212)
	n.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
	trace={"path":tex.resource_path,"b":b,"k":k,"direction":d,"frame":f,"source":src,"position":p,"dest":dst,"pivot":PIVOT1212}
	return true

