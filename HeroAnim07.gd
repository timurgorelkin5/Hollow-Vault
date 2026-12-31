extends RefCounted
## Pixel-exact body atlas player. Rust remains the sole authority for actions,
## hit tests, damage, charge, reload, movement and ultimate pulse timings.
const Frames=preload("Hero07Frames.gd")
const ROOT="res://Artwork/HeroCels07/"
const ULT_COLORS=[Color("#95e5e3"),Color("#e4d7a1"),Color("#bba7f1"),Color("#e6bc7e"),Color("#ad789e")]
var n:Node2D
var atlases:Dictionary={}
var clock=0.0
var walk_phase=0.0
var actual_moving=false
var old_p=Vector2.ZERO
var observed=false
var last_dash=0.0
var dash_total=.20
var roll_age=10.0
var reload_total=.0
var reload_prev=.0
var death_age=10.0
var dead_prev=false
var face=1.0
var current_frame=0
var current_action="idle"
var ultimate=PackedFloat32Array()
var serial=-1.0
var stage=-1.0
var pulse_age=10.0
func _init(node:Node2D):
	n=node
func reset():
	clock=0.;walk_phase=0.;actual_moving=false;observed=false;roll_age=10.;last_dash=0.;reload_total=0.;reload_prev=0.;death_age=10.;dead_prev=false;face=1.;current_frame=0;current_action="idle";ultimate=PackedFloat32Array();serial=-1.;stage=-1.;pulse_age=10.
func supply(id:int,tex:Texture2D):
	atlases[id]=tex
func _atlas(id:int)->Texture2D:
	if atlases.has(id):return atlases[id]
	var path=ROOT+"hero_%d.png"%id
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_width()!=528 or tex.get_height()!=384:return null
	atlases[id]=tex
	return tex
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
	if s.size()<35:return
	var d=clampf(dt,0.,.10);clock+=d;roll_age+=d;death_age+=d;pulse_age+=d
	var p=Vector2(s[0],s[1]);var delta=p-old_p if observed else Vector2.ZERO
	var travel=delta.length()
	actual_moving=observed and moving and travel>.02 and travel<22.
	if actual_moving:walk_phase=fposmod(walk_phase+travel*.45,8.)
	if absf(aim.x)>.04 and last_dash<=0.:face=signf(aim.x)
	var dash=s[34]
	if dash>0.0 and last_dash<=0:
		roll_age=0.;dash_total=maxf(.20,dash+d)
		if absf(delta.x)>.08:face=signf(delta.x)
	if dash>0:dash_total=maxf(dash_total,dash)
	last_dash=dash
	var reload=s[31]
	if reload>0 and reload_prev<=0:reload_total=maxf(.16,reload+d)
	if reload>0:reload_total=maxf(reload_total,reload)
	reload_prev=reload
	var dead=s[20]>0
	if dead and not dead_prev:death_age=0.
	dead_prev=dead
	ultimate=ud
	if ud.size()>=13:
		if ud[10]!=serial:serial=ud[10];pulse_age=0.;stage=ud[9]
		elif ud[9]!=stage:stage=ud[9];pulse_age=0.
	old_p=p;observed=true
func _frame_range(start:int,count:int,p:float)->int:
	return start+clampi(int(clampf(p,0.,.9999)*count),0,count-1)
