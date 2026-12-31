extends RefCounted
# Live native raster attacks, solely from real Rust hazard/shot packets.
const MANIFEST=preload("res://BossAttack101Manifest.gd")
const PATH="res://Artwork/BossAttacks101/"
const ARENA=Rect2(42,68,556,246)
const FPS=12.0
const REQUIRED=[
 ["h4s3","h5s1","h6s2","h16s0","h18s0","p0","p3"],
 ["h1s0","h7s1","h8s2","h8s0","h16s0","h18s0","p5","p7"],
 ["h9s3","h9s0","h10s2","h2s0","h11s1","h16s0","h18s0","p10","p11"],
 ["h13s2","h12s1","h13s0","h14s1","h3s0","h16s0","h18s0","p14","p15"],
 ["h25s1","h26s2","h27s0","h16s0","h18s0","p18","p19"],
 ["h29s0","h28s3","h30s1","h16s0","h18s0","p21","p22","p23"],
 ["h31s2","h31s0","h32s1","h33s2","h16s0","h18s0","p25","p26","p27"],
 ["h34s1","h35s0","h35s2","h34s3","h36s0","h18s0","p29","p30","p31"],
 ["h37s1","h38s0","h39s2","h39s0","h38s1","h37s3","h16s0","h18s0","p33","p34","p35"],
 ["h40s2","h41s1","h42s0","h43s0","h43s2","h44s1","h16s0","h18s0","p37","p39"]
]
var n:Node2D
var entries:Dictionary={}
var textures:Dictionary={}
var failed:Dictionary={}
var selected_biome:int=-1
var drawn_ids:Dictionary={}
var drawn_polygons:int=0
var skip_count:int=0
var missing_count:int=0
func _init(node:Node2D):
	n=node
	for row in MANIFEST.ENTRIES:
		var b:int=int(row["biome"])
		var key:String=str(row["key"])
		entries[_id(b,key)]=row
func _id(b:int,key:String)->String:
	return str(b)+":"+key
func reset():
	selected_biome=-1
	drawn_ids.clear()
	drawn_polygons=0
	skip_count=0
	missing_count=0
func prepare_biome(b:int):
	if b==selected_biome:return
	selected_biome=b
	if b<0 or b>=REQUIRED.size():return
	for raw in REQUIRED[b]:
		var key:String=str(raw)
		_texture(b,key)
func coverage(load_all:bool=false)->Dictionary:
	var missing:Array=[]
	var count:int=0
	for b in range(REQUIRED.size()):
		for raw in REQUIRED[b]:
			var key:String=str(raw)
			if not entries.has(_id(b,key)) or (load_all and _texture(b,key)==null):
				missing.append(_id(b,key))
			else:count+=1
	return {"present":count,"missing":missing}
func _texture(b:int,key:String)->Texture2D:
	var uid:String=_id(b,key)
	if textures.has(uid):return textures[uid]
	if failed.has(uid):return null
	if not entries.has(uid):return null
	var e:Dictionary=entries[uid]
	var path:String=PATH+str(e["file"])
	if not ResourceLoader.exists(path):
		failed[uid]=true
		push_warning("BossAttack101 missing "+uid+" "+path)
		return null
	var tex:Texture2D=load(path) as Texture2D
	if tex==null or tex.get_width()!=int(e["cw"])*12 or tex.get_height()!=int(e["ch"]) or int(e["frames"])!=12:
		failed[uid]=true
		push_warning("BossAttack101 invalid 12-cel atlas "+uid)
		return null
	textures[uid]=tex
	return tex
func _frame(age:float)->int:
	return posmod(int(floor(maxf(0.0,age)*FPS)),12)
func _entry(b:int,key:String)->Dictionary:
	return entries.get(_id(b,key),{})
func _note(b:int,key:String):
	var uid:String=_id(b,key)
	drawn_ids[uid]=int(drawn_ids.get(uid,0))+1
func _uv(e:Dictionary,frame:int,local:Vector2)->Vector2:
	# Half-texel inset prevents sampling the neighboring animation cell.
	var cw:float=float(e["cw"])
	var ch:float=float(e["ch"])
	return Vector2((float(frame)*cw+.5+clampf(local.x,0,1)*(cw-1))/(cw*12.0),(.5+clampf(local.y,0,1)*(ch-1))/ch)
func _axis(v:Vector2,a:int)->float:
	return v.x if a<2 else v.y
func _inside(v:Vector2,a:int,bound:float)->bool:
	return _axis(v,a)>=bound if a%2==0 else _axis(v,a)<=bound
