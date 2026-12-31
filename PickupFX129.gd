extends RefCounted
## Pure native pickup flight and actual collection visuals. No attraction,
## movement, deletion, HP/mana/coin mutation, player pose or text.
const ROOT="res://Artwork/PickupFX129/"
const NAMES=["coin","mana","heart"]
const LIVE_STRIDE=6
const EVENT_STRIDE=8
var host:Node2D
var tex:Dictionary={}
var flight_trace:Array=[]
var catch_trace:Array=[]
func _init(canvas:Node2D):
	host=canvas
func _atlas(key:String,path:String,expected:Vector2i)->Texture2D:
	if tex.has(key):return tex[key]
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=expected:return null
	tex[key]=t
	return t
func prepare():
	for k in range(3):
		var name=NAMES[k]
		_atlas("idle:"+name,"res://Artwork/Pickup123/"+name+".png",Vector2i(384,32))
		_atlas("flight:"+name,ROOT+"flight_"+name+".png",Vector2i(480,640))
		_atlas("catch:"+name,ROOT+"catch_"+name+".png",Vector2i(576,48))
func draw_drop(k:int,p:Vector2,token:int,v:Vector2,clock:float)->bool:
	if k<0 or k>2:return false
	var name=NAMES[k]
	# Same unique native-body phase in idle and moving states. Stable token
	# prevents flicker as authoritative magnet moves the item each tick.
	var f=posmod(floori(maxf(0.,clock)*12.)+token%12+k*3,12)
	var moving=v.length_squared()>.0001
	var angle=0
	if moving:
		var t=_atlas("flight:"+name,ROOT+"flight_"+name+".png",Vector2i(480,640))
		if t==null:return false
		angle=posmod(roundi(v.angle()/TAU*16.),16)
		host.draw_texture_rect_region(t,Rect2(p.round()-Vector2(20,30),Vector2(40,40)),Rect2(f*40,angle*40,40,40),Color.WHITE,false,true)
	else:
		var t=_atlas("idle:"+name,"res://Artwork/Pickup123/"+name+".png",Vector2i(384,32))
		if t==null:return false
		host.draw_texture_rect_region(t,Rect2(p.round()-Vector2(16,25),Vector2(32,32)),Rect2(f*32,0,32,32),Color.WHITE,false,true)
	flight_trace.append({"token":token,"kind":k,"position":p.round(),"moving":moving,"angle":angle,"frame":f})
	return true
func draw_live(data:PackedFloat32Array,clock:float)->PackedFloat32Array:
	# Return unhandled native triples: caller can pass to existing draw_drops
	# to retain ammunition, armor, relics/keys etc. Exactly one draw per item.
	flight_trace.clear()
	var rest=PackedFloat32Array()
	for i in range(0,data.size()-LIVE_STRIDE+1,LIVE_STRIDE):
		var k=int(data[i+2]);var token=int(data[i+3]);var p=Vector2(data[i],data[i+1]);var v=Vector2(data[i+4],data[i+5])
		if not draw_drop(k,p,token,v,clock):
			rest.append_array(PackedFloat32Array([p.x,p.y,float(k)]))
	return rest
func draw_catches(data:PackedFloat32Array,player:Vector2)->int:
	# Events originate only from native successful pickup; never infer one
	# from disappearance or stale positions. Aura follows actual current hero,
	# not a separate fake character or frozen collection location.
	catch_trace.clear()
	var seen={}
	for i in range(0,data.size()-EVENT_STRIDE+1,EVENT_STRIDE):
		var serial=int(data[i]);var k=int(data[i+1]);var age=data[i+6];var ttl=data[i+7]
		if k<0 or k>2 or ttl<=0. or age<0. or age>=ttl or seen.has(serial):continue
		seen[serial]=true
		var t=_atlas("catch:"+NAMES[k],ROOT+"catch_"+NAMES[k]+".png",Vector2i(576,48))
		if t==null:continue
		var stepped=floorf(age*12.+.00001)/12.
		var f=clampi(floori(stepped/ttl*12.+.00001),0,11)
		var q=player.round()
		host.draw_texture_rect_region(t,Rect2(q-Vector2(24,28),Vector2(48,48)),Rect2(f*48,0,48,48),Color.WHITE,false,true)
		catch_trace.append({"serial":serial,"kind":k,"frame":f,"position":q,"source":Vector2(data[i+2],data[i+3]),"caught_at":Vector2(data[i+4],data[i+5])})
	return catch_trace.size()

