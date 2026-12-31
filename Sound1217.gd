extends RefCounted
const LIB=preload("res://Audio1217/Palette1217.gd").CLIPS
const MELEE=[0,3,4,13,16,18,21,22,23,24,25,26,38]
const CHARGE=[15,28,45,46,47,48,49,50]
const HEAVY=[3,7,9,15,22,23,25,31,32,33,35,36,46,48,49,50]
const EVENT={1:"equip",2:"glyph",3:"heal",4:"pickup",5:"portal",6:"error",7:"error",8:"mana",9:"loaded",30:"error",31:"wave",32:"clear",33:"chest",35:"mimic",36:"glyph",37:"wave",38:"pickup",39:"clear",41:"error",42:"flip",43:"portal",44:"clear",45:"clear",47:"error",48:"equip"}
var game
var bank:FileAccess
var pools=[]
var names=[]
var priority=[]
var expires=[]
var last={}
var takes={}
var counted={}
var clock=0.
var previous={}
var missiles={}
var room=[]
var lesson=-1
var mentor=""
var master_frame=-1
var reader_frame=-1
var ui_click=-1.
var last_charge=-1
var charge_player
var gain=1.
var silence=false
var music_phase=0
var combat_bus=&"Effects"
func _init(host):
	game=host
	bank=FileAccess.open("res://Audio1217/palette.bin",FileAccess.READ)
	if bank==null:push_error("Missing PCM effects bank")
	var safety=AudioEffectHardLimiter.new()
	safety.ceiling_db=-1.5
	safety.release=.12
	AudioServer.add_bus_effect(0,safety)
	var layer=CanvasLayer.new()
	game.add_child(layer)
	for i in 28:
		var v=AudioStreamPlayer2D.new()
		layer.add_child(v)
		v.max_distance=1800.
		v.panning_strength=1.2
		pools.append(v)
		names.append("")
		priority.append(-1);expires.append(0.)
	charge_player=AudioStreamPlayer.new()
	game.add_child(charge_player)
func sample(key:String)->AudioStreamWAV:
	if bank==null or not LIB.has(key):return null
	var clips=LIB[key]
	var j=(int(takes.get(key,-1))+1)%clips.size()
	takes[key]=j
	var spec=clips[j]
	bank.seek(spec[0])
	var sound=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=32000
	sound.data=bank.get_buffer(spec[1])
	return sound
func emit(key:String,db:float=-3.,rank:int=2,p:Vector2=Vector2.INF,pitch:float=1.):
	if game.muted or bank==null or not LIB.has(key):return
	if game.fx!=null and game.fx.effects_level113<=0.:return
	var gap=.032 if rank>=4 else .075 if rank>=2 else .135
	if clock-float(last.get(key,-20.))<gap:return
	var free=-1
	var cheapest=rank
	var same=0
	for i in pools.size():
		if not pools[i].playing or clock>=expires[i]:
			free=i;cheapest=-1
		elif names[i]==key:same+=1
		elif priority[i]<cheapest:free=i;cheapest=priority[i]
	if free<0 or same>=(3 if rank>=3 else 2):return
	var relative=Vector2.ZERO
	if p.is_finite() and not game.menu:
		relative=p-game.player
		db-=minf(16.,relative.length()*.031)
	var v=pools[free]
	v.stop()
	v.stream=sample(key)
	v.bus=combat_bus
	v.position=Vector2(320+clampf(relative.x*.78,-253.,253.),180)
	v.pitch_scale=clampf(pitch,.62,1.52)
	v.volume_db=clampf(-10.+db,-48.,-6.)
	v.play()
	names[free]=key;priority[free]=rank
	expires[free]=clock+v.stream.get_length()/v.pitch_scale+.012
	last[key]=clock
	counted[key]=int(counted.get(key,0))+1
func weapon()->int:
	var s=game.state
	return int(s[14+int(s[16])]) if s.size()>16 else -1
