extends RefCounted
## Original authored native-pixel ultimate combat CELS; no world movement,
## damage, radius, bullet lifetime, or collision changes.
const PATH127="res://Artwork/UltimateCombat127/"
const SIZE127={"kain_ring52":Vector2i(120,120),"kain_ring70":Vector2i(156,156),"kain_cut":Vector2i(32,32),"sera_arrow":Vector2i(56,56),"sera_muzzle24":Vector2i(128,128),"sera_muzzle53":Vector2i(128,128)}
var host:Node2D
var textures:Dictionary={}
var trace127:Dictionary={}
func _init(n:Node2D):host=n
func _dir(v:Vector2)->int:
	return posmod(roundi(v.angle()*32./TAU),32)
func _tex(name:String)->Texture2D:
	if textures.has(name):return textures[name] as Texture2D
	if not SIZE127.has(name):return null
	var path:String=PATH127+name+".png"
	if not ResourceLoader.exists(path):return null
	var t=load(path) as Texture2D
	var s:Vector2i=SIZE127[name]
	var rows:int=1 if name.begins_with("kain_ring") else 32
	if t==null or Vector2i(t.get_size())!=Vector2i(s.x*12,s.y*rows):return null
	textures[name]=t;return t
func _cel(name:String,p:Vector2,frame:int,angle:int=0,alpha:float=1.)->bool:
	var t:=_tex(name)
	if t==null:return false
	var s:=Vector2(SIZE127[name]);var f:int=clampi(frame,0,11)
	var d:int=0 if name.begins_with("kain_ring") else posmod(angle,32)
	var src:=Rect2(Vector2(f,d)*s,s);var dest:=Rect2((p-s*.5).round(),s)
	host.draw_texture_rect_region(t,dest,src,Color(1.,1.,1.,clampf(alpha,0.,1.)),false,true)
	trace127={"name":name,"p":p,"source":src,"dest":dest,"frame":f,"direction":d}
	return true
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float,amount:float)->bool:
	if life<=0. or total<=0. or k not in [18,19]:return false
	var age:float=clampf(total-life,0.,total)
	# 12 Hz in simulation time: effects disappear when authoritative packet expires,
	# never show a damage-active wave after the native event. Fade only final short tick.
	var frame:int=clampi(floori(age*12.),0,11)
	var fade:float=clampf(life*12.,0.,1.)
	if k==18:
		if p.distance_squared_to(q)>.2:
			return _cel("kain_cut",q,frame,_dir(q-p),fade)
		if absf(amount-70.)<.1:return _cel("kain_ring70",p,frame,0,fade)
		if absf(amount-52.)<.1:return _cel("kain_ring52",p,frame,0,fade)
		return false
	var distance:float=p.distance_to(q)
	if distance<.1:return false
	return _cel("sera_muzzle24" if distance<32. else "sera_muzzle53",p,frame,_dir(q-p),fade)
func draw_projectile(p:Vector2,v:Vector2,clock:float)->bool:
	if v.length_squared()<.01:return false
	return _cel("sera_arrow",p,posmod(floori(clock*12.),12),_dir(v))
