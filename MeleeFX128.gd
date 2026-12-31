extends RefCounted
## Pure stage-specific renderer. Rust owns every combo contact and lifetime.
## Decode only actual native event kinds 100..135, never synthesize an attack.
const META=preload("res://MeleeFX128Meta.gd")
const ROOT="res://Artwork/MeleeFX128/"
const MAX_BANKS=6
var host:Node2D
var tex:Dictionary={}
var lru:Array[String]=[]
var trace:Dictionary={}
func _init(canvas:Node2D):
	host=canvas
func _atlas(key:String,expected:Vector2i)->Texture2D:
	if tex.has(key):
		lru.erase(key);lru.append(key)
		return tex[key]
	var path=ROOT+key+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=expected:return null
	tex[key]=t;lru.append(key)
	while lru.size()>MAX_BANKS:
		var old=lru.pop_front();tex.erase(old)
	return t
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float,amount:float)->bool:
	var index=k-100
	if index<0 or index>=META.DATA.size() or life<=0. or total<=0.:return false
	var data:Array=META.DATA[index]
	var frames:int=data[0];var dirs:int=data[1]
	var reach=amount if amount>0. else p.distance_to(q)
	var variant:Array=data[2][0]
	for v in data[2]:
		if absf(float(v[0])-reach)<absf(float(variant[0])-reach):variant=v
	var radius:int=variant[0];var s:int=variant[1]
	var key="melee_%d_%d"%[k,radius]
	var t=_atlas(key,Vector2i(s*frames,s*dirs))
	if t==null:return false
	# Sample the true event age on a 12fps clock. Faster graded cooldowns use
	# the corresponding authored phase without adding artificial animation time.
	var age=clampf(total-life,0.,total)
	var stepped=floorf(age*12.+.00001)/12.
	var f=clampi(floori(stepped/total*frames),0,frames-1)
	var v=q-p
	var dir=0 if dirs==1 or v.length_squared()<.001 else posmod(roundi(v.angle()/TAU*dirs),dirs)
	var center=p.round()
	host.draw_texture_rect_region(t,Rect2(center-Vector2(s/2,s/2),Vector2(s,s)),Rect2(f*s,dir*s,s,s),Color.WHITE,false,true)
	trace={"code":k,"radius":radius,"origin":center,"angle":dir,"frame":f,"amount":reach,"cache":tex.size()}
	return true
func draw_projectile(variant:int,p:Vector2,v:Vector2,clock:float)->bool:
	if variant<75 or variant>78:return false
	var t=_atlas("projectile_%d"%variant,Vector2i(384,512))
	if t==null:return false
	var frame=posmod(floori(maxf(0.,clock)*12.),12)
	var angle=0 if v.length_squared()<.001 else posmod(roundi(v.angle()/TAU*16.),16)
	host.draw_texture_rect_region(t,Rect2(p.round()-Vector2(16,16),Vector2(32,32)),Rect2(frame*32,angle*32,32,32),Color.WHITE,false,true)
	trace={"projectile":variant,"origin":p.round(),"angle":angle,"frame":frame,"cache":tex.size()}
	return true