func hero()->String:return "h%d_"%clampi(game.hero,0,4)
func legacy(k:String,pitch:float,db:float):
	if k.begins_with("event"):
		var e=int(k.substr(5))
		if game.ui03!=null and game.ui03.in_campaign_shop09() and e in [1,2,3,8,9]:emit("buy",0.,4)
		emit(EVENT.get(e,"glyph"),db,3);return
	if k.begins_with("step"):k=hero()+"step"
	elif k.begins_with("cast"):k=hero()+"cast"
	elif k.begins_with("ult"):k=hero()+"ult"
	elif k in ["roll","hit","death"]:k=hero()+k
	elif k=="reload":k="w%d_reload"%weapon()
	elif k=="chest_unlock":k="chest"
	elif k=="shatter_metal":k="guard"
	elif k.begins_with("weapon"):k="explosion"
	elif k in ["select","accept","back","page"] and clock-ui_click<.065:return
	elif k.begins_with("mob") or k.begins_with("boss") or k.begins_with("phase") or k.begins_with("fall") or k in ["enemy_hit","enemy_death","guard"]:return
	emit(k,db,4 if k.begins_with("h") or k=="win" else 2,Vector2.INF,pitch)
func button(ev:InputEvent):
	if not ev.is_pressed() or ev.is_echo():return
	if ev is InputEventMouseButton and ev.button_index not in [1,2,4,5]:return
	if not (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton):return
	var key="press"
	if ev is InputEventKey:
		var code=ev.physical_keycode if ev.physical_keycode else ev.keycode
		if code in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_W,KEY_S,KEY_A,KEY_D]:key="select"
		elif code==KEY_ESCAPE:key="back"
		elif code==KEY_TAB:key="tab"
		else:key="accept"
	elif ev is InputEventJoypadButton:key="back" if ev.button_index==JOY_BUTTON_B else "accept"
	elif game.ui03.volume_drag115>=0:key="slider"
	elif ev.button_index in [4,5]:key="select"
	ui_click=clock
	emit(key,-2.,4)
func reset_scene():
	previous.clear();missiles.clear()
	music_phase=0
	charge_player.stop();last_charge=-1
	for i in pools.size():
		if priority[i]<3:pools[i].stop()
func frame(dt):
	clock+=dt
	if silence!=game.muted:
		silence=game.muted
		if silence:
			for voice in pools:voice.stop()
			charge_player.stop()
	if last_charge<0 and charge_player.playing:
		charge_player.volume_db=move_toward(charge_player.volume_db,-70.,dt*1050.)
		if charge_player.volume_db<=-69.:charge_player.stop()
	if game.title1219!=null:
		if not room.is_empty():room=[];reset_scene();lesson=-1
		return
	if game.menu:
		if not room.is_empty():room=[];reset_scene();lesson=-1
		var m=game.hub05.master1214
		if m!=null:
			if m.mode!=mentor:
				if m.mode in ["stand_up","sit"]:emit("flip",-8.)
				if m.mode=="standing":emit("accept",-4.)
				mentor=m.mode;master_frame=-1
			var cel=m.frame_index()
			if m.mode in ["place","retrieve","sip"] and master_frame<8 and cel>=8:emit("tea",-4.)
			master_frame=cel
		var r=game.hub05.resting10
		if r!=null and game.hero!=2:
			var page=int(r.veyl_cycle1214(game.t)*12.)
			if reader_frame<48 and page>=48:emit("book",-14.,1)
			reader_frame=page
		return
	if game.tutorial_active1214:
		var t=game.core.tutorial_data1214()
		if t.size()>=7 and t[0]>0 and lesson!=t[1]:
			if lesson>=0:emit("next",0.,4)
			lesson=t[1]
	else:lesson=-1
func music()->String:
	if game.menu:
		return "Menu" if game.ui03.settings_open or game.ui03.records_open or game.ui03.meta_open110 else "Refuge"
	var s=game.state
	if s.size()<25:return "Refuge"
	var b=clampi(int(s[8]),4,9)
	if game.tutorial_active1214:return "Hakuen"
	if int(s[10])==4 and not game.corridor_active:
		if s[13]>0. or s[21]>0.:return "B%d_rest"%b
		return "B%d_"%b+("second" if music_phase>0 else "first")
	return "B%d_floor"%b
func family(b,k,boss):
	if boss:return "b%d_"%b
	if k>=100 and k<=105:return "m%d_"%(k-96)
	return "e%d_%d_"%[b,clampi(k,0,2)]
