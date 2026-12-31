extends RefCounted
## Pixel-authored native Ren ultimate cels. No procedural lines or sprite scaling.
## Actual native combat packet 22 supplies four endpoints/stage, and radius43 impact.
const ROOT="res://Artwork/UltimateCombat127/"
const FPS=12.0
var canvas:Node2D
var atlases:Dictionary={}
var last_stage:int=1
var last_sector:int=0
var last_end:=Vector2(INF,INF)
var last_draw:Array=[]
func _init(n:Node2D):
	canvas=n
func _atlas(name:String,size:int,count:int)->Texture2D:
	if atlases.has(name):return atlases[name] as Texture2D
	var p=ROOT+name+".png"
	if not ResourceLoader.exists(p):return null
	var tex=load(p) as Texture2D
	if tex==null or tex.get_width()!=size*count or tex.get_height()!=size:return null
	atlases[name]=tex
	return tex
func preload_all()->void:
	_atlas("ren_cast",64,3)
	for stage in range(1,5):
		for dir in range(8):
			_atlas("ren_depart_%d_%d"%[stage,dir],64,4)
			_atlas("ren_arrival_%d_%d"%[stage,dir],64,4)
			_atlas("ren_trail_%d_%d"%[stage,dir],48,4)
			_atlas("ren_impact_%d_%d"%[stage,dir],96,3)
func _frame(life:float,total:float,count:int)->int:
	return clampi(floori(maxf(0.,total-life)*FPS+.00001),0,count-1)
func _cel(name:String,pos:Vector2,size:int,count:int,frame:int)->bool:
	var tex=_atlas(name,size,count)
	if tex==null:return false
	var center=pos.round()
	var rect=Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size)
	var src=Rect2(frame*size,0,size,size)
	canvas.draw_texture_rect_region(tex,rect,src,Color.WHITE,false,true)
	last_draw.append({"name":name,"center":center,"frame":frame,"source":src,"target":rect})
	return true
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float,amount:float)->bool:
	last_draw.clear()
	if k!=22 or life<=0. or total<=0. or not p.is_finite() or not q.is_finite():return false
	if amount<.5:
		return _cel("ren_cast",p,64,3,_frame(life,total,3))
	if amount>10.:
		# Impact packet follows its corresponding blink packet in the native array.
		# At degenerate short/blocked moves, backup orientation remains stable.
		var stage=last_stage if p.distance_to(last_end)<2. else 1
		var sector=last_sector if p.distance_to(last_end)<2. else 0
		return _cel("ren_impact_%d_%d"%[stage,sector],p,96,3,_frame(life,total,3))
	if amount<1. or amount>4.5:return false
	var stage=clampi(roundi(amount),1,4)
	var delta=q-p
	var sector=last_sector if delta.length_squared()<.3 else posmod(roundi(delta.angle()/(PI*.25)),8)
	last_stage=stage;last_sector=sector;last_end=q
	var frame=_frame(life,total,4)
	var names=["ren_depart_%d_%d"%[stage,sector],"ren_arrival_%d_%d"%[stage,sector],"ren_trail_%d_%d"%[stage,sector]]
	# Validate all cels before drawing to avoid partial fallback + duplicated effects.
	if _atlas(names[0],64,4)==null or _atlas(names[1],64,4)==null or _atlas(names[2],48,4)==null:return false
	var distance=delta.length()
	if distance>18.:
		# Each cell stays at native scale and uses the actual safe path, with
		# discrete directional artwork rather than rotated or stretched textures.
		var count=clampi(ceili(distance/19.)-1,1,6)
		for j in range(1,count+1):
			_cel(names[2],p.lerp(q,float(j)/float(count+1)),48,4,frame)
	_cel(names[0],p,64,4,frame)
	_cel(names[1],q,64,4,frame)
	return true

