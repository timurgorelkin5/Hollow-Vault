extends "res://BossWalk118.gd"
const Death129=preload("res://BossDeath129Meta.gd")
## Approved original Astra boss art. Native gameplay attack codes, frame-based
## body banks, and distance-based locomotion inherited from BossWalk118.
const HURT_ROOT1211="res://Artwork/BossHurt1211/"
var hurt_dir1211:int=0
var hurt_serial1211:int=-1
const NYARL119="res://Artwork/Nyarl117/"
const ATTACK_ROOT119="res://Artwork/BossAttack119/"
const ATTACK_CODES119={4:[[500,501,502,505,1108,1128],[504,506,505,502,501,1109,1129]],5:[[600,601,602,603,1110,1130],[604,605,606,602,601,1111,1131]],7:[[800,801,802,803,1114,1134],[804,805,806,800,807,1115,1135]],8:[[900,901,902,903,1116,1136],[904,905,906,902,901,1117,1137]],9:[[1000,1001,1002,1003,1118,1138,1140],[1005,1006,1007,1003,1000,1119,1139,1141]]}
const YogHelper119=preload("res://YogLiving118.gd")
var yog118=YogHelper119.new()
var action_code118:int=-1
var action_serial118:int=-1
var action_phase118:int=-1
var action_id118:int=-1
var action_wind118:float=0.
var action_wind_total118:float=0.
var action_release118:float=99.
var action_slot118:int=-1
var trace118={}
func reset():
	super()
	if internal_update113:return
	action_code118=-1;action_serial118=-1;action_phase118=-1;action_id118=-1
	action_wind118=0.;action_wind_total118=0.;action_release118=99.;action_slot118=-1
	trace118.clear()
	hurt_dir1211=0;hurt_serial1211=-1
	if yog118!=null:yog118.reset()
func path101(b:int,ph:int,sector:int,left:bool)->String:
	if b==6 and yog118!=null:return yog118.body_path(ph,sector)
	return super(b,ph,sector,left)
func _custom_action118()->bool:
	return biome>=4 and biome<=9
func _group10()->String:
	var inherited=super()
	if not _custom_action118() or inherited in ["hit","transition","ensemble_windup113","ensemble_active113","phrase_windup112","phrase_active112","phrase_recover112"]:
		return inherited
	if action_code118>=0:
		if action_wind118>.0001:return "windup"
		if action_release118<.25:return "strike"
		if action_release118<.68:return "recovery"
	return inherited
func _candidate10(group:String,slot:int)->int:
	var old=super(group,slot)
	if not _custom_action118():return old
	match group:
		"windup":
			var pr=clampf(1.-action_wind118/maxf(.001,action_wind_total118),0.,1.)
			action_slot118=clampi(floori(pr*8.),0,7)
			return 16+int(action_slot118/2)
		"phrase_windup112":
			var pr=clampf(1.-phrase112[3]/maxf(.001,phrase112[4]),0.,1.) if phrase112.size()>4 else 0.
			action_slot118=clampi(floori(pr*8.),0,7)
			return 16+int(action_slot118/2)
		"strike":
			action_slot118=8+clampi(floori(clampf(action_release118/.25,0.,.9999)*8.),0,7)
			return 16+int(action_slot118/2)
		"linked_strike102":
			action_slot118=8+posmod(slot,8)
			return 16+int(action_slot118/2)
		"phrase_active112":
			var beat=int(phrase112[5]) if phrase112.size()>5 else 0
			action_slot118=8+posmod(slot+beat,8)
			return 16+int(action_slot118/2)
		"recovery":
			action_slot118=16+clampi(floori(clampf((action_release118-.25)/.43,0.,.9999)*8.),0,7)
			return 16+int(action_slot118/2)
		"ensemble_windup113":
			var pr=clampf(1.-ensemble113[3]/maxf(.001,ensemble113[4]),0.,1.) if ensemble113.size()>4 else 0.
			action_slot118=clampi(floori(pr*8.),0,7)
			return 16+int(action_slot118/2)
		"ensemble_active113":
			action_slot118=8+posmod(slot+(int(ensemble113[5]) if ensemble113.size()>5 else 0),8)
			return 16+int(action_slot118/2)
		"phrase_recover112":
			var pr=clampf(1.-phrase112[3]/maxf(.001,phrase112[4]),0.,1.) if phrase112.size()>4 else 0.
			action_slot118=16+clampi(floori(pr*8.),0,7)
			return 16+int(action_slot118/2)
		_:action_slot118=-1
	return old
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
	var d=clampf(dt,0.,.10)
	if action_packet118.size()>=10:
		var identity=int(action_packet118[1])
		var ph=int(action_packet118[4]);var serial=int(action_packet118[5]);var code=int(action_packet118[2]);var wind=float(action_packet118[3])
		if identity!=action_id118 or ph!=action_phase118:
			action_code118=-1;action_serial118=-1;action_release118=99.;action_wind_total118=0.;action_wind118=0.
			action_id118=identity;action_phase118=ph
		if code>=0:
			if code!=action_code118 or serial!=action_serial118:
				action_code118=code;action_serial118=serial;action_wind_total118=maxf(.001,wind)
			action_wind118=wind;action_release118=0.
		else:
			action_wind118=0.;action_release118+=d
	else:
		action_code118=-1;action_id118=-1;action_serial118=-1;action_wind118=0.;action_release118=99.
	super(dt,s,a,hazards,shots)
	if hurt_serial09!=hurt_serial1211:
		hurt_serial1211=hurt_serial09
		hurt_dir1211=posmod(body_dir113,8)
	if yog118!=null:yog118.update(self)
