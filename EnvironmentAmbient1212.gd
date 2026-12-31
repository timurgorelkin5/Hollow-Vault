extends Node2D
## Independent ambient render layer: no rebuilding floors every tick.
const ROOT="res://Artwork/Environment1212/"
var atlas:Dictionary={}
var props:Array=[]
var clock=0.0
var frame=0
func collect(b:int,p:Vector2,k:int)->bool:
	if k<1 or k>3:return false
	var key="%d_%d"%[b,k]
	if not atlas.has(key):
		var path=ROOT+"prop_"+key+".png"
		if not ResourceLoader.exists(path):return false
		atlas[key]=load(path)
	if atlas[key]==null:return false
	props.append({"key":key,"p":p.round(),"phase":posmod(roundi(p.x*.31+p.y*.19),12)})
	return true
func _process(dt:float):
	if not visible:return
	clock+=dt
	var f=posmod(floori(clock*12.),12)
	if f!=frame:frame=f;queue_redraw()
func _draw():
	for o in props:
		var f=posmod(frame+int(o.phase),12)
		draw_texture_rect_region(atlas[o.key],Rect2(o.p-Vector2(24,36),Vector2(48,48)),Rect2(f*48,0,48,48),Color.WHITE,false,true)
