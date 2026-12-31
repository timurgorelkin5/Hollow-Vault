extends RefCounted
# Decorative native tutorial furniture. No fake collisions, targets, interactables or gameplay changes.
# Art uses actual approved refuge furniture and independently redrawn anatomy/12Hz prop cels.
const ROOT="res://Artwork/Tutorial1214/"
const SIZE={"lantern":Vector2i(40,56),"dummy":Vector2i(64,68),"target":Vector2i(64,68),"rack":Vector2i(72,62),"rug":Vector2i(132,86),"plaque":Vector2i(82,62),"rune":Vector2i(72,48)}
const PIVOT={"lantern":Vector2(20,40),"dummy":Vector2(32,57),"target":Vector2(32,57),"rack":Vector2(36,56),"rug":Vector2(66,43),"plaque":Vector2(41,58),"rune":Vector2(36,24)}
var canvas:Node2D
var textures:Dictionary={}
var trace:Array=[]
func _init(host:Node2D)->void:
	canvas=host
func _tex(name:String)->Texture2D:
	if textures.has(name):return textures[name] as Texture2D
	var path=ROOT+"tutorial_"+name+".png"
	var tex:Texture2D=load(path) as Texture2D if ResourceLoader.exists(path) else null
	if tex==null and FileAccess.file_exists(path):
		var image=Image.load_from_file(path)
		if image!=null and not image.is_empty():tex=ImageTexture.create_from_image(image)
	var cell:Vector2i=SIZE[name]
	if tex!=null and tex.get_width()==cell.x*12 and tex.get_height()==cell.y*(11 if name=="plaque" else 1):
		textures[name]=tex
		return tex
	return null
func _sprite(name:String,p:Vector2,frame:int,row:int=0)->void:
	var tex=_tex(name)
	if tex==null:return
	var cell=Vector2(SIZE[name]);var src=Rect2(Vector2(posmod(frame,12),row)*cell,cell)
	var dst=Rect2(p.round()-PIVOT[name],cell)
	canvas.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
	trace.append({"name":name,"frame":posmod(frame,12),"row":row,"source":src,"dest":dst})
func draw_floor(stage:int,data:PackedInt32Array,player:Vector2,clock:float)->void:
	trace.clear()
	if stage<0 or stage>10 or canvas==null:return
	var frame=int(floor(clock*12.0))
	# Fixed wall-side placements, not at native tutorial target (425,188), shop/chest or authentic player spawns.
	# Rugs are purely ground-plane; all display props are at edges, never draw fake collision/loot in the action lane.
	_sprite("rug",Vector2(130,131),frame)
	_sprite("lantern",Vector2(78,119),frame)
	_sprite("lantern",Vector2(561,119),frame+6)
	_sprite("plaque",Vector2(523,126),frame+2,stage)
	if stage in [0,3]:_sprite("dummy",Vector2(129,122),frame+3)
	elif stage in [1,2,4,5,6,7,8]:_sprite("rack",Vector2(129,122),frame+3)
	if stage in [0,1,2]:_sprite("target",Vector2(204,119),frame+5)
	if stage in [4,9,10]:_sprite("rune",Vector2(509,264),frame+1)
func draw_foreground(stage:int,data:PackedInt32Array,player:Vector2,clock:float)->void:
	pass
