extends RefCounted
## Pure actual chain-sickle combo packet art, native codes 136–138.
const META=preload("res://ChainFX129Meta.gd")
const ROOT="res://Artwork/ChainFX129/"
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
	while lru.size()>3:tex.erase(lru.pop_front())
	return t
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float,amount:float)->bool:
	var stage=k-136
	if stage<0 or stage>=3 or life<=0. or total<=0.:return false
	var data:Array=META.DATA[stage];var frames:int=data[0]
	var reach=amount if amount>0. else p.distance_to(q)
	var variant:Array=data[1][0]
	for v in data[1]:
		if absf(float(v[0])-reach)<absf(float(variant[0])-reach):variant=v
	var radius:int=variant[0];var s:int=variant[1]
	var t=_atlas("chain_%d_%d"%[k,radius],Vector2i(s*frames,s*16))
	if t==null:return false
	var age=clampf(total-life,0.,total)
	var stepped=floorf(age*12.+.00001)/12.
	var f=clampi(floori(stepped/total*frames+.00001),0,frames-1)
	var v=q-p
	var dir=0 if v.length_squared()<.001 else posmod(roundi(v.angle()/TAU*16.),16)
	var center=p.round()
	host.draw_texture_rect_region(t,Rect2(center-Vector2(s/2,s/2),Vector2(s,s)),Rect2(f*s,dir*s,s,s),Color.WHITE,false,true)
	trace={"code":k,"radius":radius,"origin":center,"angle":dir,"frame":f,"amount":reach,"cache":tex.size()}
	return true
