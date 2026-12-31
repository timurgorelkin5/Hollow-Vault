extends RefCounted
const ROOT129="res://Artwork/RangedFX129/"
const CHARGED129=[28,45,46,47,48,49,50]
const AREAS129={36:31,41:42,45:34,47:30}
var n:Node2D
var textures129:Dictionary={}
var last_draw129:Dictionary={}
func _init(canvas:Node2D):
	n=canvas
func _texture129(key:String,cell:int,rows:int)->Texture2D:
	if textures129.has(key):return textures129[key]
	var path=ROOT129+key+".png"
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_size()!=Vector2(cell*12,cell*rows):return null
	textures129[key]=tex
	return tex
func _draw129(key:String,p:Vector2,cell:int,rows:int,f:int,row:int)->bool:
	if not p.is_finite():return false
	var tex=_texture129(key,cell,rows)
	if tex==null:return false
	var source=Rect2(f*cell,row*cell,cell,cell)
	var target=Rect2(p.round()-Vector2(floori(float(cell)/2.),floori(float(cell)/2.)),Vector2(cell,cell))
	n.draw_texture_rect_region(tex,target,source,Color.WHITE,false,true)
	last_draw129={"key":key,"frame":f,"row":row,"source":source,"target":target}
	return true
func draw_charge(id:int,p:Vector2,power:float,clock:float)->bool:
	if not id in CHARGED129 or not is_finite(power) or not is_finite(clock):return false
	var row=clampi(roundi(clampf(power,0.,1.)*11.),0,11)
	var f=posmod(floori(maxf(0.,clock)*12.),12)
	return _draw129("charge_"+str(id),p,64,12,f,row)
func draw_area(id:int,p:Vector2,radius:float,life:float,total:float)->bool:
	if not AREAS129.has(id) or total<=0. or life<=0. or not is_finite(radius):return false
	var r=int(AREAS129[id])
	if absf(radius-float(r))>.25:return false
	var f=clampi(floori(clampf(1.-life/total,0.,.99999)*12.),0,11)
	return _draw129("area_"+str(id)+"_"+str(r),p,2*(r+6)+1,1,f,0)