func _selected_attack118()->int:
	if biome==9 and ensemble113.size()>=12 and int(ensemble113[2])>0:return 1140+int(ensemble113[1])
	if _stage112()>0 and phrase112.size()>0:return int(phrase112[0])
	return action_code118
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
	if i+7>=a.size() or a[i+5]<=0:return false
	var ph=2 if a[i+3]<=a[i+4]*.5 else 1
	# Preserve the complete intermediate phase transition before any new hurt bank.
	if not (ph==2 and phase_age113<1.) and b>=4 and b<=9 and action_now=="hit" and hurt_age09<HURT_DURATION1211-.000001:
		var m=spec10(b,ph)
		var fw=int(m[0]);var fh=int(m[1]);var pivot=Vector2(m[5],m[6]);var p=Vector2(a[i],a[i+1]).round()
		var dir=posmod(hurt_dir1211,8)
		var path=HURT_ROOT1211+"boss_%d_phase%d_dir%d.png"%[b,ph,dir]
		var tex=_cached113(path,Vector2i(fw*6,fh))
		if tex!=null:
			var frame=clampi(floori((hurt_age09+.000001)*12.),0,5)
			if b==6 and yog118!=null:
				# Eyes keep orbiting and blinking at their independent native clock.
				yog118._compose(self,tex,p,fw,fh,pivot,frame,6,m,ph,dir,"hit")
			else:
				_one113(tex,p,fw,fh,pivot,frame,6,m)
				var src=Rect2(frame*fw,0,fw,fh)
				last_draw10={"biome":b,"phase":ph,"frame":frame,"action":"hit","center":p,"target":Rect2((p-pivot).round(),Vector2(fw,fh)),"source":src,"body_size":Vector2i(int(m[2]),int(m[3])),"sample_group":visual_group10,"sample_tick":visual_tick10,"sample_epoch":visual_epoch10,"render_scale112":1.0,"facing101":{"sector":dir,"atlas":path}}
			trace113.merge({"action":"hit","hurt1211":true,"path":path,"direction":dir,"frame":frame},true)
			trace118={"kind":"hurt","path":path,"frame":frame,"direction":dir,"serial":hurt_serial09}
			return true
	if b==6 and yog118!=null and yog118.draw(self,a,i,b,rec):return true
	if ph==2 and phase_age113<1.:return super(a,i,b,rec)
	if b==5 and ph==1:
		var m=spec10(b,ph);var fw=int(m[0]);var fh=int(m[1]);var pivot=Vector2(m[5],m[6]);var p=Vector2(a[i],a[i+1]).round()
		var group=_group10()
		if group=="hit":
			var path=NYARL119+"boss_5_hurt_dir%d.png"%body_dir113
			var tex=_cached113(path,Vector2i(fw*8,fh))
			if tex!=null:
				var frame=clampi(visual_frame10-32,0,7)
				_one113(tex,p,fw,fh,pivot,frame,8,m)
				trace118={"kind":"hurt","path":path,"frame":frame,"direction":body_dir113}
				return true
		if group in ["windup","strike","recovery","linked_strike102","phrase_windup112","phrase_active112","phrase_recover112"] and action_slot118>=0:
			var code=_selected_attack118()
			if code in [600,601,602,603,1110,1130]:
				var path=NYARL119+"boss_5_attack_%d_dir%d.png"%[code,body_dir113]
				var tex=_cached113(path,Vector2i(fw*6,fh*4))
				if tex!=null:
					var frame=clampi(action_slot118,0,23)
					_one113(tex,p,fw,fh,pivot,frame,6,m)
					trace118={"kind":"attack","code":code,"path":path,"frame":frame,"direction":body_dir113}
					return true
	# Native 4x3 attack banks for all other approved boss forms. Their
	# individual body cels are synchronized to actual Rust action identity.
	if ATTACK_CODES119.has(b) and not (b==5 and ph==1):
		var group=_group10()
		if group in ["windup","strike","recovery","linked_strike102","phrase_windup112","phrase_active112","phrase_recover112","ensemble_windup113","ensemble_active113"] and action_slot118>=0:
			var code=_selected_attack118()
			if code in ATTACK_CODES119[b][ph-1]:
				var m=spec10(b,ph);var fw=int(m[0]);var fh=int(m[1]);var pivot=Vector2(m[5],m[6]);var p=Vector2(a[i],a[i+1]).round()
				var path=ATTACK_ROOT119+"boss_%d_phase%d_code%d_dir%d.png"%[b,ph,code,body_dir113]
				var tex=_cached113(path,Vector2i(fw*4,fh*3))
				if tex!=null:
					var f=clampi(int(action_slot118/2),0,11)
					_one113(tex,p,fw,fh,pivot,f,4,m)
					trace118={"kind":"attack","code":code,"path":path,"frame":f,"direction":body_dir113}
					return true
	return super(a,i,b,rec)
