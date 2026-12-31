extends RefCounted
# Two independent decks preserve playback across ordinary room boundaries.
var sound
var host
var decks=[]
var start_levels=[0.,0.,0.]
var levels=[0.,0.,0.]
var current=""
var front=1
var mix=1.0
var level=.70:
	set(value):
		level=clampf(value,0.,1.)
		var bus=AudioServer.get_bus_index(&"Music")
		if bus>=0:
			AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(level,.0001)))
			AudioServer.set_bus_mute(bus,level<=0.)
var foot=0.
var previous_pos=Vector2.ZERO
var panel=[]
var cursor=[]
var previous_room=Vector3i(-1,-1,-1)
var won=false
var lost=false
var last_fx={}
var cue_lock=0.
var previous_corridor=false

func _init(game):
	host=game
	sound=preload("res://Sound1217.gd").new(game)
	for i in 3:
		var deck=AudioStreamPlayer.new()
		game.add_child(deck)
		deck.volume_db=-80.
		decks.append(deck)

func choose(name:String):
	if name==current:return
	var stream
	if name=="Title":
		stream=preload("res://Threshold/Theme.mp3")
		stream.loop_offset=0.
	else:stream=load("res://Audio1217/"+name+".ogg") as AudioStreamOggVorbis
	if stream==null:return
	stream.loop=true
	start_levels=levels.duplicate()
	front=levels.find(levels.min())
	for i in 3:
		if decks[i].stream==stream and decks[i].playing:
			front=i
			mix=0.;current=name
			return
	start_levels[front]=0.
	var deck=decks[front]
	deck.stop()
	deck.stream=stream
	deck.volume_db=-80.
	deck.play()
	mix=0.
	current=name

func cue(key:String,db:float=-3.,pitch:float=1.):
	if host.fx!=null and not host.muted:
		host.fx.sfx(key,pitch,db)

func tick(dt:float):
	if host.core==null or host.ui03==null or host.hub05==null:return
	var ui=host.ui03
	var h=host.hub05
	var s=host.state
	sound.frame(dt)
	var title=host.title1219
	var song=("Refuge" if title.leaving else "Title") if title!=null else sound.music()
	var gain=1.
	host.fx.muted=host.muted
	if host.menu:
		if previous_pos!=Vector2.ZERO:
			foot+=minf(8.,previous_pos.distance_to(h.pos))
			if foot>=28.:
				foot=0.
				cue("step_stone",-7.,randf_range(.89,1.08))
		previous_pos=h.pos
		previous_room=Vector3i(-1,-1,-1)
		won=false;lost=false
	elif s.size()>=35:
		previous_pos=Vector2.ZERO
		var b=int(s[8])
		var fight=int(s[10])==4 and s[13]<=0 and not host.corridor_active
		if s[20]>0 and not lost:cue("defeat",0.)
		lost=s[20]>0
		var room=Vector3i(host.seed,b,int(s[9]))
		if room!=previous_room:
			last_fx.clear()
			if fight:cue("portal",-6.)
			previous_room=room
		if host.corridor_active!=previous_corridor:
			previous_corridor=host.corridor_active
			cue("page",-6.,.73)
		if s[21]>0 and not won:cue("win",0.)
		won=s[21]>0
		if s[20]>0:gain=.26
	if title!=null:
		if title.exiting:gain=1.-title.fade
	elif host.paused or ui.settings_open or ui.inventory_open or host.expanded:gain*=.46
	choose(song)
	mix=minf(1.,mix+dt/1.05)
	for i in 3:
		var old=float(start_levels[i])*cos(mix*PI*.5)
		var x=sqrt(old*old+pow(sin(mix*PI*.5),2)) if i==front else old
		levels[i]=x
		var deck=decks[i]
		sound.gain=move_toward(sound.gain,gain,dt*1.6) if i==0 else sound.gain
		var vol=sound.gain*.63*x*(.65 if deck.stream is AudioStreamMP3 else 1.)
		deck.volume_db=linear_to_db(maxf(.0001,vol))
		if (mix>=1. and i!=front) and deck.playing:deck.stop()
	if title!=null:
		panel.clear();cursor.clear()
		return
	var p=[host.menu,host.paused,host.expanded,ui.settings_open,ui.inventory_open,ui.records_open,ui.confirm_quit,ui.meta_open110,h.card,h.loading]
	var c=[ui.settings_selection,ui.pause_selection,ui.end_selection,ui.confirm_selection,ui.map_focus,ui.records_focus,h.card_selection,h.inspect_button101,host.hero,ui.record_mode09,ui.volume,ui.fullscreen,ui.vsync_enabled,ui.deadzone,ui.aim_assist,ui.show_minimap,ui.show_hints,ui.look_ahead110,ui.shake_level110,level,host.fx.effects_level113]
	if ui.archive110!=null:c.append_array([ui.archive110.tab,ui.archive110.selection,ui.archive110.scroll])
	if ui.inventory110!=null:c.append(ui.inventory110.page)
	if not panel.is_empty():
		if panel!=p:
			if h.loading and not panel[9]:cue("portal")
			elif p[4]!=panel[4] or p[7]!=panel[7] or p[2]!=panel[2]:cue("page")
			elif (panel[1] and not p[1]) or (panel[3] and not p[3]) or (panel[8]>=0 and p[8]<0):cue("back")
			else:cue("accept")
		elif c!=cursor:
			if ui.volume_drag115>=0:cue("slider",-6.)
			elif c.slice(10,19)!=cursor.slice(10,19):cue("toggle")
			else:cue("select")
	panel=p
	cursor=c
	cue_lock=maxf(0.,cue_lock-dt)

func impacts(data:PackedFloat32Array):
	var live={}
	for i in range(0,data.size()-7,8):
		var k=int(data[i+4])
		var key=Vector3i(roundi(data[i]),roundi(data[i+1]),k)
		live[key]=data[i+5]
		if last_fx.has(key) and data[i+5]<=last_fx[key]:continue
		if k==17 and data[i+6]>.48:
			host.camera110.explosion113(Vector2(data[i],data[i+1]))
			cue("weapon15",-3.,.74)
		if cue_lock>0:continue
		if k>=212 and k<=235:
			cue("impact",-10.,.90+float((k-212)%5)*.045);cue_lock=.077;continue
		if k in [0,1,2,4,5,6,7,8,9,10,11,12,13,14,15,16]:
			cue(["impact","guard","shatter_wood","impact","weapon17","glyph","armor","guard","impact","time","melee_sweep","pickup","impact","shatter_stone","roots","magic","ooze"][k],-9.,.93+float(k%5)*.045)
			cue_lock=.077
	last_fx=live