func select_pose(s:PackedFloat32Array,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,recoil_age:float)->int:
	if s.size()<35:return 0
	var id=clampi(int(s[24]),0,4)
	var active_weapon=int(s[14+clampi(int(s[16]),0,1)])
	var att=attack_age<attack_len and attack_len>0
	var p=clampf(attack_age/maxf(.01,attack_len),0.,1.)
	if s[20]>0:
		current_action="death";current_frame=_frame_range(82,6,death_age/.55)
	elif ultimate.size()>=13 and ultimate[5]>0:
		current_action="ultimate"
		# Each of the 5 ultimate atlases is separately authored. Repeated
		# shots/cleaves use actual stage pulse phase rather than fictitious hits.
		var progress=clampf(ultimate[6],0,1)
		current_frame=_frame_range(70,12,progress)
		if id==1 and stage>0 and pulse_age<.12:current_frame=73+posmod(int(stage),7)
		if id==0 and stage>0 and pulse_age<.16:current_frame=72+posmod(int(stage)*2,9)
		if id==4 and stage>0 and pulse_age<.18:current_frame=73+posmod(int(stage)*2,8)
	elif att and attack_skill:
		current_action="skill";current_frame=_frame_range(62,8,p)
	elif s[34]>0 or roll_age<dash_total+.075:
		current_action="roll"
		var pr=1.0-s[34]/maxf(.01,dash_total) if s[34]>0 else minf(1.,roll_age/maxf(.01,dash_total+.075))
		current_frame=_frame_range(16,10,pr)
	elif s[28]>.025:
		current_action="damage";current_frame=_frame_range(56,6,1.-clampf(s[28]/.22,0,1))
	elif att and attack_weapon in [0,3,4,13,18]:
		current_action="melee";current_frame=_frame_range(26,8,p)
	elif recoil_age<.17 and active_weapon not in [0,3,4,13,18]:
		current_action="recoil";current_frame=_frame_range(42,6,recoil_age/.17)
	elif s[31]>0:
		current_action="reload";current_frame=_frame_range(48,8,1.-s[31]/maxf(.16,reload_total))
	elif recoil_age<.25 and active_weapon not in [0,3,4,13,18]:
		current_action="ranged";current_frame=_frame_range(40,2,(recoil_age-.17)/.08)
	elif att:
		current_action="ranged";current_frame=_frame_range(34,8,p)
	elif actual_moving or (moving and not observed):
		current_action="walk";current_frame=8+posmod(int(walk_phase),8)
	else:
		current_action="idle";current_frame=posmod(int(clock*6.),8)
	return current_frame
func snap(p:Vector2)->Vector2:
	return Vector2(roundf(p.x),roundf(p.y))
func _body(p:Vector2,id:int,frame:int,dir:float,c:Color)->bool:
	var tex=_atlas(id)
	if tex==null:return false
	n.draw_set_transform(snap(p),0.0,Vector2(-1.0 if dir<0 else 1.0,1.0))
	n.draw_texture_rect_region(tex,Rect2(-24,-32,48,48),Rect2((frame%11)*48,int(frame/11)*48,48,48),c,false,true)
	n.draw_set_transform(Vector2.ZERO)
	return true
func display(p:Vector2,id:int,time:float,moving:bool,dir:float)->bool:
	var frame=(8+posmod(int(time*9.0),8)) if moving else posmod(int(time*6.0),8)
	return _body(p,clampi(id,0,4),frame,dir,Color(1.05,1.05,1.05))
