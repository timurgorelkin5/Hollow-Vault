extends RefCounted
## Native mimic presentation only. All attack timing, HP, identity, aim,
## movement and real damage still belong to VaultCore.
const ROOT126="res://Artwork/Mimic126/"
const ROOT1210="res://Artwork/Mimic1210/"
const DURATION1210:float=1.
const EPS1210:float=.000001
const CELL126:=Vector2(64,64)
const PIVOT126:=Vector2(32,32)
const ROW_REVEAL:int=0
const ROW_IDLE:int=1
const ROW_WALK:int=2
const ROW_BITE:int=3
const ROW_SPIT:int=4
const ROW_HIT:int=5
const ROW_DEATH:int=6
const FPS126:float=12.
var g:Node2D
var cache:Dictionary={}
var token:String=""
var live_id:int=-1
var dead_id:int=-1
var alive:bool=false
var rank:int=1
var dir:int=2
var reveal_dir:int=2
var hurt_dir1210:int=2
var death_dir1210:int=2
var corpse1210:bool=false
var p:=Vector2.ZERO
var hp:float=0.
var clock:float=0.
var reveal_age:float=99.
var hit_age:float=99.
var release_age:float=99.
var death_age:float=99.
var wind:float=0.
var wind_total:float=0.
var motion:float=0.
var action:int=-1
var serial:int=-1
var moving:bool=false
var gait:float=0.
var gait_cel:int=0
var gait_tick:int=-1
var attack_type:String="bite"
var last_trace:Dictionary={}
func _init(host:Node2D):g=host
func reset():
	live_id=-1;dead_id=-1;alive=false;clock=0.;reveal_age=99.;hit_age=99.;release_age=99.;death_age=99.
	wind=0.;wind_total=0.;motion=0.;action=-1;serial=-1;moving=false;gait=0.;gait_cel=0;gait_tick=-1
	last_trace.clear()
	hurt_dir1210=2;death_dir1210=2;corpse1210=false
func _heading(v:Vector2,last:int=2)->int:
	if v.length_squared()<.0001:return last
	var angle:float=v.angle()
	if absf(wrapf(angle-last*PI*.25,-PI,PI))<PI*.15:return last
	return posmod(roundi(angle/(PI*.25)),8)
func _type(code:int,b:int)->String:
	if code in [1,7,10,13,16,20,23,25]:return "bite"
	if code in [17,11]:return "ray"
	if code in [5,29]:return "pulse"
	if code in [2,4,8,9,14,15,18,22,26,27,28]:return "spit"
	return "bite" if b in [6,7] else "ray" if b==5 else "pulse" if b==9 else "spit"
func _packet()->PackedFloat32Array:
	if g.core==null or not g.core.has_method("mimic_visual126"):return PackedFloat32Array()
	return g.core.mimic_visual126()
func _corpse_packet1210()->PackedFloat32Array:
	if g.core==null or not g.core.has_method("mimic_corpse1210"):return PackedFloat32Array()
	return g.core.mimic_corpse1210()
func _persist_heading1210():
	if alive and g.core!=null and g.core.has_method("mimic_set_visual_heading1210"):
		g.core.mimic_set_visual_heading1210(live_id,sample126().z)
func _native_ids()->PackedInt32Array:
	return g.core.enemy_identity112() if g.core!=null and g.core.has_method("enemy_identity112") else PackedInt32Array()
func _resolved_native()->bool:
	if g.core==null or g.menu or g.corridor_active:return false
	var lock:PackedFloat32Array=g.core.chest_lock_data()
	return lock.size()>=6 and int(lock[4]) in [2,3]