func _clip(points:PackedVector2Array,uvs:PackedVector2Array)->Array:
	# Textured materials clip to the playable room, not HUD.
	var p:PackedVector2Array=points
	var u:PackedVector2Array=uvs
	var limits=[ARENA.position.x,ARENA.end.x,ARENA.position.y,ARENA.end.y]
	for axis in range(4):
		if p.size()<3:return [PackedVector2Array(),PackedVector2Array()]
		var bound:float=float(limits[axis])
		var out:PackedVector2Array=PackedVector2Array()
		var tex:PackedVector2Array=PackedVector2Array()
		var j:int=p.size()-1
		var prev_in:bool=_inside(p[j],axis,bound)
		for i in range(p.size()):
			var now_in:bool=_inside(p[i],axis,bound)
			if prev_in!=now_in:
				var dv:float=_axis(p[i],axis)-_axis(p[j],axis)
				if absf(dv)>.00001:
					var f:float=clampf((bound-_axis(p[j],axis))/dv,0,1)
					out.append(p[j].lerp(p[i],f))
					tex.append(u[j].lerp(u[i],f))
			if now_in:
				out.append(p[i]);tex.append(u[i])
			j=i;prev_in=now_in
		p=out;u=tex
	return [p,u]
func _polygon(points:PackedVector2Array,local:PackedVector2Array,e:Dictionary,frame:int,tex:Texture2D):
	if points.size()<3 or points.size()!=local.size():return
	var clip_needed:bool=false
	for q in points:
		if q.x<ARENA.position.x or q.x>ARENA.end.x or q.y<ARENA.position.y or q.y>ARENA.end.y:
			clip_needed=true;break
	var p:PackedVector2Array=points
	var u:PackedVector2Array=local
	if clip_needed:
		var clipped:Array=_clip(points,local)
		p=clipped[0];u=clipped[1]
	if p.size()<3:return
	var pp:=PackedVector2Array()
	var uu:=PackedVector2Array()
	for i in range(p.size()):
		if pp.is_empty() or pp[pp.size()-1].distance_squared_to(p[i])>.0001:
			pp.append(p[i])
			uu.append(_uv(e,frame,u[i]))
	if pp.size()>2 and pp[0].distance_squared_to(pp[pp.size()-1])<=.0001:
		pp.remove_at(pp.size()-1);uu.remove_at(uu.size()-1)
	if pp.size()<3:return
	var area:float=0.0
	for j in range(pp.size()):
		area+=pp[j].cross(pp[(j+1)%pp.size()])
	if absf(area)<.05:return
	n.draw_polygon(pp,PackedColorArray([Color.WHITE]),uu,tex)
	drawn_polygons+=1
func _disk(p:Vector2,r:float,e:Dictionary,frame:int,tex:Texture2D):
	# A complete radial material atlas clipped to the live disk radius.
	var p0:Vector2=p.round()
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var count:int=clampi(int(ceil(r*.9)),16,64)
	for j in range(count):
		var d:Vector2=Vector2.from_angle(TAU*j/float(count))
		points.append(p0+d*r)
		uv.append(Vector2(.5,.5)+d*.5)
	_polygon(points,uv,e,frame,tex)
func _cap(p:Vector2,d:Vector2,r:float,sign0:float,e:Dictionary,frame:int,tex:Texture2D):
	var normal:Vector2=d.orthogonal()
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var count:int=clampi(int(ceil(r*.9)),8,18)
	for j in range(count+1):
		var a:float=-PI*.5+PI*j/float(count)
		var xx:float=cos(a)*sign0
		var yy:float=sin(a)
		points.append(p+(d*xx+normal*yy)*r)
		uv.append(Vector2(.5+.5*xx,.5+.5*yy))
	_polygon(points,uv,e,frame,tex)
func _beam(p:Vector2,q:Vector2,r:float,e:Dictionary,frame:int,tex:Texture2D):
	# The real capsule tiled longitudinally; last segment samples a fraction.
	var length:float=p.distance_to(q)
	if length<.1:
		_disk(p,r,e,frame,tex);return
	var d:Vector2=(q-p)/length
	var normal:Vector2=d.orthogonal()
	var natural:float=float(e["cw"])/maxf(1.0,float(e["ch"]))
	var step:float=clampf(2.0*r*natural,8.0,48.0)
	var count:int=clampi(int(ceil(length/step)),1,128)
	if length/float(count)>step:step=length/float(count)
	for j in range(count):
		var lo:float=j*step
		var hi:float=minf(length,lo+step)
		if hi<=lo+.01:continue
		var a:Vector2=p+d*lo
		var z:Vector2=p+d*hi
		var frac:float=(hi-lo)/step
		_polygon(PackedVector2Array([a-normal*r,z-normal*r,z+normal*r,a+normal*r]),
			PackedVector2Array([Vector2(0,0),Vector2(frac,0),Vector2(frac,1),Vector2(0,1)]),e,frame,tex)
	_cap(p,d,r,-1,e,frame,tex)
	_cap(q,d,r,1,e,frame,tex)