func echo(p:Vector2,id:int,dir:float,life:float)->bool:
	return _body(p,id,current_frame,dir,Color(.54,.69,.78,clampf(life,0,1)*.27))
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
	if s.size()<35:return {}
	var id=clampi(int(s[24]),0,4);var tex=_atlas(id)
	if tex==null:return {}
	var frame=select_pose(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
	var d=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
	if current_action in ["skill","melee"]:d=attack_dir.normalized() if attack_dir.length_squared()>.001 else d
	if current_action=="ultimate" and ultimate.size()>=13:
		var ud=Vector2(ultimate[7],ultimate[8])
		if ud.length_squared()>.001:d=ud.normalized()
	var dir=face if observed else face_hint
	if current_action!="roll" and absf(d.x)>.04:dir=signf(d.x)
	if dir==0:dir=1.
	# Ground contact is the same as the authored native pose, not a bob.
	var q=snap(p)
	for dy in range(-2,3):
		var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
		n.draw_rect(Rect2(q.x-r,q.y+5+dy,r*2+1,1),Color(0,0,0,.24))
	var tint=Color(1.05,1.05,1.05)
	if s[28]>0:tint=tint.lerp(Color(1.5,1.24,1.22),clampf(s[28]/.22,0,1))
	_body(q,id,frame,dir,tint)
	var h=Vector2(Frames.HAND[id][frame]);h.x*=dir
	var offset=float(Frames.ANGLE[id][frame])
	var weapon_dir=d.rotated(offset*dir)
	if current_action=="roll":weapon_dir=Vector2(dir,0).rotated(offset*dir)
	return {"hand":snap(q+h),"weapon_dir":weapon_dir,"draw_weapon":bool(Frames.WEAPON[id][frame]),"action":current_action,"frame":frame,"aim":d}
func _color(c:Color,a:float)->Color:
	return Color(c.r,c.g,c.b,clampf(a,0.,1.))
func _pixel(p:Vector2,c:Color,size:int=1):
	n.draw_rect(Rect2(snap(p)-Vector2(int(size/2),int(size/2)),Vector2(size,size)),c)
func _line(a:Vector2,b:Vector2,c:Color,w:float=1.):
	n.draw_line(snap(a),snap(b),c,w,false)
func _arc(p:Vector2,r:float,a:float,b:float,c:Color,w:float=1.,segments:int=28):
	if r<.1:return
	var pts=PackedVector2Array()
	for i in range(segments+1):pts.append(snap(p+Vector2.from_angle(lerpf(a,b,float(i)/segments))*r))
	n.draw_polyline(pts,c,w,false)
func _ring(p:Vector2,r:float,c:Color,w:float=1.):
	_arc(p,r,0.,TAU,c,w,48)
func _ticks(p:Vector2,r:float,c:Color,count:int,theta:float):
	for j in range(count):
		var d=Vector2.from_angle(theta+TAU*j/count)
		_line(p+d*(r-5.),p+d*r,c,1.)
func draw_ultimate_field(p:Vector2):
	# A subtle actual active field/anticipation only; never simulate damage.
	if ultimate.size()<13 or ultimate[5]<=0:return
	var id=clampi(int(ultimate[4]),0,4);var c=ULT_COLORS[id];var origin=Vector2(ultimate[11],ultimate[12]);var a=ultimate[6]
	match id:
		0:
			var r=52. if stage<=0 else 70.
			_ring(origin,r,_color(c,.12+.07*sin(clock*12.)),1.)
			_ticks(origin,r,_color(c,.32),12,clock*.9)
		1:
			var d=Vector2(ultimate[7],ultimate[8]).normalized()
			if d.length_squared()<.001:d=Vector2.RIGHT
			var q=p+d*42.
			_line(p+d*22.,q,_color(c,.33),1.)
			_line(q-d.orthogonal()*4.,q+d.orthogonal()*4.,_color(c,.43),1.)
		2:
			var r=30. if stage<=0 else [47.,76.,94.,108.,114.,114.][clampi(int(stage)-1,0,5)]
			_ring(origin,r,_color(c,.22),1.)
			_ticks(origin,r,_color(c,.36),8,clock*.16)
		3:
			if stage<=0:
				for j in range(6):
					var a0=j*TAU/6.+clock*.25
					_arc(origin,43.,a0,a0+.58,_color(c,.47),2.,10)
				_ticks(origin,43.,_color(c,.36),6,clock*.25)
		4:
			# Actual safe blink pulses supply their own path; no invented targets.
			_ring(p,12.,_color(c,.22+.10*sin(a*TAU*4.)),1.)
func draw_ultimate_fx(data:PackedFloat32Array):
	# New combat FX stride8; exact centers, endpoints, and radii come from Rust.
	for i in range(0,data.size()-7,8):
		var a=Vector2(data[i],data[i+1]);var b=Vector2(data[i+2],data[i+3]);var k=int(data[i+4]);var life=data[i+5];var total=data[i+6];var amount=data[i+7]
		if k<18 or k>22 or life<=0.:continue
		var f=clampf(life/maxf(.01,total),0.,1.)
		var t=1.-f;var c=ULT_COLORS[k-18];var d=(b-a).normalized()
		match k:
			18: # Kain, radius 70 with actual bullet cut traces
				if a.distance_squared_to(b)>.2:
					_line(a,b,_color(c,f*.52),1.);_line(b-d.orthogonal()*4.,b+d.orthogonal()*4.,_color(c.lightened(.5),f*.8),2.)
				else:
					var r=maxf(1.,amount)
					_ring(a,r,_color(c,f*.45),1.)
					for j in range(3):
						var z=clock*3.1+j*TAU/3.+t*1.1
						_arc(a,r*(.67+.1*j),z,z+1.2,_color(c.lightened(.2),f*.67),2.,22)
						_arc(a,r*(.63+.1*j),z-.1,z+.8,_color(c,f*.38),1.,20)
						_pixel(a+Vector2.from_angle(z+1.2)*r*(.67+.1*j),_color(Color("#e8ffff"),f*.91),2)
			19: # Sera actual short muzzle/spread segment; projectile engine draws bullets
				_line(a+d*9.,b,_color(c,f*.60),2.)
				_line(a+d*15.,b+d*2.,_color(Color("#fff2c2"),f*.85),1.)
				for j in [-1,1]:
					_line(b-d*9.,b-d*3.+d.orthogonal()*j*3.,_color(c,f*.64),1.)
			20: # Veyl exact expanding stasis pulse radius, no opaque fill
				var r=maxf(1.,amount)
				_ring(a,r,_color(c,f*.55),1.)
				_ring(a,r*(.65+.35*t),_color(c.lightened(.35),f*.43),2.)
				_ticks(a,r,_color(c,f*.75),12,clock*.18)
				for j in range(8):
					var q=a+Vector2.from_angle(j*TAU/8.+clock*.13)*r
					_line(q+Vector2(-3,0),q+Vector2(3,0),_color(c.lightened(.4),f*.68),1.)
					_line(q+Vector2(0,-3),q+Vector2(0,3),_color(c.lightened(.4),f*.68),1.)
			21: # Bran exact prep barrier 43 / slam shockwave 102
				if a.distance_squared_to(b)>.2:
					_line(a,b,_color(c,f*.4),1.);_pixel(b,_color(c.lightened(.6),f*.82),3)
				elif amount<=43.5:
					for j in range(6):
						var z=clock*.65+j*TAU/6.
						_arc(a,amount,z,z+.65,_color(c,f*.66),2.,12)
					_ring(a,amount,_color(c,f*.20),1.)
				else:
					_ring(a,amount,_color(c,f*.38),1.)
					_ring(a,amount*(.3+.7*t),_color(c.lightened(.23),f*.75),2.)
					for j in range(12):
						var u=Vector2.from_angle(j*TAU/12.+.2)
						var r=amount*(.28+.61*t)
						_line(a+u*(r-5.),a+u*r,_color(c,f*.72),2.)
						_pixel(a+u*r+u.orthogonal()*float(j%3-1)*3.,_color(c.darkened(.24),f*.6),2)
			22: # Ren, actual safe blink path and impact circles
				if a.distance_squared_to(b)>.3:
					for j in [-1,0,1]:
						var off=d.orthogonal()*j*2.
						_line(a+off,b+off,_color(c,f*(.60 if j==0 else .22)),1.)
					for j in range(6):
						var q=a.lerp(b,float(j)/6.)
						_pixel(q+Vector2(j%2-1,2-j%3),_color(c.lightened(.2),f*.61),2)
					_body(a,4,76,-1. if d.x<0. else 1.,_color(Color("#916184"),f*.24))
				elif amount>0.:
					_ring(a,amount,_color(c,f*.3),1.)
					for j in range(3):
						var z=clock*3.+j*TAU/3.
						_arc(a,amount*(.63+.12*j),z,z+.75,_color(c.lightened(.25),f*.72),2.,16)