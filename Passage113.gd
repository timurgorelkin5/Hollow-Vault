extends RefCounted
# In bridge coordinates the two room thresholds share one continuous floor.
const GATE=[Vector2(320,48),Vector2(600,188),Vector2(320,328),Vector2(40,188)]
const AXIS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const ORIGINS=[Vector2(0,192),Vector2(-360,0),Vector2(0,-205),Vector2(353,0)]
const LIGHT=preload("res://WorldSurfaceLight110.gd")
const Door=preload("res://GateArt102.gd")
var n
var source
var target
var doors
var direction=1
var base=0
var src_seed=0
var dst_seed=0
var src_links=0
var dst_links=0
var origin_a=Vector2.ZERO
var origin_b=Vector2.ZERO
var wall_tex
var floor_tex
var preview_a119:Dictionary={}
var preview_b119:Dictionary={}
func _init(canvas):
	n=canvas
	source=preload("res://WorldSurface110.gd").new(n)
	target=preload("res://WorldSurface110.gd").new(n)
	doors=Door.new(n)
func setup(b:int,d:int,seed_a:int,seed_b:int,links_a:int,links_b:int,preview_a:Dictionary={},preview_b:Dictionary={}):
	preview_a119=preview_a;preview_b119=preview_b
	direction=d
	base=b
	src_seed=seed_a
	dst_seed=seed_b
	src_links=links_a | (1<<d)
	dst_links=links_b | (1<<((d+2)%4))
	origin_a=ORIGINS[d]
	origin_b=ORIGINS[(d+2)%4]
	floor_tex=source._tex(base,"floor0")
	wall_tex=source._tex(base,"room0")
# Cosine acceleration and braking with a nearly constant central pan speed.
# Camera follows real reversible corridor progress; no time-based overshoot.
static func camera_ease120(progress:float)->float:
	var x=clampf((progress-.03)/.97,0.,1.)
	var ramp:float=.26
	var norm:float=1./(1.-ramp)
	if x<ramp:
		return norm*(x*.5-ramp/(2.*PI)*sin(PI*x/ramp))
	if x>1.-ramp:
		var tail=1.-x
		return 1.-norm*(tail*.5-ramp/(2.*PI)*sin(PI*tail/ramp))
	return (x-ramp*.5)*norm
func camera(progress:float)->Vector2:
	# Keep subpixel precision until the single final camera pixel snap.
	return -origin_a.lerp(origin_b,camera_ease120(progress))
func room(surface,at:Vector2,s:int,links:int,joined:int,preview:Dictionary):
	n.draw_set_transform(at)
	var state:PackedFloat32Array=preview.get("state",PackedFloat32Array())
	if state.size()>=26 and n.has_method("draw_room_geometry119"):
		var obs:PackedFloat32Array=preview.get("obstacles",PackedFloat32Array())
		n.draw_room_geometry119(base,s,links,obs,int(state[10]),surface)
	else:
		surface.draw_floor(base,s,links);surface.draw_walls(base,s,links)
	var sealed:bool=state.size()>=14 and state[13]<=0.
	for i in 4:
		if links&(1<<i) and i!=joined:doors.draw_gate(base,i,GATE[i],1. if sealed else 0.,sealed,0.)
	n.draw_set_transform(Vector2.ZERO)
func draw():
	n.draw_rect(Rect2(-410,-248,1460,856),Color.BLACK)
	room(source,origin_a,src_seed,src_links,direction,preview_a119)
	room(target,origin_b,dst_seed,dst_links,(direction+2)%4,preview_b119)
	var a=origin_a+GATE[direction]
	var b=origin_b+GATE[(direction+2)%4]
	var vertical=direction%2==0
	var start=minf(a.y,b.y) if vertical else minf(a.x,b.x)
	var length=a.distance_to(b)
	var tint=LIGHT.COLORS[base]
	var warm=tint.lerp(Color("#ffedc5"),.55)
	# Paint the open door thresholds and the physical 34px lateral travel plus hero clearance.
	var floor_area=Rect2(293,start,54,length) if vertical else Rect2(start,161,length,54)
	n.draw_texture_rect_region(floor_tex,floor_area,Rect2(Vector2(96,64),floor_area.size),Color(.93,.91,.93))
	for side in [-1,1]:
		var axis=Vector2.DOWN if vertical else Vector2.RIGHT
		var normal=Vector2(side,0) if vertical else Vector2(0,side)
		var p=(Vector2(320,start) if vertical else Vector2(start,188))+normal*27
		var depth=14 if vertical or side>0 else 23
		for i in range(1,27):
			var color=tint
			color.a=.29*exp(-i*.143)
			var q=p+normal*(depth+i)
			var trim=30 if vertical else 38
			n.draw_line(q+axis*trim,q+axis*(length-trim),color,1.)
		for i in range(0,int(length),12):
			var q=p+axis*i
			var w=minf(12.,length-i)
			var rect=Rect2(q,axis*w+normal*depth).abs()
			n.draw_rect(rect,Color("#100e16"))
			var block=tint.darkened(.74+float(posmod(i*13,7))*.014).lerp(Color("#302732"),.45)
			n.draw_rect(rect.grow(-1),block)
			if w>2:
				n.draw_texture_rect_region(wall_tex,rect.grow(-1),Rect2(Vector2(50+posmod(i*5,180),32),rect.size-Vector2(2,2)),Color(1.38,1.32,1.26,.79))
			n.draw_line(q+normal*2,q+normal*2+axis*(w-1),tint.darkened(.44),2.)
			n.draw_line(q+normal*(depth-2),q+normal*(depth-2)+axis*(w-1),warm.darkened(.28),3.)
			n.draw_line(q+normal*(depth-1),q+normal*(depth-1)+axis*(w-2),warm,1.)
			if depth>16:n.draw_line(q+normal*10,q+normal*10+axis*w,Color("#110e18"),2.)
		for i in range(0,int(length),14):
			n.draw_line(p+axis*i-normal*3,p+axis*(i+7)-normal*3,tint.darkened(.61),1.)
	doors.draw_gate(base,direction,a,0.,false,0.)
	doors.draw_gate(base,(direction+2)%4,b,0.,false,0.)