func observe():
	var c=game.core
	var s=game.state
	if s.size()<35:return
	var b=clampi(int(s[8]),4,9)
	var token=[game.seed,s[7],s[9],game.corridor_active,c.get_instance_id(),lesson]
	if room!=token:room=token;reset_scene()
	var packet=c.drain_audio1217()
	if game.corridor_active:return
	var musical={}
	if b==9:
		var data=c.az_music_data113()
		for j in range(0,data.size()-17,18):
			musical[int(data[j+1])]="az%d_"%int(data[j+2])
	var mimic=c.mimic_visual126()
	var actors=c.audio_actors1217()
	var live={}
	for j in range(0,actors.size()-9,10):
		var id=int(actors[j]);var k=int(actors[j+1])
		var pos=Vector2(actors[j+2],actors[j+3])
		var boss=actors[j+4]>0.
		var phase=int(actors[j+5]);var wind=actors[j+6];var atk=int(actors[j+7])
		var serial=int(actors[j+8])
		var prefix=musical.get(id,family(b,k,boss))
		var old=previous.get(id,{})
		var dist=0.
		if boss:music_phase=phase
		if old.is_empty() or old.prefix!=prefix:
			emit(prefix+"spawn",-2.,5 if boss or k>=100 else 2,pos)
			if boss:emit(prefix+"voice",0.,5,pos)
		else:
			dist=old.distance+pos.distance_to(old.p)
			if dist>=(32. if boss else 24.):
				dist=0.
				emit(prefix+"move",-9.,1,pos)
			if boss and phase!=old.phase:emit(prefix+"phase",2.,5,pos)
			if wind>0. and atk!=-2 and (old.wind<=0. or old.serial!=serial):
				emit(prefix+"prepare",-3.,3,pos)
			if (old.wind>0. and wind<=0. and old.atk!=-2 and not (boss and old.phase!=phase)) or (wind<=0. and serial>old.serial and old.wind<=0.):
				var tag="attack"
				if boss or k in range(100,106):tag+=str(posmod(old.atk,4))
				emit(prefix+tag,-1.,3,pos)
				if mimic.size()>0 and int(mimic[0])==id:emit("mimic",-4.,3,pos)
		live[id]={"prefix":prefix,"p":pos,"phase":phase,"wind":wind,"atk":atk,"serial":serial,"distance":dist}
	var powerful=HEAVY.has(weapon())
	for i in range(0,packet.size()-7,8):
		var event=int(packet[i]);var wid=int(packet[i+1]);var wkey="w%d_"%wid
		if event==0:
			var style=0
			if wid in MELEE:
				var combo=c.melee_combo128()
				if combo.size()>=3 and int(combo[1])==wid:style=clampi(int(combo[2]),0,2)
				if combo.size()>3:emit(hero()+"lunge",-7.,3)
			elif wid in CHARGE:style=2 if packet[i+2]>=.94 else 1 if packet[i+2]>=.66 else 0
			emit(wkey+str(style),1. if powerful else -2.,4)
		elif event==1:
			var at=Vector2(packet[i+2],packet[i+3])
			var prefix=family(b,int(packet[i+4]),packet[i+5]>0.)
			for id in previous:
				if previous[id].prefix.begins_with("az") and previous[id].p.distance_to(at)<9.:prefix=previous[id].prefix;break
			emit(wkey+"impact" if wid>=0 and wid<=50 else "magic",-4.,2,at)
			emit(prefix+("death" if packet[i+7]>0 else "hit"),-2. if packet[i+7]>0 else -6.,3,at,clampf(1.09-packet[i+6]*.012,.78,1.08))
		elif event==2:emit(wkey+("reflect" if packet[i+4]>0. else "guard"),0.,4,Vector2(packet[i+2],packet[i+3]))
	previous=live
	var shots=c.boss_shot_data112()
	var seen={}
	for j in range(0,shots.size()-6,7):
		var id=int(shots[j+1]);seen[id]=true
		if not missiles.has(id):
			var owner=live.get(int(shots[j+6]),{})
			if not owner.is_empty():emit("b%d_shot"%b,-6.,2,owner.p)
	missiles=seen
	var w=weapon()
	var data=c.combat_data()
	if w in CHARGE and data.size()>12 and data[12]>0. and not game.muted:
		if last_charge!=w:
			last_charge=w
			charge_player.stream=sample("w%d_charge"%w)
			charge_player.bus=combat_bus;charge_player.volume_db=-16.;charge_player.play()
		charge_player.pitch_scale=.82+.4*data[12]
	elif last_charge>=0:
		last_charge=-1

