extends RefCounted
## Mini-boss attack sprites: native projectile identity, exact collision geometry.
## Six themed families. Every cell is a separately rasterized sprite.
const ROOT="res://Artwork/MinibossFX1214/"
const FIRST=100
const LAST=105
const FRAMES=12
const DIRS=8
var n:Node2D
var atlases:Dictionary={}
var trace:Dictionary={}
var hazard_trace:Array=[]
func _init(canvas:Node2D):n=canvas
func _atlas(key:String,cell:Vector2i,rows:int)->Texture2D:
	if atlases.has(key):return atlases[key]
	var path=ROOT+key+".png"
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or Vector2i(t.get_size())!=Vector2i(cell.x*FRAMES,cell.y*rows):return null
	atlases[key]=t
	return t
func _dir(v:Vector2)->int:
	return posmod(roundi(v.angle()*DIRS/TAU),DIRS) if v.is_finite() and v.length_squared()>.0001 else 0
func _frame(age:float)->int:return posmod(floori(maxf(0.,age)*12.+.00001),FRAMES)
func _sprite(key:String,cell:Vector2i,rows:int,row:int,f:int,p:Vector2)->bool:
	var t=_atlas(key,cell,rows)
	if t==null or not p.is_finite():return false
	var source=Rect2(f*cell.x,row*cell.y,cell.x,cell.y)
	var target=Rect2(p.round()-Vector2(cell)*.5,Vector2(cell))
	n.draw_texture_rect_region(t,target,source,Color.WHITE,false,true)
	trace={"key":key,"row":row,"frame":f,"source":source,"target":target}
	return true
func draw_projectile(id:int,p:Vector2,v:Vector2,clock:float)->bool:
	if id<FIRST or id>LAST:return false
	return _sprite("flight_%d"%(id-FIRST),Vector2i(32,32),DIRS,_dir(v),_frame(clock),p)
func draw_impact(code:int,p:Vector2,q:Vector2,life:float,total:float)->bool:
	if code<640 or code>663 or life<=0. or total<=0.:return false
	var offset=code-640
	var family=posmod(offset,6)
	var mode=floori(float(offset)/6.)
	var f=clampi(floori(maxf(0.,total-life)*12.+.00001),0,11)
	return _sprite("impact_%d"%family,Vector2i(40,40),4*DIRS,mode*DIRS+_dir(q-p),f,p)
func draw_hazard(data:PackedFloat32Array,i:int,mapper:RefCounted)->bool:
	if i<0 or i+11>=data.size():return false
	var kind=int(data[i])
	if kind<100 or kind>111:return false
	# Never fall through to the legacy kind clamping. Warning only means
	# visual telegraph; actual gameplay damage remains in the native packet.
	var disk=kind>=106
	var family=kind-(106 if disk else 100)
	var shape=int(data[i+1])
	var p=Vector2(data[i+2],data[i+3]);var q=Vector2(data[i+4],data[i+5])
	var r=maxf(0.5,data[i+6]);var half=clampf(data[i+7],.04,PI)
	var warning=data[i+8]>0.
	var active=not warning and data[i+10]>0.
	if not warning and not active:return true
	if mapper==null or not p.is_finite() or not q.is_finite():return true
	if shape!=(0 if disk else 3):return true
	var cell=Vector2i(40,40) if disk else Vector2i(48,64)
	var key=("%s_%d_%s"%["disk" if disk else "sweep",family,"warn" if warning else "active"])
	var t=_atlas(key,cell,1)
	if t==null:return true
	var age=maxf(0.,data[i+9]-data[i+8]) if warning else maxf(0.,data[i+11]-data[i+10])
	var f=_frame(age)
	var e={"cw":cell.x,"ch":cell.y}
	# Existing native geometry mapper clips to room and matches real hazard
	# radius and continuous angle. Raster cells supply the entire pattern.
	# No aim quantization, no approximate warning shape or altered hitbox.
	if disk:mapper._disk(p,r,e,f,t)
	else:mapper._sector_once102(p,q,r,half,e,f,t)
	trace={"key":key,"kind":kind,"shape":shape,"position":p,"target":q,"radius":r,"half":half,"warning":warning,"frame":f}
	return true

