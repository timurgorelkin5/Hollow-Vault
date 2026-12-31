extends Node2D
const Art=preload("res://Art.gd")
const Obstacle112=preload("res://ObstacleArt112.gd")
var obstacle112:RefCounted
var ambient1212:Node2D
var floor_art126:RefCounted
var floor_pulse127:Node2D
const Surface110=preload("res://WorldSurface110.gd")
const SurfaceLight110=preload("res://WorldSurfaceLight110.gd")
var surface_light110:Node2D
var corridor_light_a119:Node2D
var corridor_light_b119:Node2D
var surface110:RefCounted
var art:RefCounted
var biome=0
var seed=0
var shape=0
var obstacles=PackedFloat32Array()
var links=0
var pools=[]
var corridor=-1
var bridge113
var room_kind=0
func _ready():
	art=Art.new(self)
	bridge113=preload("res://Passage113.gd").new(self)
	obstacle112=Obstacle112.new(self)
	surface110=Surface110.new(self)
	surface_light110=SurfaceLight110.new()
	add_child(surface_light110)
	corridor_light_a119=SurfaceLight110.new();add_child(corridor_light_a119)
	corridor_light_b119=SurfaceLight110.new();add_child(corridor_light_b119)
	floor_pulse127=preload("res://FloorPulse127.gd").new();add_child(floor_pulse127)
	ambient1212=preload("res://EnvironmentAmbient1212.gd").new();add_child(ambient1212)
func change(b:int,s:int,sh:int,ls:int,obs:PackedFloat32Array,k:int=0):
	corridor=-1;room_kind=k
	biome=b;seed=s;shape=sh;links=ls;obstacles=obs
	if floor_pulse127!=null:floor_pulse127.set_room(b,k,obs)
	if surface_light110!=null:surface_light110.change(b,s,ls,true)
	if corridor_light_a119!=null:corridor_light_a119.change(b,s,0,false)
	if corridor_light_b119!=null:corridor_light_b119.change(b,s,0,false)
	queue_redraw()
func pool(p:Vector2,s:Vector2,b:int,phase:int,surface_override:RefCounted=null):
	var surface:RefCounted=surface_override if surface_override!=null else surface110
	if surface!=null and surface.draw_pool(b,p,s,phase):return
	var color=[Color(.78,.89,.92),Color(.66,.65,.82),Color(.79,.65,.50),Color(.68,.58,.82),Color(.66,.84,.83),Color(.79,.62,.45),Color(.65,.62,.88),Color(.48,.62,.46),Color(.75,.60,.77),Color(.65,.46,.74)][b]
	var pts=PackedVector2Array([p+Vector2(-s.x*.48,-s.y*.18),p+Vector2(-s.x*.31,-s.y*.40),p+Vector2(s.x*.18,-s.y*.40),p+Vector2(s.x*.28,-s.y*.22),p+Vector2(s.x*.51,-s.y*.19),p+Vector2(s.x*.46,s.y*.28),p+Vector2(s.x*.13,s.y*.48),p+Vector2(-s.x*.23,s.y*.45),p+Vector2(-s.x*.49,s.y*.19)])
	var outer=PackedVector2Array()
	for q in pts:outer.append(p+(q-p)*1.08+Vector2(0,1))
	art.patch_poly(outer,b,2,Color(.72,.74,.78))
	art.patch_poly(pts,b,3,color)
	if b in [0,4]:
		for j in range(3):
			var q=p+Vector2(-s.x*.2+j*9,-3+int(art.h(j,phase,1)*5))
			draw_line(q,q+Vector2(5,0),Color(.36,.63,.69,.65),1)

func change_corridor(b:int,s:int,d:int,to_seed:int=-1,from_links:int=0,to_links:int=0,preview_a:Dictionary={},preview_b:Dictionary={}):
	biome=b;seed=s;corridor=d
	var dst_seed:int=to_seed if to_seed>=0 else s+241
	bridge113.setup(b,d,s,dst_seed,from_links,to_links,preview_a,preview_b)
	if floor_pulse127!=null:floor_pulse127.set_corridor(b,preview_a,preview_b,bridge113.origin_a,bridge113.origin_b)
	if surface_light110!=null:surface_light110.change(b,s,0,false)
	if corridor_light_a119!=null:
		corridor_light_a119.position=bridge113.origin_a
		corridor_light_a119.change(b,s,from_links,true)
	if corridor_light_b119!=null:
		corridor_light_b119.position=bridge113.origin_b
		corridor_light_b119.change(b,dst_seed,to_links,true)
	queue_redraw()
func _draw_corridor():
	bridge113.draw()
func _draw():
	if art==null:return
	if ambient1212!=null:
		ambient1212.props.clear();ambient1212.visible=corridor<0
	if corridor>=0:_draw_corridor();return
	# Extend the black void once for the normal-room canvas.
	draw_rect(Rect2(-280,-280,1200,920),Color.BLACK)
	draw_room_geometry119(biome,seed,links,obstacles,room_kind,surface110)
	if ambient1212!=null:ambient1212.queue_redraw()

func _prop1212(p:Vector2,b:int,k:int,t:float):
	if corridor<0 and ambient1212!=null and ambient1212.collect(b,p,k):return
	art.prop(p,b,k,t)

