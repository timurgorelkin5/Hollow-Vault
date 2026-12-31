extends RefCounted
## Pure visual observer: only native packet changes drive these cels.
var g:Node2D
var stamp:RefCounted
var bank:Dictionary={}
var previous:Dictionary={}
var transitions:Dictionary={}
var room_key=""
var trace:Array=[]
const ROOT="res://Artwork/Environment1212/"
func _init(host:Node2D):
	g=host
	stamp=preload("res://ObstacleArt112.gd").new(host)
func atlas(name:String)->Texture2D:
	if bank.has(name):return bank[name]
	var path=ROOT+name+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	bank[name]=t
	return t
func _reset(key:String):
	room_key=key
	previous.clear()
	transitions.clear()
func _damage(hp:float)->int:
	return 2 if hp<.35 else (1 if hp<.75 else 0)
func _cel(name:String,p:Vector2,row:int,frame:int,dim:int=64,pivot:Vector2=Vector2(32,32))->bool:
	var t=atlas(name)
	if t==null:return false
	g.draw_texture_rect_region(t,Rect2(p.round()-pivot,Vector2(dim,dim)),Rect2(frame*dim,row*dim,dim,dim),Color.WHITE,false,true)
	return true
func observe(raw:PackedFloat32Array,flips:PackedFloat32Array,key:String,clock:float):
	if key!=room_key:_reset(key)
	var current:Dictionary={}
	var states:Dictionary={}
	for i in range(0,flips.size()-6,7):
		states[int(flips[i+2])]=clampi(int(flips[i+3]),0,2)
	for i in range(0,raw.size()-5,6):
		var id:int=int(raw[i+5])
		var item:Dictionary={"p":Vector2(raw[i],raw[i+1]),"k":clampi(int(raw[i+4]),0,2),"s":int(states.get(id,0)),"hp":clampf(raw[i+2]/maxf(.1,raw[i+3]),0.,1.)}
		current[id]=item
		if previous.has(id) and previous[id].s==0 and item.s>0:
			transitions[id]={"item":item,"time":clock,"destroyed":false}
	for id in previous:
		if not current.has(id):
			transitions[id]={"item":previous[id],"time":clock,"destroyed":true}
	previous=current
	for id in transitions.keys():
		if clock-float(transitions[id].time)>=1.0:transitions.erase(id)
func draw_covers(raw:PackedFloat32Array,flips:PackedFloat32Array,b:int,key:String,clock:float)->bool:
	if atlas("cover_flip_%d"%b)==null or atlas("cover_break_%d"%b)==null:
		return false
	observe(raw,flips,key,clock)
	trace.clear()
	for id in previous:
		var item:Dictionary=previous[id]
		var animated=false
		if transitions.has(id) and not transitions[id].destroyed:
			var e:Dictionary=transitions[id]
			var f:int=clampi(floori((clock-float(e.time))*12.),0,11)
			var row:int=((int(item.k)*2+int(item.s)-1)*3+_damage(float(item.hp)))*2+posmod(id,2)
			animated=_cel("cover_flip_%d"%b,item.p,row,f)
			trace.append(["flip",id,f,row])
		if not animated:stamp.draw_cover(b,item.p,item.k,item.s,item.hp,id)
	for id in transitions:
		var e:Dictionary=transitions[id]
		if not e.destroyed:continue
		var item:Dictionary=e.item
		var f:int=clampi(floori((clock-float(e.time))*12.),0,11)
		var row:int=((int(item.k)*3+int(item.s))*3+_damage(float(item.hp)))*2+posmod(id,2)
		_cel("cover_break_%d"%b,item.p,row,f)
		trace.append(["break",id,f,row])
	return true