func _ring(p:Vector2,r:float,width:float,e:Dictionary,frame:int,tex:Texture2D):
	# Real moving damage annulus; adjoining textured trapezoids, no tell outline.
	var ri:float=maxf(0.0,r-width)
	var ro:float=maxf(.5,r+width)
	var step:float=clampf(2.0*width*float(e["cw"])/maxf(1.0,float(e["ch"])),8,36)
	var count:int=clampi(int(ceil(TAU*maxf(r,1.0)/step)),12,128)
	var dtheta:float=TAU/float(count)
	for j in range(count):
		var a:Vector2=Vector2.from_angle(j*dtheta)
		var z:Vector2=Vector2.from_angle((j+1)*dtheta)
		if ri<=.01:
			_polygon(PackedVector2Array([p,p+a*ro,p+z*ro]),
				PackedVector2Array([Vector2(.5,1),Vector2(0,0),Vector2(1,0)]),e,frame,tex)
		else:
			_polygon(PackedVector2Array([p+a*ri,p+a*ro,p+z*ro,p+z*ri]),
				PackedVector2Array([Vector2(0,1),Vector2(0,0),Vector2(1,0),Vector2(1,1)]),e,frame,tex)
func _sector(p:Vector2,q:Vector2,r:float,theta:float,e:Dictionary,frame:int,tex:Texture2D):
	# Radial tiles clipped to the active melee wedge. No painted geometric fill.
	var delta:Vector2=q-p
	var angle:float=delta.angle() if delta.length_squared()>.001 else 0.0
	var half:float=clampf(theta,.04,PI)
	var step:float=clampf(float(e["cw"]),14,42)
	var radial_count:int=clampi(int(ceil(r/step)),1,32)
	if r/float(radial_count)>step:step=r/float(radial_count)
	for k in range(radial_count):
		var r0:float=k*step
		var r1:float=minf(r,r0+step)
		if r1<=r0+.01:continue
		var steps:int=clampi(int(ceil(2.0*half*maxf(8.0,r1)/maxf(6.0,float(e["ch"])))),1,42)
		var frac:float=(r1-r0)/step
		for j in range(steps):
			var a:Vector2=Vector2.from_angle(angle-half+half*2.0*j/float(steps))
			var z:Vector2=Vector2.from_angle(angle-half+half*2.0*(j+1)/float(steps))
			if r0<=.01:
				_polygon(PackedVector2Array([p,p+a*r1,p+z*r1]),
					PackedVector2Array([Vector2(0,.5),Vector2(frac,0),Vector2(frac,1)]),e,frame,tex)
			else:
				_polygon(PackedVector2Array([p+a*r0,p+a*r1,p+z*r1,p+z*r0]),
					PackedVector2Array([Vector2(0,0),Vector2(frac,0),Vector2(frac,1),Vector2(0,1)]),e,frame,tex)
func draw_hazard(b:int,kind:int,shape:int,p:Vector2,q:Vector2,r:float,w:float,warning_left:float,active_left:float,active_total:float)->bool:
	# True consumes this packet: no legacy duplicate. 17 and 32/3 are
	# harmless shot-warning envelopes, never rendered even if active.
	if warning_left>0.0 or active_left<=0.0 or kind==17 or (kind==32 and shape==3):
		skip_count+=1
		return true
	var key:String="h%ds%d"%[kind,shape]
	var e:Dictionary=_entry(b,key)
	if e.is_empty():return false
	var tex:Texture2D=_texture(b,key)
	if tex==null:
		missing_count+=1;return false
	var frame:int=_frame(maxf(0.0,active_total-active_left))
	match shape:
		0:_disk(p,maxf(.5,r),e,frame,tex)
		1:_beam(p,q,maxf(.5,r),e,frame,tex)
		2:_ring(p,maxf(.1,r),maxf(.1,w),e,frame,tex)
		3:_sector(p,q,maxf(.5,r),w,e,frame,tex)
		_:return false
	_note(b,key)
	return true
func draw_projectile(b:int,kind:int,p:Vector2,v:Vector2,clock:float)->bool:
	var key:String="p%d"%kind
	var e:Dictionary=_entry(b,key)
	if e.is_empty():return false
	var tex:Texture2D=_texture(b,key)
	if tex==null:
		missing_count+=1;return false
	var dir:Vector2=v.normalized() if v.length_squared()>.001 else Vector2.RIGHT
	var normal:Vector2=dir.orthogonal()
	var s:float=clampf(float(e.get("scale",1.0)),.35,2.0)
	var pvt:Array=e.get("pivot",[float(e["cw"])*.5,float(e["ch"])*.5])
	var pivot:Vector2=Vector2(float(pvt[0]),float(pvt[1]))
	var extent:Vector2=Vector2(float(e["cw"]),float(e["ch"]))
	var base:Vector2=p.round()-dir*pivot.x*s-normal*pivot.y*s
	var point1:Vector2=base+dir*extent.x*s
	var point2:Vector2=point1+normal*extent.y*s
	var point3:Vector2=base+normal*extent.y*s
	var frame:int=posmod(_frame(clock)+kind*3,12)
	_polygon(PackedVector2Array([base,point1,point2,point3]),
		PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),e,frame,tex)
	_note(b,key)
	return true

