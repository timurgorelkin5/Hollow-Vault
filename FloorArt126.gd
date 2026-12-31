extends RefCounted
## Pixel-exact floor decoration and actual gameplay ultimate aura. Never
## introduces hitboxes, damage, warning timing, or artificial cast state.
const ROOT="res://Artwork/Floor126/"
const CELL=96
var host:Node2D
var tex:Dictionary={}
var trace:Dictionary={}
func _init(canvas:Node2D):
	host=canvas
func _atlas(key:String,expected:Vector2i)->Texture2D:
	if tex.has(key):return tex[key]
	var path=ROOT+key+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=expected:return null
	tex[key]=t
	return t
func draw_ornament(biome:int,p:Vector2,boss:bool=false)->bool:
	var b=clampi(biome,0,9)
	var size=128 if boss else CELL
	var t=_atlas(("boss_ornament_%d" if boss else "ornament_%d")%b,Vector2i(size,size))
	if t==null:return false
	var q=p.round()
	host.draw_texture(t,q-Vector2(size/2,size/2))
	trace={"kind":"ornament","biome":b,"position":q,"boss":boss}
	return true
static func active_frame(u:PackedFloat32Array)->int:
	if u.size()<13 or u[5]<=0. or u[2]<=0. or u[3]<=0.:return -1
	return posmod(floori(maxf(0.,u[3]-u[2])*12.+.00001),12)
func draw_ultimate(u:PackedFloat32Array,p:Vector2)->bool:
	var frame=active_frame(u)
	if frame<0:return false
	var hero=clampi(int(u[4]),0,4)
	var t=_atlas("ultimate_%d"%hero,Vector2i(CELL*12,CELL))
	if t==null:return false
	# Keep effect under the CURRENT hero's feet, including Ren's actual dashes,
	# not stale cast origin, not target aim, and never an HUD-space image.
	var q=(p+Vector2(0,4)).round()
	var age=maxf(0.,u[3]-u[2])
	var alpha=clampf(minf(age/.12,u[2]/.15),.12,1.)
	host.draw_texture_rect_region(t,Rect2(q-Vector2(CELL/2,CELL/2),Vector2(CELL,CELL)),Rect2(frame*CELL,0,CELL,CELL),Color(1,1,1,alpha),false,true)
	trace={"kind":"ultimate","hero":hero,"frame":frame,"position":q,"serial":int(u[10]),"alpha":alpha}
	return true

