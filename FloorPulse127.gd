extends Node2D
## Separate world-space glow layer, 12Hz only. The existing RoomArt canvas
## and approved etched base never redraw from this clock. No gameplay state.
const ROOT="res://Artwork/FloorPulse127/"
const RATE=12.
const FRAMES=24
var elapsed=0.
var frame=0
var entries:Array=[]
var tex:Dictionary={}
var redraw_requests=0
var trace:Array=[]
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	z_index=0 # relative to RoomArt's -1, always below Game actor/HUD canvas
	set_process(false)
func _atlas(key:String,size:int)->Texture2D:
	if tex.has(key):return tex[key]
	var path=ROOT+key+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=Vector2i(size*8,size*3):return null
	tex[key]=t
	return t
func _minus(rect:Rect2,occ:Rect2)->Array:
	var i=rect.intersection(occ)
	if i.size.x<=0. or i.size.y<=0.:return [rect]
	var out:Array=[]
	for q in [Rect2(rect.position,Vector2(rect.size.x,i.position.y-rect.position.y)),Rect2(Vector2(rect.position.x,i.end.y),Vector2(rect.size.x,rect.end.y-i.end.y)),Rect2(Vector2(rect.position.x,i.position.y),Vector2(i.position.x-rect.position.x,i.size.y)),Rect2(Vector2(i.end.x,i.position.y),Vector2(rect.end.x-i.end.x,i.size.y))]:
		if q.size.x>0. and q.size.y>0.:out.append(q)
	return out
func _entry(b:int,k:int,origin:Vector2,obs:PackedFloat32Array):
	if k not in [2,4,6]:return
	var size=128 if k==4 else 96
	var center=(Vector2(320,188)+origin).round()
	var rect=Rect2(center-Vector2(size/2,size/2),Vector2(size,size))
	var clips:Array=[rect]
	for i in range(0,obs.size()-3,4):
		var occ=Rect2((Vector2(obs[i],obs[i+1])+origin).floor(),Vector2(obs[i+2],obs[i+3]).ceil()).grow(4)
		var next:Array=[]
		for c in clips:next.append_array(_minus(c,occ))
		clips=next
	entries.append({"key":("boss_ornament_%d" if k==4 else "ornament_%d")%clampi(b,0,9),"size":size,"center":center,"rect":rect,"clips":clips})
func _refresh():
	set_process(not entries.is_empty())
	queue_redraw();redraw_requests+=1
func set_room(b:int,k:int,obs:PackedFloat32Array):
	entries.clear()
	_entry(b,k,Vector2.ZERO,obs)
	_refresh()
func set_corridor(b:int,a:Dictionary,dst:Dictionary,origin_a:Vector2,origin_b:Vector2):
	entries.clear()
	for i in range(2):
		var data=a if i==0 else dst
		var state:PackedFloat32Array=data.get("state",PackedFloat32Array())
		if state.size()<11:continue
		var obs:PackedFloat32Array=data.get("obstacles",PackedFloat32Array())
		var o=origin_a if i==0 else origin_b
		_entry(b,int(state[10]),o,obs)
	_refresh()
func _tick(dt:float):
	if entries.is_empty() or not is_visible_in_tree():return
	elapsed=fposmod(elapsed+maxf(0.,dt),float(FRAMES)/RATE)
	var k=posmod(floori(elapsed*RATE+.00001),FRAMES)
	if k==frame:return
	frame=k
	queue_redraw();redraw_requests+=1
func _process(dt:float):
	_tick(dt)
func _draw():
	trace.clear()
	for v in entries:
		var s=int(v.size);var t=_atlas(v.key,s)
		if t==null:continue
		var origin=Vector2((frame%8)*s,floori(frame/8.)*s)
		for c in v.clips:
			var src=Rect2(origin+c.position-v.rect.position,c.size)
			draw_texture_rect_region(t,c,src,Color.WHITE,false,true)
		trace.append({"key":v.key,"center":v.center,"frame":frame,"clips":v.clips.size()})
