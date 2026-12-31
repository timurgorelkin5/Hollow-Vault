extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## Pure presentation of authoritative room-stored weapons. No loot spawning,
## pickup, position rewriting, currency, ammo modification or slot creation.
const ROOT="res://Artwork/WeaponCels091/"
const WeaponTooltip125=preload("res://WeaponTooltip125.gd")
const COLORS=[Color("#aabdc8"),Color("#70b9ef"),Color("#c091e8"),Color("#f5b758")]
const RANKS=Catalog129.RANKS
const STRIDE=8
const PICK_RADIUS=30.0
# Measured alpha bounds of actual native angle-0 weapon cels (not a resize).
const RECT=[
	Rect2(29,29,21,8),Rect2(30,26,17,9),Rect2(27,25,21,14),Rect2(26,26,25,13),
	Rect2(30,30,16,5),Rect2(24,26,25,11),Rect2(30,26,18,9),Rect2(29,26,23,10),
	Rect2(26,28,23,9),Rect2(28,24,25,12),Rect2(26,29,24,7),Rect2(27,29,22,8),
	Rect2(26,28,24,10),Rect2(30,31,21,3),Rect2(26,29,26,8),Rect2(26,28,23,9),
	Rect2(30,30,23,4),Rect2(27,28,25,8),Rect2(28,27,27,11),Rect2(28,25,23,10),Rect2(28,28,25,8),
	Rect2(24,28,37,9),Rect2(25,26,33,13),Rect2(25,22,32,17),Rect2(27,27,32,11),Rect2(26,25,27,15),Rect2(24,29,36,20),
	Rect2(27,16,20,32),Rect2(27,11,24,42),Rect2(22,20,32,24),Rect2(22,17,33,30),Rect2(23,28,27,11),Rect2(18,28,39,11),Rect2(18,28,37,11),Rect2(25,27,24,11),Rect2(18,27,41,12),Rect2(18,25,37,15),Rect2(28,20,22,25),Rect2(25,29,35,13),Rect2(28,23,21,20),Rect2(22,24,34,17),Rect2(22,25,37,15),Rect2(23,24,32,15),Rect2(22,24,34,17),Rect2(22,25,35,15),Rect2(22,24,35,17),Rect2(22,16,35,33),Rect2(22,24,38,17),Rect2(18,27,41,12),Rect2(18,27,40,12),Rect2(18,27,41,12)]
const BOB=[4,5,6,7,8,8,7,6,5,4,3,3]
var g:Node2D
var tex:Dictionary={}
var draw_trace:Array=[]
var tooltip125:RefCounted
func _init(host:Node2D):
	g=host
	tooltip125=WeaponTooltip125.new(host)
func _atlas(id:int)->Texture2D:
	if tex.has(id):return tex[id]
	var path=ROOT+"weapon_%d.png"%id
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or t.get_size()!=Vector2(512,512):return null
	tex[id]=t
	return t
static func find_nearest(data:PackedFloat32Array,p:Vector2)->int:
	var index=-1
	var d2=PICK_RADIUS*PICK_RADIUS
	for i in range(0,data.size()-STRIDE+1,STRIDE):
		var id=int(data[i+2])
		if id<0 or id>=RECT.size():continue
		var distance=p.distance_squared_to(Vector2(data[i],data[i+1]))
		if distance<=d2 and (index<0 or distance<d2 or int(data[i+7])<int(data[index+7])):
			d2=distance;index=i
	return index
static func token_near(data:PackedFloat32Array,p:Vector2)->int:
	var i=find_nearest(data,p)
	return int(data[i+7]) if i>=0 else -1
func _shadow(p:Vector2,w:int,frame:int):
	var dark=Color(0,0,0,.33 if BOB[frame]>=6 else .48)
	var a=Vector2(maxi(5,int(w*.39)),0)
	g.draw_rect(Rect2(p-a+Vector2(0,1),Vector2(a.x*2,2)),dark)
	g.draw_rect(Rect2(p-a+Vector2(2,0),Vector2(a.x*2-4,4)),Color(0,0,0,dark.a*.55))
func _mark(p:Vector2,w:float,c:Color,f:int):
	# A thin rarity-colored four-corner ground marker: no false large pedestal.
	var x=floorf(w*.5)+1.
	var alpha=.30+float(BOB[f]-3)*.035
	var hue=Color(c,alpha)
	for side in [-1,1]:
		var px=p+Vector2(x*side,2)
		g.draw_rect(Rect2(px-Vector2(0,1),Vector2(1,3)),hue)
		g.draw_rect(Rect2(px+Vector2(-3 if side==1 else 0,1),Vector2(4,1)),hue)
func draw(data:PackedFloat32Array,origin:Vector2,time:float):
	draw_trace.clear()
	for i in range(0,data.size()-STRIDE+1,STRIDE):
		var id=int(data[i+2])
		if id<0 or id>=RECT.size():continue
		var rank=clampi(int(data[i+3]),0,3)
		var token=int(data[i+7])
		var p=(Vector2(data[i],data[i+1])+origin).round()
		var frame=posmod(floori(maxf(0.,time)*12.)+token%12,12)
		var src:Rect2=RECT[id]
		var t=_atlas(id)
		if t==null:continue
		_shadow(p,int(src.size.x),frame)
		_mark(p,src.size.x,COLORS[rank],frame)
		# Offset sprite's bottom edge above its own ground position. The
		# original native cel pixels are drawn precisely once, at 1:1 size.
		var q=p+Vector2(-floorf(src.size.x*.5),-BOB[frame]-src.size.y)
		g.draw_texture_rect_region(t,Rect2(q,src.size),src,Color.WHITE,false,true)
		if rank>0 and frame in [1,2,7,8]:
			var dot=q+Vector2(src.size.x-2,1) if frame<6 else q+Vector2(1,src.size.y-2)
			g.draw_rect(Rect2(dot+Vector2(0,-2),Vector2(1,3)),Color(COLORS[rank].lightened(.35),.60))
			g.draw_rect(Rect2(dot+Vector2(-1,-1),Vector2(3,1)),Color(COLORS[rank].lightened(.35),.60))
		draw_trace.append({"token":token,"id":id,"rank":rank,"floor":p,"sprite":Rect2(q,src.size),"frame":frame})
func _text(s:String,p:Vector2,fs:int,col:Color):
	var width=g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var b=Vector2(clampf(floorf(p.x-width*.5),4.,maxf(4.,636.-width)),floorf(p.y))
	g.draw_string_outline(g.font,b,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,2,Color("#17151a"))
	g.draw_string(g.font,b,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)
func draw_hint(data:PackedFloat32Array,player:Vector2,allowed:bool):
	# The existing late world draw hook is shared across rush/shop/chest and
	# dropped weapons. One nearest native item, not competing hint stacks.
	tooltip125.draw(data,player,allowed)
