extends RefCounted
## Pure ordinary-skill F presentation. Caller owns authoritative cooldown edge,
## origin/direction and age, and must not invoke for ultimate G or regular attacks.
const ROOT="res://Artwork/SkillCombat127/"
const SIZE=[176,144,224,192,200]
const ANGLES=[16,16,1,1,16]
const FRAMES=[6,6,8,6,6]
const DURATION=[.50,.50,.65,.50,.50]
var host:Node2D
var tex:Dictionary={}
var trace:Dictionary={}
func _init(canvas:Node2D):
	host=canvas
func _atlas(id:int)->Texture2D:
	if tex.has(id):return tex[id]
	var path=ROOT+"skill_%d.png"%id
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=Vector2i(SIZE[id]*FRAMES[id],SIZE[id]*ANGLES[id]):return null
	tex[id]=t
	return t
func prepare(id:int)->bool:
	return id>=0 and id<5 and _atlas(id)!=null
func draw_skill(p:Vector2,d:Vector2,id:int,age:float)->bool:
	if id<0 or id>=5 or age<0. or age>=DURATION[id]:return false
	var t=_atlas(id)
	if t==null:return false
	var s:int=SIZE[id]
	var f=clampi(floori(age*12.+.00001),0,FRAMES[id]-1)
	var angle=0 if ANGLES[id]==1 or d.length_squared()<.001 else posmod(roundi(d.angle()/TAU*ANGLES[id]),ANGLES[id])
	var q=p.round()
	host.draw_texture_rect_region(t,Rect2(q-Vector2(s/2,s/2),Vector2(s,s)),Rect2(f*s,angle*s,s,s),Color.WHITE,false,true)
	trace={"id":id,"frame":f,"angle":angle,"origin":q,"age":age}
	return true
