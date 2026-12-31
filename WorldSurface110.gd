extends RefCounted
## Seam-free native single-raster room with original-theme irregular raised stonework.
## Opening gates restores exact original floor texels; collision stays in VaultCore.
const ROOT="res://Artwork/WorldSurface110/"
const INK=Color("#10161e")
var n:Node2D
var textures:Dictionary={}
var trace:Array=[]
var current_key:String=""
var rim113:ImageTexture
var current_room:ImageTexture
var current_image:Image
func _init(canvas:Node2D):n=canvas
func _tex(b:int,k:String)->Texture2D:
	var id=str(b)+":"+k
	if textures.has(id):return textures[id]
	var p=ROOT+"surface_%d_%s.png"%[b,k]
	if not ResourceLoader.exists(p):return null
	var t:Texture2D=load(p)
	if t==null:return null
	textures[id]=t;return t
func has_biome(b:int)->bool:
	return b>=0 and b<10 and _tex(b,"floor0")!=null and _tex(b,"room0")!=null
func _seed(s:int,k:int)->int:return posmod(s*37+k*127+s*k*11,9973)
func _stamp(b:int,k:String,r:Rect2,src:Rect2):
	var t=_tex(b,k)
	if t==null:return
	n.draw_texture_rect_region(t,r,src,Color.WHITE,false,true)
	trace.append({"key":k,"rect":r,"src":src})
func get_room_image(b:int,seed:int,links:int)->Image:
	if not has_biome(b):return null
	var v:int=_seed(seed,17)%2
	var base:Texture2D=_tex(b,"room%d"%v)
	var ft:Texture2D=_tex(b,"floor%d"%v)
	if base==null or ft==null:return null
	var im:Image=base.get_image()
	var f:Image=ft.get_image()
	im.convert(Image.FORMAT_RGBA8);f.convert(Image.FORMAT_RGBA8)
	# Exact original room opening extents, extended outward to erase raised silhouettes.
	if links&1:
		im.fill_rect(Rect2i(288,0,64,48),INK)
		im.blit_rect(f,Rect2i(256,0,64,16),Vector2i(288,48))
	if links&4:
		im.blit_rect(f,Rect2i(256,272,64,16),Vector2i(288,320))
		im.fill_rect(Rect2i(288,336,64,24),INK)
	if links&8:
		im.fill_rect(Rect2i(0,160,32,64),INK)
		im.blit_rect(f,Rect2i(0,112,16,64),Vector2i(32,160))
	if links&2:
		im.blit_rect(f,Rect2i(560,112,16,64),Vector2i(592,160))
		im.fill_rect(Rect2i(608,160,32,64),INK)
	return im
func draw_floor(b:int,seed:int,links:int=0)->bool:
	if not has_biome(b):return false
	trace.clear()
	var k="%d:%d:%d"%[b,_seed(seed,17)%2,links&15]
	if current_key!=k or current_room==null:
		var im=get_room_image(b,seed,links)
		if im==null:return false
		var rim_path="res://Artwork/Rim113/rim%d_%d.png"%[b,_seed(seed,17)%2]
		var rim=load(rim_path) as Texture2D
		var mask=rim.get_image()
		mask.convert(Image.FORMAT_RGBA8)
		# Preserve the four open thresholds over the baked perimeter.
		for i in 4:
			if links&(1<<i):
				var gap=[Rect2i(324,0,64,84),Rect2i(644,196,68,64),Rect2i(324,372,64,60),Rect2i(0,196,68,64)][i]
				mask.fill_rect(gap,Color.BLACK)
		rim113=ImageTexture.create_from_image(mask)
		current_key=k;current_image=im;current_room=ImageTexture.create_from_image(im)
	# A single 640x360 draw at integer coordinates: no tile boundaries or UV split.
	n.draw_texture(current_room,Vector2.ZERO)
	n.draw_texture(rim113,Vector2(-36,-36))
	trace.append({"key":"single_room","rect":Rect2(0,0,640,360),"src":Rect2(0,0,640,360)})
	return true
func draw_pool(b:int,p:Vector2,s:Vector2,seed:int)->bool:
	if not has_biome(b):return false
	var k="pool0" if s.x<48. else ("pool1" if s.x<68. else "pool2")
	var t=_tex(b,k)
	if t==null:return false
	var sz=t.get_size()
	var q=(p-sz*.5).round()
	# Quiet decorative pools never paint over a raised wall or gate.
	q.x=clampf(q.x,49.,591.-sz.x);q.y=clampf(q.y,66.,318.-sz.y)
	_stamp(b,k,Rect2(q,sz),Rect2(Vector2.ZERO,sz));return true
func draw_walls(b:int,seed:int,links:int)->bool:
	if not has_biome(b):return false
	# All perimeter stonework already lives in the single-raster surface. One
	# integrated thematic landmark stays against the boundary, away from gates.
	var cx:float=160. if _seed(seed,81)%2==0 else 480.
	if not bool(links&1) and _seed(seed,82)%3==0:cx=320.
	var t=_tex(b,"landmark")
	if t!=null:
		var sz=t.get_size()
		var r=Rect2(Vector2(cx-sz.x*.5,64.-sz.y).round(),sz)
		if not (bool(links&1) and r.intersects(Rect2(286,0,68,66))):_stamp(b,"landmark",r,Rect2(Vector2.ZERO,sz))
	return true