func draw_room_geometry119(b:int,room_seed:int,room_links:int,room_obstacles:PackedFloat32Array,kind:int,surface:RefCounted):
	# Shared normal/corridor room art; caller owns exact transform and void.
	# Stone floor, wet cracks, chipped masonry and deep perimeter.
	if surface==null or not surface.draw_floor(b,room_seed,room_links):
		for y in range(48,336,16):
			for x in range(32,608,16):
				art.tile(x,y,b,room_seed)
	# Central ritual markings use biome-specific visual language, never overwrite collision geometry.
	if kind==4:
		if floor_art126==null:floor_art126=preload("res://FloorArt126.gd").new(self)
		if not floor_art126.draw_ornament(b,Vector2(320,188),true):
			draw_arc(Vector2(320,188),62,0,TAU,48,Art.LIGHT[b].darkened(.36),1)
		for p in [Vector2(115,100),Vector2(525,100),Vector2(115,295),Vector2(525,295)]:art.prop(p,b,0,0)
	elif kind in [3,5,7]:
		# Paid shop: the three native merchandise stands are laid out on
		# a distinct material-backed trading aisle, not a free ritual room.
		var c=Art.LIGHT[b]
		art.surface(Rect2(196,106,248,76),b,0,Color("#746d71"))
		draw_rect(Rect2(196,106,248,76),Color("#8e7765"),false,1)
		draw_rect(Rect2(199,109,242,70),c.darkened(.56),false,1)
		for x in [240,320,400]:
			art.surface(Rect2(x-34,116,68,56),b,2,Color("#949087"))
			draw_rect(Rect2(x-34,116,68,56),Color("#8e7862"),false,1)
			draw_rect(Rect2(x-31,119,62,50),c.darkened(.60),false,1)
			draw_line(Vector2(x-29,169),Vector2(x+29,169),Color("#b28c65"),1)
			var coin=Vector2(x,177)
			draw_circle(coin,3,Color("#996d45"))
			draw_rect(Rect2(coin.x-1,coin.y-2,2,4),Color("#d9b677"))
		for x in [205,435]:_prop1212(Vector2(x,107),b,1,0)
	elif kind in [2,6]:
		if floor_art126==null:floor_art126=preload("res://FloorArt126.gd").new(self)
		if not floor_art126.draw_ornament(b,Vector2(320,188)):
			draw_arc(Vector2(320,188),44,0,TAU,36,Art.LIGHT[b].darkened(.40),1)
		for x in [240,400]:_prop1212(Vector2(x,130),b,1,0)
	# Natural floor features between room solids, varied by biome and room_seed.
	for j in range(4 if surface!=null and surface.has_biome(b) else 7):
		var p=Vector2(82+int(art.h(j,room_seed,44)*476),90+int(art.h(room_seed,j,66)*204))
		if p.distance_to(Vector2(320,188))<38:continue
		if kind in [3,5,7] and Rect2(188,94,264,103).has_point(p):continue
		var sz=Vector2(28+int(art.h(j,room_seed,5)*48),16+int(art.h(j,room_seed,7)*29))
		pool(p,sz,b,room_seed+j,surface)
		if b in [1,7,8] and j%2==0:_prop1212(p,b,1,0)
		if b in [3,6,9] and j%2==0:_prop1212(p,b,3,0)
	if surface==null or not surface.draw_walls(b,room_seed,room_links):
		for x in range(16,624,16):
			if not (room_links&1 and x>=288 and x<=336):
				art.wall(x,32,b,room_seed);art.wall(x,48,b,room_seed+3)
			if not (room_links&4 and x>=288 and x<=336):
				art.wall(x,320,b,room_seed);art.wall(x,336,b,room_seed+3)
		for y in range(48,320,16):
			if not (room_links&8 and y>=160 and y<=208):
				art.wall(16,y,b,room_seed);art.wall(32,y,b,room_seed+4)
			if not (room_links&2 and y>=160 and y<=208):
				art.wall(592,y,b,room_seed);art.wall(608,y,b,room_seed+4)
	# Raised wall silhouettes and cast shadow at floor edge.
	for x in range(48,592,16):
		if room_links&1 and x>=288 and x<=336:continue
		var c=Art.WALLS[b]
		if surface==null or not surface.has_biome(b):draw_rect(Rect2(x,61,16,5),Color(0,0,0,.24))
		if surface==null or not surface.has_biome(b):draw_rect(Rect2(x,62,16,2),c.darkened(.32))
		if x%128==0 and (surface==null or not surface.has_biome(b)):art.prop(Vector2(x,70),b,0,0)
		if b in [0,4,7] and x%48==0 and (surface==null or not surface.has_biome(b)):
			for j in range(4):art.rect(x+2+j,59+j*2,2,2,Color("#52625b"))
	# Door frames, recessed throats and shutters are drawn once by GateArt102 in FX102.
	# Preserve the exact existing wall openings above and native collision geometry.
	# Native irregular raised rubble, actual fixed collision rectangles.
	if obstacle112!=null:obstacle112.reset_trace()
	for i in range(0,room_obstacles.size()-3,4):
		var r=Rect2(room_obstacles[i],room_obstacles[i+1],room_obstacles[i+2],room_obstacles[i+3])
		if obstacle112!=null and obstacle112.draw_obstacle(b,r,room_seed,int(i/4)):continue
		# Corrupt/missing atlas diagnostic: never silently restore the old
		# rectangular material tile. Packaging verifies all supported shapes.
		art.prop(r.get_center()+Vector2(0,2),b,0,0)
	# Biome-specific corner objects and rubble.
	for p in [Vector2(72,85),Vector2(568,85),Vector2(72,302),Vector2(568,302),Vector2(130,100),Vector2(510,281)]:
		_prop1212(p,b,1 if p.x>100 and p.x<540 else 2,0)
	for i in range(26):
		var x=56+int(art.h(i,room_seed,3)*528);var y=70+int(art.h(room_seed,i,8)*240)
		if art.h(x,y,room_seed)>.75:
			if x<105 or x>535:_prop1212(Vector2(x,y),b,3,0)
			else:art.rect(x,y,2,1,Art.WALLS[b].lightened(.16))
