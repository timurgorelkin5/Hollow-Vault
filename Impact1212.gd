extends RefCounted
## Separately rasterized impact cels, source-native logical pixel dimensions.
const ROOT="res://Artwork/Impact1212/"
const CELL=40
const FRAMES=12
const DIRS=8
var n:Node2D
var atlases:Dictionary={}
var cache_order:Array[int]=[]
var trace:Dictionary={}
func _init(canvas:Node2D):n=canvas
static func decode(k:int)->Vector2i:
	if k>=300 and k<404:return Vector2i(k-300,0)
	if k>=420 and k<524:return Vector2i(k-420,1)
	if k>=540 and k<580:return Vector2i(k-540+64,2)
	if k>=580 and k<620:return Vector2i(k-580+64,3)
	return Vector2i(-1,-1)
func _atlas(key:int)->Texture2D:
	if atlases.has(key):
		cache_order.erase(key);cache_order.append(key);return atlases[key]
	if key<0 or (key>55 and key<64) or key>103:return null
	var f=ROOT+"impact_%d.png"%key
	if not ResourceLoader.exists(f):return null
	var t:Texture2D=load(f)
	if t==null or Vector2i(t.get_size())!=Vector2i(CELL*FRAMES,CELL*DIRS*(4 if key>=64 else 2)):return null
	if cache_order.size()>=20:atlases.erase(cache_order.pop_front())
	atlases[key]=t;cache_order.append(key)
	return t
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float)->bool:
	var decoded=decode(k)
	if decoded.x<0 or life<=0. or total<=0. or not p.is_finite():return false
	var t=_atlas(decoded.x)
	if t==null:return false
	var dir=(q-p)
	var a=posmod(roundi(dir.angle()*DIRS/TAU),DIRS) if dir.is_finite() and dir.length_squared()>.0001 else 0
	var f=clampi(floori(maxf(0.,total-life)*12.+.00001),0,11)
	var source=Rect2(f*CELL,(decoded.y*DIRS+a)*CELL,CELL,CELL)
	var target=Rect2(p.round()-Vector2(20,20),Vector2(CELL,CELL))
	n.draw_texture_rect_region(t,target,source,Color.WHITE,false,true)
	trace={"key":decoded.x,"mode":decoded.y,"dir":a,"frame":f,"source":source,"target":target}
	return true