# Phase-II alone gets the new collapse bank. Exact immutable world pivot;
# transparent padding accommodates the authored motion but never scales art.
func _death129_metadata()->Array:
	if death_b113<4 or death_b113>9 or death_phase113!=2:return []
	return Death129.CELLS.get("%d:2:%d"%[death_b113,death_dir113],[])
func _death129_texture(m:Array)->Texture2D:
	if m.size()!=4:return null
	var fw:int=int(m[0]);var fh:int=int(m[1])
	return _cached113("res://Artwork/BossDeath129/boss_%d_phase2_dir%d.png"%[death_b113,death_dir113],Vector2i(fw*6,fh*4))
func authored_death129_active()->bool:
	# Also queried by FX to suppress only a valid new authored final-phase body.
	return death_age113>=0. and death_age113<2.-.000001 and _death129_texture(_death129_metadata())!=null
func draw_death113():
	if death_age113>=2.-.000001:return
	var m:Array=_death129_metadata()
	var tex:Texture2D=_death129_texture(m)
	if tex!=null:
		var fw:int=int(m[0]);var fh:int=int(m[1]);var pivot=Vector2(m[2],m[3])
		var f=clampi(floori(death_age113*12.+.000001),0,23)
		# Match live sprite's integer logical position before subtracting its pivot.
		_one113(tex,death_pos113.round(),fw,fh,pivot,f,6,spec10(death_b113,2),false)
		trace113["action"]="death";trace113["direction"]=death_dir113;trace113["death129"]=true;trace113["world_position"]=death_pos113
		return
	# Missing, corrupt or legacy phase I always uses the existing renderer.
	# Yog keeps its original separately depth-sorted orbital-eye fallback.
	if death_b113==6 and yog118!=null:
		yog118.draw_death(self)
		return
	super()

