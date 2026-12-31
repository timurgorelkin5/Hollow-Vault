extends RefCounted
## Native one-draw thematic rubble/columns/organic formations. No rectangle
## material cutouts, runtime scaling, tiling seams or collision mutation.
const M=preload("res://ObstacleArt112Manifest.gd")
const ROOT="res://Artwork/ObstacleArt112/"
var host:Node2D
var active_b:int=-1
var tex:Texture2D
var trace:Array=[]
var missing:Dictionary={}
func _init(canvas:Node2D):
	host=canvas
func _atlas(b:int)->Texture2D:
	if b==active_b and tex!=null:return tex
	active_b=b;tex=null
	if b<0 or b>=10:return null
	var path=ROOT+"obstacle_%d.png"%b
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or t.get_width()!=M.WIDTH or t.get_height()!=M.HEIGHT:return null
	tex=t
	return tex
func reset_trace():
	trace.clear()
func _stamp(b:int,key:String,at:Vector2,physics_rect:Rect2,variant:int)->bool:
	var atlas=_atlas(b)
	if atlas==null or not M.SLOTS.has(key):
		if not missing.has(str(b)+":"+key):
			missing[str(b)+":"+key]=true
			push_error("Missing native obstacle112 region "+str(b)+":"+key)
		return false
	var source:Rect2i=M.SLOTS[key]
	var target=Rect2(at.round(),Vector2(source.size))
	# Exact integer pixel raster, source and destination sizes identical.
	host.draw_texture_rect_region(atlas,target,Rect2(source),Color.WHITE,false,true)
	if trace.size()<256:
		trace.append({"biome":b,"key":key,"source":Rect2(source),"target":target,
			"physics":physics_rect,"variant":variant})
	return true
func draw_obstacle(b:int,r:Rect2,seed:int,index:int)->bool:
	var w=roundi(r.size.x);var h=roundi(r.size.y)
	# Four distinct cels at native dimensions. Repeated arena sizes select
	# all four before repeating, even with the same room seed.
	var v=posmod(posmod(seed,2309)*37+index,4)
	return _stamp(b,"o:%d:%d:%d"%[w,h,v],r.position-Vector2(M.PAD,M.PAD),r,v)
func draw_cover(b:int,p:Vector2,kind:int,status:int,hp:float,id:int)->bool:
	kind=clampi(kind,0,2);status=clampi(status,0,2)
	var sz=Vector2(30,10) if status==1 else (Vector2(10,30) if status==2 else (Vector2(21,21) if kind==2 else Vector2(19,19)))
	var damage=2 if hp<.35 else (1 if hp<.75 else 0)
	var v=posmod(id,2)
	# Odd widths have a central pixel and sit exactly over the core center.
	var r=Rect2((p-sz*.5).round(),sz)
	return _stamp(b,"c:%d:%d:%d:%d"%[kind,status,damage,v],r.position-Vector2(M.PAD,M.PAD),r,v)