func update(dt:float):
	if g.core==null or g.menu or g.corridor_active or g.state.size()<35:
		reset();token="";return
	var room_token:String="%s:%d:%d"%[str(g.seed),int(g.state[8]),int(g.state[9])]
	if room_token!=token:
		reset();token=room_token
	var delta:float=clampf(dt,0.,.10)
	clock+=delta;reveal_age+=delta;hit_age+=delta;release_age+=delta;death_age+=delta
	var m:PackedFloat32Array=_packet()
	if m.size()<13:
		var body1210:PackedFloat32Array=_corpse_packet1210()
		if body1210.size()==6:
			var id1210:int=int(body1210[0])
			# Real kill starts the animation once; a room revisit or native
			# preview immediately renders the inert final cel instead.
			if alive and live_id==id1210:death_age=0.
			elif dead_id!=id1210:death_age=DURATION1210
			dead_id=id1210;corpse1210=true;alive=false;live_id=-1
			p=Vector2(body1210[1],body1210[2]);rank=clampi(int(body1210[3]),0,3);death_dir1210=posmod(int(body1210[4]),8)
		elif alive:
			# Compatibility with an older native DLL during isolated QA.
			if _resolved_native():
				death_age=0.;dead_id=live_id;death_dir1210=sample126().z
			alive=false;live_id=-1;corpse1210=false
		else:corpse1210=false
		return
	var current_id:int=int(m[0])
	var q:=Vector2(m[1],m[2])
	var player:=Vector2(g.state[0],g.state[1])
	var aim:=Vector2(m[9],m[10])
	var next_wind:float=maxf(0.,m[6])
	var next_motion:float=maxf(0.,m[8])
	var next_serial:int=int(m[11])
	var next_code:int=int(m[7])
	if not alive or current_id!=live_id:
		live_id=current_id;alive=true;dead_id=-1;corpse1210=false;death_age=99.;hit_age=99.;release_age=99.;reveal_age=0.
		p=q;rank=clampi(int(m[12]),0,3);hp=m[3];moving=false;gait=0.;gait_tick=-1
		dir=_heading(player-q,2);reveal_dir=dir;hurt_dir1210=dir;death_dir1210=dir
		wind=next_wind;wind_total=next_wind;motion=next_motion;serial=next_serial;action=next_code
		attack_type=_type(next_code,int(g.state[8]))
		_persist_heading1210()
		return
	var move_delta:Vector2=q-p
	moving=move_delta.length_squared()>.000225
	if moving:
		gait+=move_delta.length()
		var tick:int=floori(clock*FPS126)
		if tick!=gait_tick:gait_cel=posmod(floori(gait/3.),12);gait_tick=tick
	if next_wind>0.0001:
		if serial!=next_serial or wind<=0.0001:
			wind_total=next_wind;release_age=99.;action=next_code;attack_type=_type(next_code,int(g.state[8]))
		else:wind_total=maxf(wind_total,next_wind)
		dir=_heading(aim,dir)
	elif wind>0.0001 or (next_motion>0.0001 and motion<=0.0001):
		# Actual Rust transition from wind-up to release OR actual lunge.
		release_age=0.
		attack_type=_type(action,int(g.state[8]))
		dir=_heading(aim,dir)
	elif next_motion>0.0001 or release_age<.50:
		dir=_heading(aim,dir)
	elif moving:
		dir=_heading(move_delta,dir)
	elif hit_age>=1.:
		dir=_heading(player-q,dir)
	if m[3]<hp-.001:
		hit_age=0.;hurt_dir1210=dir
	p=q;hp=m[3];wind=next_wind;motion=next_motion;serial=next_serial
	if next_code>=0:action=next_code
	_persist_heading1210()
func _texture(path:String,expected:Vector2i)->Texture2D:
	if cache.has(path):return cache[path] as Texture2D
	if not ResourceLoader.exists(path):return null
	var tex=load(path) as Texture2D
	if tex==null or Vector2i(tex.get_size())!=expected:return null
	cache[path]=tex
	return tex
func _atlas_path(r:int,d:int)->String:
	return ROOT126+"mimic_rank%d_dir%d.png"%[clampi(r,0,3),posmod(d,8)]
