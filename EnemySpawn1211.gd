extends RefCounted
## Pixel-exact standalone emergence bank. A native actor is already present
## while these 12 independently rasterized anatomy/effect poses play.
const CELL1211:=Vector2(64,64)
const PIVOT1211:=Vector2(32,46)
const FPS1211:float=12.
const DURATION1211:float=1.
var cache:Dictionary={}
var trace:Dictionary={}
func reset():
	trace.clear()
func texture1211(b:int,k:int)->Texture2D:
	if b<4 or b>9 or k<0 or k>2:return null
	var key:int=b*3+k
	if cache.has(key):return cache[key]
	var path:String="res://Artwork/EnemySpawn1211/enemy_spawn_%d_%d.png"%[b,k]
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_size()!=Vector2(768,512):return null
	cache[key]=tex
	return tex
func draw1211(n:Node2D,p:Vector2,b:int,k:int,dir:int,frame:int)->bool:
	var tex=texture1211(b,k)
	if tex==null:return false
	var f:int=clampi(frame,0,11);var d:int=posmod(dir,8)
	var src:=Rect2(Vector2(f*64,d*64),CELL1211)
	var dst:=Rect2(p.round()-PIVOT1211,CELL1211)
	n.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
	trace={"path":tex.resource_path,"b":b,"k":k,"direction":d,"frame":f,"source":src,"position":p,"dest":dst,"pivot":PIVOT1211}
	return true