func _body(r:int,d:int,at:Vector2,row:int,frame:int)->bool:
	var tex:Texture2D=null
	var source:=Rect2(clampi(frame,0,11)*64,clampi(row,0,6)*64,64,64)
	var authored1210:bool=false
	var render_cell1210:=CELL126
	var render_pivot1210:=PIVOT126
	var path1210:String=_atlas_path(r,d)
	if row==ROW_HIT or row==ROW_DEATH:
		var action1210:String="hurt" if row==ROW_HIT else "death"
		var new_path1210:String=ROOT1210+"mimic_%s_rank%d_dir%d.png"%[action1210,clampi(r,0,3),posmod(d,8)]
		var next_cell1210:=Vector2(72,80) if row==ROW_DEATH else CELL126
		tex=_texture(new_path1210,Vector2i(next_cell1210.x*12.,next_cell1210.y))
		if tex!=null:
			render_cell1210=next_cell1210;render_pivot1210=render_cell1210*.5
			source=Rect2(clampi(frame,0,11)*render_cell1210.x,0,render_cell1210.x,render_cell1210.y)
			authored1210=true;path1210=new_path1210
	if tex==null:tex=_texture(path1210,Vector2i(12*64,7*64))
	if tex==null:return false
	g.draw_texture_rect_region(tex,Rect2((at-render_pivot1210).round(),render_cell1210),source,Color.WHITE,false,true)
	last_trace={"id":live_id,"rank":r,"direction":d,"row":row,"frame":frame,"source":source,"position":at,"world_actor":true,"authored1210":authored1210,"path1210":path1210,"pivot1210":render_pivot1210,"dest1210":Rect2((at-render_pivot1210).round(),render_cell1210)}
	return true
func sample126()->Vector3i:
	# A native HP loss always begins its new authored reaction even in the
	# initial reveal. Locked hurt direction prevents a mismatched flinch.
	# Attack release can interrupt after the protected initial response;
	# native attack/HP timing is never modified.
	if hit_age<.42 or (hit_age<DURATION1210-EPS1210 and wind<=.0001 and release_age>=.50):
		return Vector3i(ROW_HIT,clampi(floori(hit_age*FPS126+EPS1210),0,11),hurt_dir1210)
	if reveal_age<1. and wind<=.0001 and release_age>=.50:return Vector3i(ROW_REVEAL,clampi(floori(reveal_age*FPS126),0,11),reveal_dir)
	var row:int=ROW_BITE if attack_type=="bite" else ROW_SPIT
	if wind>.0001:return Vector3i(row,clampi(floori((1.-wind/maxf(.001,wind_total))*6.),0,5),dir)
	if motion>.0001 or release_age<.50:return Vector3i(row,clampi(6+floori(release_age*FPS126),6,11),dir)
	if moving:return Vector3i(ROW_WALK,gait_cel,dir)
	return Vector3i(ROW_IDLE,posmod(floori(clock*FPS126),12),dir)
func draw_fx126():
	if not alive or release_age>=1.:return
	var tex=_texture(ROOT126+"mimic_fx_%s.png"%attack_type,Vector2i(768,512))
	if tex==null:return
	var frame:int=clampi(floori(release_age*FPS126),0,11)
	g.draw_texture_rect_region(tex,Rect2((p-PIVOT126).round(),CELL126),Rect2(frame*64,dir*64,64,64),Color.WHITE,false,true)
func draw_live(a:PackedFloat32Array,i:int,b:int)->bool:
	if i+7>=a.size() or a[i+5]>0:return false
	if not alive and death_age>=1.:update(0.)
	var ids:PackedInt32Array=_native_ids()
	var index:int=floori(float(i)/8.)
	if index>=ids.size():return false
	var stable:int=ids[index]
	if stable==dead_id and death_age<DURATION1210-EPS1210:return true
	if not alive or stable!=live_id:return false
	var pose:=sample126()
	var ok:bool=_body(rank,pose.z,Vector2(a[i],a[i+1]),pose.x,pose.y)
	if ok:draw_fx126()
	return ok
func death_active()->bool:return dead_id>=0 and death_age<DURATION1210-EPS1210
func has_corpse1210()->bool:return corpse1210 or _corpse_packet1210().size()==6
func draw_death():
	if not death_active() and not corpse1210:return
	_body(rank,death_dir1210,p,ROW_DEATH,clampi(floori(death_age*FPS126+EPS1210),0,11))
func draw_corpse_preview1210(r:int,d:int,at:Vector2)->bool:
	return _body(r,d,at,ROW_DEATH,11)
func draw_preview(r:int,d:int,at:Vector2,time:float)->bool:
	return _body(r,d,at,ROW_IDLE,posmod(floori(time*FPS126),12))
