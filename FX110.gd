extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
const Recoil122=preload("res://ShotRecoil122.gd")
const ObstacleCover112=preload("res://ObstacleArt112.gd")
var obstacle_cover112:RefCounted
# FX only: positions, attacks, HP, hazards and doors are always read from VaultCore.
const Art=preload("res://Art.gd")
const GateArt102=preload("GateArt102.gd")
var gate_art102:RefCounted
const BossAttack101=preload("EnemyAttack112.gd")
var attack101:RefCounted
var boss_room101:bool=false
var biome101:int=-1
const Boss06=preload("BossVisual119.gd")
const MusicVisual113=preload("AzMusicVisual113.gd")
var az_music113:RefCounted
const HeroAnim07=preload("res://HeroAnimLife1212.gd")
const Grip091=preload("res://WeaponGripCombo128.gd")
var hub_direction08=Vector2.DOWN
var hero07:RefCounted
var weapon_grip091:RefCounted
var ultimate07=PackedFloat32Array()
var melee_fx128:RefCounted
var chain_fx129:RefCounted
var ranged_fx129:RefCounted
var impact1212:RefCounted
var miniboss_fx1214:RefCounted
var legacy_projectile1211:RefCounted
var ranged_power129:RefCounted
var ranged_draws129:int=0
var pickup_seen129:int=-1
var melee_draws128:int=0
var combo_packet128=PackedFloat32Array()
var ultimate_effects127:Array=[]
var skill_effect127:RefCounted
var skill_projectile127:RefCounted
var skill_age127:float=10.
var skill_origin127:Vector2=Vector2.ZERO
var skill_dir127:Vector2=Vector2.RIGHT
var skill_hero127:int=0
var skill_draws127:int=0
var ult_draws127:int=0
var projectile_draws127:int=0
var boss06:RefCounted
var missing_boss10:Dictionary={}
var enemy_anim06=preload("res://EnemyDirections112.gd").new()
var enemy_death1211=preload("res://EnemyDeath1211.gd").new()
var miniboss_visual1214=preload("res://MinibossVisual1214.gd").new()
# New themes are independently defined so this staging helper can be tested
# before the expanded Art.gd is installed; the first four use their old palette.
const DEEP_LIGHT04=[Color("#58cdd1"),Color("#e97c59"),Color("#a8a2f5"),Color("#a8bf69"),Color("#a5c389"),Color("#d49bed")]
const DEEP_WALL04=[Color("#263f4c"),Color("#664335"),Color("#393c5a"),Color("#3d4937"),Color("#403f49"),Color("#3e2548")]
const GOD_SIZE04=[211.0,200.0,220.0,221.0,216.0,232.0]
const GATE_P=[Vector2(320,48),Vector2(600,188),Vector2(320,328),Vector2(40,188)]
const WEAPON_COLORS=[Color("#b7e5df"),Color("#ffe1a0"),Color("#dce8f8"),Color("#ffc778"),Color("#b8f5e1"),Color("#bba4f3"),Color("#f9bb80"),Color("#f7d893"),Color("#a6f1ff"),Color("#82e9fb"),Color("#7fded8"),Color("#ed8e6e"),Color("#d3b7ff"),Color("#b1d17a"),Color("#c1cd93"),Color("#f19ce1"),Color("#9db2c5"),Color("#62c4d9"),Color("#acc7d3"),Color("#a6cb4a"),Color("#6ebab8"),Color("#90c9bb"),Color("#d7dee8"),Color("#cd9473"),Color("#abb9f2"),Color("#d99b76"),Color("#8ab891")]+Catalog129.COLORS
const HAZARD_COLORS=[Color("#b3c2b9"),Color("#a6d46b"),Color("#ffa34f"),Color("#c776d1"),Color("#d4c8ae"),Color("#a5c1c6"),Color("#a0b9e8"),Color("#9dd56d"),Color("#b4e897"),Color("#ffb87c"),Color("#f59c4f"),Color("#ff784e"),Color("#cf83e7"),Color("#c5a6ed"),Color("#ed78c9"),Color("#ffd09d"),Color("#a8d7ac"),Color("#e0c190"),Color("#e7a6e8"),Color("#67c9bd"),Color("#ed7959"),Color("#9a93e9"),Color("#b2c56b"),Color("#a4b78e"),Color("#dfad78"),Color("#62c3bd"),Color("#83e7e5"),Color("#5ab8d4"),Color("#edaa72"),Color("#eb6891"),Color("#bd75a3"),Color("#9aa9f7"),Color("#c4abff"),Color("#a1c8f4"),Color("#a4b168"),Color("#d5aa73"),Color("#a5c07d"),Color("#b0b0ab"),Color("#a4c48a"),Color("#bca3d3"),Color("#beaeff"),Color("#ee97e6"),Color("#9a7fce"),Color("#ef819f"),Color("#ce7ee5"),Color("#7dded1"),Color("#abddca"),Color("#a0d15f"),Color("#bfdc83"),Color("#ecac62"),Color("#ff8a43"),Color("#d07df2"),Color("#b989e4"),Color("#7ed7d6"),Color("#7fcbce"),Color("#e79d79"),Color("#e6bc81"),Color("#b9a2ff"),Color("#b7eaff"),Color("#c5b07a"),Color("#d8c99a"),Color("#c7c193"),Color("#ce9da1"),Color("#edc2ee"),Color("#d9a1f2")]
const WARNING=Color("#efad69")
const HOSTILE=Color("#fa7770")
const PARTICLE_CAP=320
var n:Node2D
var art:RefCounted
var clock=0.0
var gate_closed=0.0
var gate_target=0.0
var gate_prev=true
var gate_links=0
var room_key=Vector3i(-1,-1,-1)
var actors_live:Array=[]
var previous_actors:Array=[]
var particles:Array=[]
var corpses:Array=[]
var echoes:Array=[]
var echo_clock=0.0
var step_clock=0.0
var last_step=0
var hero_pose=0
var hero_face=1.0
var last_p=Vector2(320,188)
var old_state=PackedFloat32Array()
var attack_age=10.0
var attack_len=.18
var attack_weapon=0
var attack_dir=Vector2.RIGHT
var attack_skill=false
var attack_hero=0
var recoil_age=10.0
var fire_lock=0.0
var hostile_lock=0.0
var hazard_lock=0.0
var hazard_prev:Array=[]
const HurtVoice102=preload("res://HurtVoice102.gd")
var hurt_voice102:RefCounted
const ItemVisual110=preload("res://ItemVisual110.gd")
var item_visual110:RefCounted
var voices:Array=[]
var sounds:Dictionary={}
var muted=false
var effects_level113=1.
var mob_lock113=0.
var warn_lock113=0.
var sound_counts113={}
var monitor113=false
var fired113=false
var serial113=0
var charge113=0.
var crit113=0.
func audio_native113(core:Object,s:PackedFloat32Array):
	var serial=core.attack_serial113()
	fired113=serial!=serial113
	serial113=serial
	var data=core.combat_data()
	if data.size()>=13:
		
		if data[6]>crit113+.01:sfx("glyph",1.33,-6.)
		charge113=data[12];crit113=data[6]
var voice_cursor=0
var pose_cache:Dictionary={}
var rng=RandomNumberGenerator.new()
func _init(node:Node2D,artist:RefCounted):
	n=node
	gate_art102=GateArt102.new(n)
	attack101=BossAttack101.new(n)
	boss06=Boss06.new(n)
	az_music113=MusicVisual113.new(n)
	hero07=HeroAnim07.new(n)
	art=artist
	weapon_grip091=Grip091.new(n,art)
	rng.seed=184523
	_make_audio()
	hurt_voice102=HurtVoice102.new(n)
	item_visual110=ItemVisual110.new(n)
	if ResourceLoader.exists("res://MeleeFX128.gd"):melee_fx128=load("res://MeleeFX128.gd").new(n)
	if ResourceLoader.exists("res://ChainFX129.gd"):chain_fx129=load("res://ChainFX129.gd").new(n)
	if ResourceLoader.exists("res://RangedFX129.gd"):ranged_fx129=load("res://RangedFX129.gd").new(n)
	impact1212=preload("res://Impact1212.gd").new(n)
	miniboss_fx1214=preload("res://MinibossFX1214.gd").new(n)
	if ResourceLoader.exists("res://LegacyProjectile1211.gd"):legacy_projectile1211=load("res://LegacyProjectile1211.gd").new(n)
	if ResourceLoader.exists("res://RangedPower129.gd"):ranged_power129=load("res://RangedPower129.gd").new(n)
	for path127 in ["res://UltimateKainSera127.gd","res://UltimateVeylBran127.gd","res://UltimateRen127.gd"]:
		if ResourceLoader.exists(path127):ultimate_effects127.append(load(path127).new(n))
	if ResourceLoader.exists("res://SkillCombat127.gd"):skill_effect127=load("res://SkillCombat127.gd").new(n)
	if ResourceLoader.exists("res://SkillProjectile127.gd"):skill_projectile127=load("res://SkillProjectile127.gd").new(n)
func reset():
	boss_room101=false
	biome101=-1
	if attack101!=null:attack101.reset()
	enemy_anim06.reset()
	enemy_death1211.reset()
	miniboss_visual1214.reset()
	if boss06!=null:boss06.reset()
	if az_music113!=null:az_music113.reset()
	if hero07!=null:hero07.reset()
	hub_direction08=Vector2.DOWN
	ultimate07=PackedFloat32Array()
	combo_packet128=PackedFloat32Array();melee_draws128=0;ranged_draws129=0;pickup_seen129=-1
	skill_age127=10.
	skill_draws127=0;ult_draws127=0;projectile_draws127=0
	room_key=Vector3i(-1,-1,-1)
	old_state=PackedFloat32Array()
	previous_actors.clear()
	actors_live.clear()
	particles.clear()
	corpses.clear()
	echoes.clear()
	hazard_prev.clear()
	for voice in voices:voice.stop()
	if hurt_voice102!=null:hurt_voice102.reset()
	if item_visual110!=null:item_visual110.reset()
func _light04(b:int)->Color:
	return Art.LIGHT[clampi(b,0,3)] if b<4 else DEEP_LIGHT04[clampi(b-4,0,5)]
func _wall04(b:int)->Color:
	return Art.WALLS[clampi(b,0,3)] if b<4 else DEEP_WALL04[clampi(b-4,0,5)]
func _danger04(kind:int,shape:int)->bool:
	return not(kind in [16,17,18,36] or (kind==32 and shape==3))
func _hazard_sound04(kind:int)->String:
	if kind>=45 and kind<=64:
		return ["hazard","roots","hammer","time","tide","glyph","time","roots","ooze","stellar"][floori(float(kind-45)/2.0)]
	if kind<19:return "hazard"
	if kind in [19,25,26,27]:return "tide"
	if kind in [20,28,29,30]:return "glyph"
	if kind in [21,31,32,33]:return "time"
	if kind in [22,34,35,36]:return "roots"
	if kind in [23,37,38,39]:return "ooze"
	return "stellar"
func tint(c:Color,alpha:float)->Color:
	return Color(c.r,c.g,c.b,clampf(alpha,0.0,1.0))
func px(p:Vector2)->Vector2:
	return p.round()
func point(p:Vector2,size:float,c:Color):
	n.draw_rect(Rect2(px(p)-Vector2.ONE*floor(size*.5),Vector2.ONE*size),c)
func outline_circle(p:Vector2,r:float,c:Color,width:float=1.0):
	if r<.1:return
	n.draw_arc(p,r,0.0,TAU,clampi(int(r*1.7),18,96),c,width)
func spark(p:Vector2,vel:Vector2,c:Color,life:float,size:float=1.0,gravity:float=0.0):
	if particles.size()>=PARTICLE_CAP:particles.pop_front()
	particles.append({"p":p,"v":vel,"c":c,"max":life,"life":life,"size":size,"g":gravity})
func burst(p:Vector2,c:Color,count:int,speed:float,life:float,dir:Vector2=Vector2.ZERO):
	for i in range(count):
		var v=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(speed*.23,speed)
		if dir.length_squared()>.01:v=v*.57+dir*rng.randf_range(speed*.25,speed*.86)
		spark(p+Vector2(rng.randf_range(-2,2),rng.randf_range(-2,2)),v,c.lightened(rng.randf_range(0,.35)),life*rng.randf_range(.62,1.2),2.0 if i%5==0 else 1.0,22.0)
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,shots:PackedFloat32Array,drops:PackedFloat32Array,hazards:PackedFloat32Array,aim:Vector2,moving:bool,silent:bool,run_seed:int=0):
	if s.size()<35:return
	biome101=int(s[8])
	if item_visual110!=null:item_visual110.prepare(biome101)
	boss_room101=int(s[10])==4
	if attack101!=null:
		attack101.set_player102(Vector2(s[0],s[1]))
		attack101.prepare_biome(biome101)
	if boss06!=null:boss06.update(dt,s,a,hazards,shots)
	if az_music113!=null:az_music113.update113(dt)
	var d=clampf(dt,0.0,.045)
	muted=silent
	if hurt_voice102!=null:
		hurt_voice102.player.volume_db=-6.
		hurt_voice102.tick(d,muted or effects_level113<=0.)
	if hero07!=null:
		var old_serial=hero07.serial
		var old_pulse=hero07.stage
		combo_packet128=n.core.melee_combo128() if n.core!=null and n.core.has_method("melee_combo128") else PackedFloat32Array()
		hero07.set_combo128(combo_packet128)
		hero07.observe(dt,s,aim,moving,ultimate07)
		if ultimate07.size()>=13 and ultimate07[5]>0:
			if hero07.serial!=old_serial:sfx("ult%d"%clampi(int(ultimate07[4]),0,4),1.,-2.)
			elif hero07.stage!=old_pulse and hero07.stage>0:sfx(["sword","rail","time","hammer","dash"][clampi(int(ultimate07[4]),0,4)],1.0,-6.0)
	clock+=d
	fire_lock=maxf(0.0,fire_lock-d)
	hostile_lock=maxf(0.0,hostile_lock-d)
	hazard_lock=maxf(0.0,hazard_lock-d)
	attack_age+=d
	skill_age127+=clampf(dt,0.,.035)
	recoil_age+=d
	var p=Vector2(s[0],s[1])
	var key=Vector3i(int(s[9]),int(s[7]),run_seed)
	var changed=key!=room_key or old_state.size()<35
	if changed:
		if item_visual110!=null:item_visual110.clear_room()
		enemy_anim06.reset()
		enemy_death1211.reset()
		miniboss_visual1214.reset()
		room_key=key
		previous_actors.clear()
		actors_live.clear()
		corpses.clear()
		particles.clear()
		echoes.clear()
		hazard_prev.clear()
		gate_links=int(s[12])
		gate_closed=0.0
		gate_target=0.0 if s[13]>0 else 1.0
		gate_prev=s[13]>0
		attack_age=10.0
		skill_age127=10.
		recoil_age=10.0
		last_p=p
		hero_pose=0
		step_clock=0.0
		if gate_target>0.5:
			_gate_sparks(false)
			sfx("gate_close")
		old_state=s.duplicate()
	gate_links=int(s[12])
	gate_target=0.0 if s[13]>0 else 1.0
	if gate_prev!=(s[13]>0):
		gate_prev=s[13]>0
		_gate_sparks(gate_prev)
		sfx("gate_open" if gate_prev else "gate_close")
	gate_closed=move_toward(gate_closed,gate_target,d*1.0)
	var travelled=p.distance_to(last_p)
	if travelled>0.025 and travelled<32.0 and (s.size()<40 or s[38]<=.0001):
		step_clock+=travelled*.086
		var step=int(step_clock*2.0)
		hero_pose=1+int(step%2)
		if step!=last_step and s[34]<=0:
			last_step=step
			if item_visual110==null or not item_visual110.spawn("dust_b%d"%int(s[8]),p+Vector2(0,6),.33):
				spark(p+Vector2(rng.randf_range(-3,3),4),Vector2(rng.randf_range(-12,12),2),_wall04(int(s[8])).lightened(.27),.21,1)
			if step%2==0 and fire_lock<=0:sfx(item_visual110.foot_sound(int(s[8])) if item_visual110!=null else "step",rng.randf_range(.85,1.12),-9.0)
	elif not moving:hero_pose=0
	if absf(aim.x)>.035:hero_face=signf(aim.x)
	if not changed:
		if s[16]!=old_state[16]:sfx("equip")
		if s[31]>0 and old_state[31]<=0:sfx("reload")
		if s[31]<=0 and old_state[31]>0 and s[30]>old_state[30]:sfx("loaded")
		if s[26]>old_state[26]:sfx("wave")
		if s[23]>old_state[23]:sfx("clear")
		if s[2]>old_state[2] or s[4]>old_state[4]:sfx("glyph",1.17,-6.)
	mob_lock113=maxf(0.,mob_lock113-d)
	warn_lock113=maxf(0.,warn_lock113-d)
	var skill_started=s[18]>old_state[18]+.20
	if skill_started:
		skill_age127=0.;skill_origin127=p;skill_dir127=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT;skill_hero127=clampi(int(s[24]),0,4)
	if skill_started or (fired113 and int(s[14+int(s[16])]) in [0,3,4,13,16,18,21,22,23,24,25,26,38]):
		attack_skill=skill_started
		attack_hero=int(s[24])
		attack_weapon=int(s[14+int(s[16])])
		attack_dir=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
		attack_age=0.0
		attack_len=.42 if skill_started else (.36 if attack_weapon==13 else (.40 if attack_weapon==3 else (.34 if attack_weapon==18 else (.29 if attack_weapon==16 else (.15 if attack_weapon==4 else .27)))))
		if not skill_started and ((attack_weapon>=21 and attack_weapon<=26) or attack_weapon==38):
			attack_len=.45 if attack_weapon==38 else [.51,.67,.63,.26,.56,.69][attack_weapon-21]
			if n.core!=null and n.core.has_method("weapon_stats110"):
				var cd126:PackedFloat32Array=n.core.combat_data()
				var stats126:PackedFloat32Array=n.core.weapon_stats110(attack_weapon,int(cd126[0]))
				if stats126.size()>1:attack_len=maxf(.01,stats126[1])
		recoil_age=0.0
		var c=WEAPON_COLORS[clampi(attack_weapon,0,Catalog129.MAX_ID)]
		burst(p+attack_dir*(27.0 if attack_weapon==3 else 19.0),c,7,67.0,.22,attack_dir)
		if skill_started:sfx("cast%d"%attack_hero)
	# Every native accepted attack supplies a single recoil event.
	var shot_kind=int(s[14+int(s[16])])
	if not changed and fired113 and int(s[14+int(s[16])]) not in [0,3,4,13,16,18,21,22,23,24,25,26,38]:
		fire_lock=.12
		recoil_age=0.0
		if not skill_started:
			attack_age=10.0
			attack_skill=false
			attack_weapon=shot_kind
			attack_dir=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
		var d0=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
		if item_visual110!=null:item_visual110.launch(shot_kind)
		else:burst(p+d0*22.0,WEAPON_COLORS[shot_kind],6,78.0,.15,d0)
	if s[34]>0 and old_state[34]<=0 and s[17]>old_state[17]:
		echoes.clear()
		echo_clock=0.0
		burst(p,Color("#a4c7d7"),12,72.0,.28)
		sfx("roll",1.,2.)
	if s[34]>0:
		echo_clock+=d
		if echo_clock>.027:
			echo_clock=0.0
			echoes.append({"p":last_p,"life":.19,"id":int(s[24]),"face":hero_face,"pose":hero_pose,"sector":hero07.facing_sector if hero07!=null else 2})
	if not changed and (s[2]<old_state[2]-.01 or s[4]<old_state[4]-.05):
		var arm=s[4]<old_state[4]-.05 and s[2]>=old_state[2]-.01
		if item_visual110==null or not item_visual110.spawn("hit_armor" if arm else "hit_player",p+Vector2(0,-3),.40):
			burst(p+Vector2(0,-5),Color("#cce8f1") if arm else Color("#dc6f72"),14,92.0,.25,Vector2(s[36],s[37]) if s.size()>=40 else Vector2.ZERO)
		if arm:sfx("armor")
		else:
			sfx("hit",1.0,-7.0)
			if hurt_voice102!=null:hurt_voice102.play(int(s[24]))
	if n.core!=null and n.core.has_method("pickup_event_data129"):
		var pickups129:PackedFloat32Array=n.core.pickup_event_data129()
		for j in range(0,pickups129.size()-7,8):
			var serial129:int=int(pickups129[j]);var type129:int=clampi(int(pickups129[j+1]),0,2)
			if serial129>pickup_seen129:
				pickup_seen129=serial129
				sfx(["pickup","mana","heal"][type129],[1.08,1.24,.90][type129],-5.)
	elif not changed and s[6]>old_state[6] and s[22]==old_state[22] and s[13]==old_state[13]:
		burst(p,Color("#eac477"),5,45.0,.23)
		sfx("pickup",1.08,-5.0)
	if not changed and s[20]>0 and old_state[20]<=0:
		burst(p,Color("#e39591"),26,112.0,.55)
		sfx("death",.75)
	var death_packet1211:PackedFloat32Array=PackedFloat32Array()
	if n.core!=null and n.core.has_method("enemy_death_data1211"):
		death_packet1211=n.core.enemy_death_data1211()
	var facing1214:Dictionary=enemy_anim06.previous.duplicate()
	facing1214.merge(miniboss_visual1214.previous,true)
	for death1211 in enemy_death1211.observe1211(death_packet1211,facing1214,p):
		sfx("enemy_death",.79+.06*posmod(int(death1211.kind),9),-3.)
	_update_actors(a,s,d,p,changed)
	_update_hazard_events(hazards)
	var ordinary_pose1212:=PackedFloat32Array()
	if n.core!=null and n.core.has_method("enemy_pose1212"):ordinary_pose1212=n.core.enemy_pose1212()
	enemy_anim06.update(clock,a,actors_live,hazards,shots,ordinary_pose1212,p)
	var mini_packet1214:=PackedFloat32Array()
	if n.core!=null and n.core.has_method("miniboss_data1214") and not a.is_empty():mini_packet1214=n.core.miniboss_data1214()
	miniboss_visual1214.update1214(clock,mini_packet1214)
	_update_particles(d)
	last_p=p
	old_state=s.duplicate()
func _authored_boss_death129(b:int,q:Vector2)->bool:
	return boss06!=null and boss06.death_b113==b and boss06.death_phase113==2 and boss06.death_pos113.is_equal_approx(q) and boss06.authored_death129_active()
func _update_actors(a:PackedFloat32Array,s:PackedFloat32Array,d:float,p:Vector2,changed:bool):
	var current:Array=[]
	var mimic_id126:int=-1
	var ids126:PackedInt32Array=PackedInt32Array()
	if n.core!=null and n.core.has_method("mimic_visual126"):
		var md126:PackedFloat32Array=n.core.mimic_visual126()
		if md126.size()>=13:mimic_id126=int(md126[0])
		ids126=n.core.enemy_identity112()
	var used:Dictionary={}
	for i in range(0,a.size()-7,8):
		var q=Vector2(a[i],a[i+1])
		var kind=int(a[i+2])
		var boss=a[i+5]>0
		var actor_i126:int=floori(float(i)/8.)
		var actor_id1211:int=ids126[actor_i126] if actor_i126<ids126.size() else -1
		var chosen=-1
		var best=108.0*108.0
		for j in range(previous_actors.size()):
			if used.has(j):continue
			var old:Dictionary=previous_actors[j]
			if int(old["kind"])!=kind or bool(old["boss"])!=boss:continue
			var old_id1211:int=int(old.get("id1211",-1))
			if actor_id1211>0 and old_id1211>0:
				if actor_id1211==old_id1211:chosen=j;break
				continue
			if s[26]!=old_state[26]:continue
			var dist=q.distance_squared_to(old["p"])
			if dist<best:
				best=dist
				chosen=j
		var rec:Dictionary={"p":q,"kind":kind,"boss":boss,"hp":a[i+3],"max":a[i+4],"phase":0.0,"moving":false,"face":1.0,"recoil":Vector2.ZERO}
		rec["id1211"]=actor_id1211
		rec["music113"]=int(s[8])==9 and az_music113!=null and az_music113.is_musician113(actor_i126)
		rec["mimic126"]=actor_i126<ids126.size() and ids126[actor_i126]==mimic_id126
		if chosen>=0:
			used[chosen]=true
			var old:Dictionary=previous_actors[chosen]
			var delta=q-Vector2(old["p"])
			rec["phase"]=float(old["phase"])+delta.length()*.38
			rec["moving"]=delta.length()>.015
			rec["face"]=float(old["face"])
			if absf(delta.x)>.035:rec["face"]=signf(delta.x)
			elif absf(p.x-q.x)>4:rec["face"]=signf(p.x-q.x)
			rec["recoil"]=Vector2(old["recoil"]).move_toward(Vector2.ZERO,d*23.0)
			if boss and a[i+3]<=a[i+4]*.5 and float(old["hp"])>float(old["max"])*.5:
				burst(q,_light04(int(s[8])).lightened(.38),38,120.0,.62)
				sfx("phase%d"%int(s[8]))
			if a[i+3]<float(old["hp"])-.01:
				var away=(q-p).normalized()
				rec["recoil"]=away*(2.5 if boss else 2.0)
				if item_visual110==null or item_visual110._bank("hit")==null:burst(q-Vector2(0,8),_light04(int(s[8])).lightened(.3),10 if boss else 7,82.0,.24,away)
				if hostile_lock<=0:
					sfx("enemy_hit",.71+int(s[8])*.03 if boss else .94+.05*posmod(kind,8),-6.0)
					hostile_lock=.09
		else:rec["face"]=signf(p.x-q.x) if absf(p.x-q.x)>1 else 1.0
		rec["cool113"]=a[i+7]
		if chosen>=0 and not changed and a[i+7]>float(previous_actors[chosen].get("cool113",a[i+7]))+.08 and (boss or mob_lock113<=0.):
			sfx("boss%d"%int(s[8]) if boss else "mob%d"%posmod(kind,16),1.+.035*float(posmod(kind,4)),-3. if boss else -6.)
			mob_lock113=.084
		current.append(rec)
	if not changed and s[22]>old_state[22]:
		var remaining=int(s[22]-old_state[22])
		for j in range(previous_actors.size()):
			if remaining<1:break
			if used.has(j):continue
			var old:Dictionary=previous_actors[j]
			remaining-=1
			if bool(old.get("mimic126",false)):
				sfx("enemy_death",.86,-3.)
				continue # dedicated native mimic corpse; never draw reused k2 caster death
			if not bool(old["boss"]) and enemy_death1211.handles1211(int(old.get("id1211",-1))):
				continue # authoritative ordinary death sprite and sound already triggered
			if bool(old.get("music113",false)):
				sfx("enemy_death",.86,-3.)
				continue # musician has native stage-5 retirement, not ordinary corpse
			var q:Vector2=old["p"]
			var boss:bool=old["boss"]
			# The custom two-second phase-II body is already drawn by boss06.
			# Keep sound but skip BOTH generic corpse paths (sprite and particles).
			if boss and _authored_boss_death129(int(s[8]),q):
				sfx("fall%d"%int(s[8]),1.,-3.)
				continue
			if item_visual110==null or not item_visual110.spawn(("bossdeath_b%d" if boss else "death_b%d")%int(s[8]),q,.90 if boss else .56):
				corpses.append({"p":q,"kind":old["kind"],"boss":boss,"face":old["face"],"biome":int(s[8]),"phase2":float(old["hp"])<float(old["max"])*.5,"life":.58 if boss else .40,"max":.58 if boss else .40,"spin":rng.randf_range(-1,1)})
				burst(q-Vector2(0,7),_light04(int(s[8])),34 if boss else 16,118.0 if boss else 78.0,.46)
			sfx("fall%d"%int(s[8]) if boss else "enemy_death",1. if boss else .79+.06*posmod(int(old.kind),9),-3.)
	actors_live=current
	previous_actors=current
func _update_particles(d:float):
	if item_visual110!=null:item_visual110.tick(d)
	for i in range(particles.size()-1,-1,-1):
		var f:Dictionary=particles[i]
		f["life"]=float(f["life"])-d
		if f["life"]<=0:
			particles.remove_at(i)
			continue
		f["p"]=Vector2(f["p"])+Vector2(f["v"])*d
		f["v"]=Vector2(f["v"])*exp(-d*3.0)+Vector2(0,float(f["g"]))*d
	for i in range(echoes.size()-1,-1,-1):
		echoes[i]["life"]-=d
		if echoes[i]["life"]<=0:echoes.remove_at(i)
	for i in range(corpses.size()-1,-1,-1):
		corpses[i]["life"]-=d
		if corpses[i]["life"]<=0:corpses.remove_at(i)
func _gate_sparks(open:bool):
	for i in range(4):
		if gate_links&(1<<i):
			var q=GATE_P[i]
			for j in range(12):
				var side=-1.0 if j%2==0 else 1.0
				var x=Vector2(22*side,rng.randf_range(-6,6))
				if i%2!=0:x=x.rotated(PI*.5)
				spark(q+x,Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(24,66),Color("#d2b37d") if open else Color("#c87163"),rng.randf_range(.23,.45),1.0,32.0)
func draw_threshold113(q:Vector2,cross:Vector2,c:Color,j:int,fade:float):
	var base=Color("#17121c").lerp(c,.13 if j%11 else .03)
	base.a=fade
	n.draw_line(q-cross*26,q+cross*26,base,1.)
	for side in [-1,1]:
		var rock=Color("#342a32").lerp(c,.23 if j%10 else .04)
		rock.a=fade
		n.draw_line(q+side*cross*26,q+side*cross*33,rock,1.)
		var rim=c.lerp(Color("#ffedc5"),.36)
		rim.a=fade*.72
		n.draw_line(q+side*cross*32,q+side*cross*34,rim,1.)
func draw_gates(s:PackedFloat32Array):
	if s.size()<14:return
	var sealed=s[13]<=0
	var close=gate_closed
	if room_key.x!=int(s[9]):close=1.0 if sealed else 0.0
	for i in range(4):
		if not(int(s[12])&(1<<i)):continue
		var p=GATE_P[i]
		# Continue the two masonry jambs into the void behind the doorway.
		var outward=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][i]
		var cross=outward.orthogonal()
		var tint=_light04(int(s[8]))
		for j in range(5,47):
			var q=p+outward*j
			var fade=1.-smoothstep(6.,43.,j)
			if i==0 and j<24:continue
			draw_threshold113(q,cross,tint,j,fade)
		if gate_art102!=null and gate_art102.draw_gate(int(s[8]),i,p,close,sealed,clock):continue
		n.draw_set_transform(p,0.0 if i%2==0 else PI*.5)
		n.draw_rect(Rect2(-25,-8,50,16),Color("#101823"))
		n.draw_line(Vector2(-25,-6),Vector2(25,-6),Color("#465b67"),1)
		n.draw_line(Vector2(-25,7),Vector2(25,7),Color("#68777d"),1)
		var w=floor(25.0*smoothstep(0.0,1.0,close))
		if w>=1:
			for side in [-1,1]:
				var x=-25.0 if side==-1 else 25.0-w
				n.draw_rect(Rect2(x,-7,w,14),Color("#18212a"))
				for k in range(int(ceil(w/4.0))):
					var tx=x+k*4
					var ww=minf(2.0,x+w-tx)
					if ww>0:
						n.draw_rect(Rect2(tx,-7,ww,14),Color("#74828b"))
						n.draw_rect(Rect2(tx,-5,1,9),Color("#a9b5b4"))
				n.draw_rect(Rect2(x,-7,w,2),Color("#a1a5a4"))
				n.draw_rect(Rect2(x,5,w,2),Color("#596a72"))
				var edge=x+w-1 if side==-1 else x
				n.draw_rect(Rect2(edge,-7,1,14),Color("#c5ad89"))
		var signal_color=Color("#d98a79") if sealed else Color("#83d5c1")
		for side in [-1,1]:
			n.draw_rect(Rect2(side*27-2,-2,4,4),signal_color.darkened(.5))
			n.draw_rect(Rect2(side*27-1,-1,2,2),signal_color)
		if not sealed and close<.03:
			var yy=-2.0+sin(clock*3.5)*2.0
			n.draw_polyline(PackedVector2Array([Vector2(-6,yy+3),Vector2(0,yy-2),Vector2(6,yy+3)]),tint(signal_color,.55),1)
		n.draw_set_transform(Vector2.ZERO)

func _update_hazard_events(data:PackedFloat32Array):
	var live:Array=[]
	for i in range(0,data.size()-11,12):
		var kind=int(data[i]);var p=Vector2(data[i+2],data[i+3])
		var active=data[i+8]<=0.0 and data[i+10]>0.0
		var old_active=false
		var exists=false
		for old in hazard_prev:
			if int(old[0])==kind and p.distance_squared_to(old[1])<145.0:
				exists=true
				old_active=bool(old[2])
				break
		if not active and not exists and data[i+8]>.08 and warn_lock113<=0 and _danger04(kind,int(data[i+1])):
			sfx("warning",.78+posmod(kind,11)*.043,-9.)
			warn_lock113=.21
		if active and (not exists or not old_active) and hazard_lock<=0 and _danger04(kind,int(data[i+1])):
			hazard_lock=.12
			sfx("haz%d"%clampi(kind,0,68),1.,-4.)
		live.append([kind,p,active,Vector2(data[i+4],data[i+5]),int(data[i+1]),data[i+8],data[i+9]])
	hazard_prev=live
func _dash_circle(p:Vector2,r:float,c:Color,progress:float,line:float=1.0):
	if r<1.0:return
	var count=clampi(int(r*.58),10,42)
	var delta=TAU/count
	for j in range(count):
		var phase=clock*.65+delta*j
		n.draw_arc(p,r,phase,phase+delta*(.52+.24*progress),5,c,line)
func _sector(p:Vector2,a:float,r:float,theta:float,c:Color):
	var pts=PackedVector2Array([p])
	for i in range(25):pts.append(p+Vector2.from_angle(a-theta+theta*2.0*i/24.0)*r)
	n.draw_colored_polygon(pts,c)
func _foreground_hazard102(kind:int,shape:int)->bool:
	return (kind==52 and shape in [0,1]) or (kind in [58,63] and shape==0)

func set_boss_packets112(core:Object):
	if boss06==null:return
	var size=core.boss_size_data112() if core!=null and core.has_method("boss_size_data112") else PackedFloat32Array()
	var phrase=core.boss_phrase_data112() if core!=null and core.has_method("boss_phrase_data112") else PackedFloat32Array()
	boss06.set_native112(size,phrase)
	var face=core.boss_facing_data113() if core!=null and core.has_method("boss_facing_data113") else PackedFloat32Array()
	var ensemble=core.az_ensemble_data113() if core!=null and core.has_method("az_ensemble_data113") else PackedFloat32Array()
	boss06.set_native113(face,ensemble)
	boss06.set_action118(core.boss_action_data118() if core!=null and core.has_method("boss_action_data118") else PackedFloat32Array())
	if az_music113!=null:
		var music=core.az_music_data113() if core!=null and core.has_method("az_music_data113") else PackedFloat32Array()
		var mh=core.az_music_hazard_data113() if core!=null and core.has_method("az_music_hazard_data113") else PackedFloat32Array()
		az_music113.set_native113(music,mh,ensemble)

func draw_final_boss113():
	if boss06!=null:boss06.draw_death113()
	if az_music113!=null:az_music113.draw_retired113()
func draw_hazards(data:PackedFloat32Array):
	if attack101!=null:attack101.begin_frame102()
	for i in range(0,data.size()-11,12):
		if miniboss_fx1214!=null and miniboss_fx1214.draw_hazard(data,i,attack101):continue
		if az_music113!=null and az_music113.draw_hazard113(data,i):continue
		var kind=clampi(int(data[i]),0,64)
		var shape=int(data[i+1])
		# Independent orbiting fragments/eyes live in front of the boss body,
		# not behind its oversized sprite. They are consumed exactly once
		# by the foreground pass, including skipped warning packets.
		if boss_room101 and _foreground_hazard102(kind,shape):continue
		var p=Vector2(data[i+2],data[i+3])
		var q=Vector2(data[i+4],data[i+5])
		var r=maxf(1.0,data[i+6])
		var w=maxf(.1,data[i+7])
		var warning=data[i+8]>0
		var active=not warning and data[i+10]>0
		# New authoritative packets are consumed once; warnings are counted
		# but never painted. Existing boss and standard enemy effects remain.
		if kind>=45 and attack101!=null and attack101.draw_hazard(biome101,kind,shape,p,q,r,w,data[i+8],data[i+10],data[i+11]):continue
		if not warning and not active:continue
		if warning:continue # no pre-attack markers; real body wind-up remains.
		if kind<45 and attack101!=null and attack101.draw_hazard(biome101,kind,shape,p,q,r,w,data[i+8],data[i+10],data[i+11]):continue
		var prog=clampf(1.0-data[i+8]/maxf(.01,data[i+9]),0,1) if warning else 1.0
		var active_a=clampf(data[i+10]/maxf(.01,data[i+11]),.14,1.0) if active else 0.0
		var c=HAZARD_COLORS[kind]
		var danger=_danger04(kind,shape)
		var line=WARNING.lerp(HOSTILE,prog) if danger else Color("#c8d6cf")
		if active:line=HOSTILE.lerp(c,.40) if danger else c
		var opacity=.12+.08*prog if warning else (.20+.24*active_a if danger else .07)
		var fill=tint(line if warning else c,opacity)
		if shape==0:
			n.draw_circle(p,r,fill)
			if warning:
				_dash_circle(p,r,tint(line,.82+.12*prog),prog,1.0+prog)
				n.draw_arc(p,maxf(r-2,1),-PI*.5,-PI*.5+TAU*prog,clampi(int(r),12,64),tint(line,.64),2)
				if kind>=19:_warning_disk04(kind,p,r,c,prog)
			else:
				outline_circle(p,r,tint(line,.83),1.6)
				if kind>=19:_disk04(kind,p,r,c,active_a)
				else:_disk_effect(kind,p,r,c,active_a)
		elif shape==1:
			var v=q-p
			var u=v.normalized() if v.length_squared()>.01 else Vector2.RIGHT
			var normal=Vector2(-u.y,u.x)
			n.draw_line(p,q,fill,2*r)
			n.draw_circle(p,r,fill)
			n.draw_circle(q,r,fill)
			for sign0 in [-1.0,1.0]:n.draw_line(p+normal*r*sign0,q+normal*r*sign0,tint(line,.83),1.4)
			n.draw_arc(p,r,u.angle()+PI*.5,u.angle()+PI*1.5,20,tint(line,.90),1.4)
			n.draw_arc(q,r,u.angle()-PI*.5,u.angle()+PI*.5,20,tint(line,.90),1.4)
			if warning:
				for j in range(2,12,2):
					var f=fmod((j/12.0+clock*.30),1.0)
					var v0=p.lerp(q,f)
					n.draw_line(v0-normal*r*.65,v0+normal*r*.65,tint(line,.34+.14*prog),1)
			else:
				if kind>=19:_capsule04(kind,p,q,r,c,active_a)
				else:_capsule_effect(kind,p,q,r,c,active_a)
		elif shape==2:
			n.draw_arc(p,r,0,TAU,clampi(int(r*1.6),28,128),fill,w*2.0)
			var inner=maxf(.2,r-w)
			var outer=r+w
			if warning:
				_dash_circle(p,inner,tint(line,.75),prog)
				_dash_circle(p,outer,tint(line,.90),prog,1.6)
			else:
				outline_circle(p,inner,tint(line,.75),1)
				outline_circle(p,outer,tint(line,.92),1.5)
				if kind>=19:_ring04(kind,p,r,w,c,active_a)
				for j in range(12 if kind>=19 else 24):
					var a0=TAU*j/(12.0 if kind>=19 else 24.0)+clock*.8
					var d0=Vector2.from_angle(a0)
					n.draw_line(p+d0*(r-w*.76),p+d0*(r+w*.82),tint(c.lightened(.42),.50+.32*active_a),1)
		elif shape==3:
			var v=q-p
			var a0=v.angle() if v.length_squared()>.001 else 0.0
			var theta=clampf(w,.04,PI)
			_sector(p,a0,r,theta,fill)
			for sign0 in [-1.0,1.0]:n.draw_line(p,p+Vector2.from_angle(a0+theta*sign0)*r,tint(line,.83),1.4)
			n.draw_arc(p,r,a0-theta,a0+theta,36,tint(line,.86),1.8)
			if warning:n.draw_arc(p,r*.86,a0-theta,a0-theta+2*theta*prog,30,tint(line,.64),1)
			else:
				for j in range(3):
					var rr=r*(.83-j*.18)
					n.draw_arc(p,rr,a0-theta,a0+theta,36,tint(c.lightened(.46),(.48-j*.10)*active_a),maxf(1.0,r*.045))
				if kind>=19 and danger:_sector04(kind,p,a0,r,theta,c,active_a)
		if kind==16 or kind==18 or kind==36:
			var a0=clock*1.8
			for j in range(4):
				var d0=Vector2.from_angle(a0+j*PI*.5)
				var d1=d0.orthogonal()
				var center=p+d0*maxf(6,r*.67)
				n.draw_polyline(PackedVector2Array([center+d0*3,center+d1*2,center-d0*3,center-d1*2,center+d0*3]),tint(c.lightened(.32),.62+.2*sin(clock*11.0+kind)),1)
func _disk_effect(kind:int,p:Vector2,r:float,c:Color,alpha:float):
	var count=clampi(int(r*.48),8,30)
	if kind in [0,4,7,9,15]:
		for j in range(count):
			var a0=j*TAU/count+.14*sin(clock*7+j)
			var d0=Vector2.from_angle(a0)
			var normal=d0.orthogonal()
			var radius=r*(.25+.49*art.h(j,kind,11))
			var q=p+d0*radius
			var h=minf(r*.22,7+3*sin(clock*8+j))
			n.draw_colored_polygon(PackedVector2Array([q-d0*h,q+normal*2,q+d0*h*.85,q-normal*2]),tint(c.darkened(.34),alpha))
			n.draw_line(q-d0*h,q+normal*1,tint(c.lightened(.48),alpha*.85),1)
	elif kind in [1,8]:
		for j in range(count):
			var a0=TAU*art.h(j,kind,7)
			var q=p+Vector2.from_angle(a0)*sqrt(art.h(j,kind,8))*r*.81
			var f=fmod(clock*.62+art.h(j,kind,5),1.0)
			outline_circle(q,1+3*f,tint(c.lightened(.35),(1-f)*alpha*.65),1)
	else:
		for j in range(count):
			var a0=TAU*j/count+.19*sin(clock*5+j)
			var d0=Vector2.from_angle(a0)
			var f=fmod(clock*.62+art.h(j,kind,8),1.0)
			var q=p+d0*(r*.85*f)
			n.draw_line(q,q+d0*minf(4,r*.10),tint(c.lightened(.42),alpha*(1-f)),1)
func _capsule_effect(kind:int,p:Vector2,q:Vector2,r:float,c:Color,alpha:float):
	var d0=(q-p).normalized()
	var normal=d0.orthogonal()
	if kind in [5,7]:
		var count=clampi(int(p.distance_to(q)/8),4,78)
		for j in range(count):
			var f=(j+.5)/count
			var z=p.lerp(q,f)+normal*sin(j*.8+clock*5)*r*.35
			var half=minf(r*.52,3.8)
			n.draw_polyline(PackedVector2Array([z-d0*3-normal*half,z+d0*3-normal*half,z+d0*3+normal*half,z-d0*3+normal*half,z-d0*3-normal*half]),tint(c.lightened(.35),alpha*.8),1)
	else:
		n.draw_line(p,q,tint(c,.58*alpha),maxf(1.0,r*1.3))
		n.draw_line(p,q,tint(c.lightened(.52),.92*alpha),maxf(1.0,r*.28))
		var count=clampi(int(p.distance_to(q)/12),5,60)
		for j in range(count):
			var f=fmod(j/float(count)+clock*.85,1.0)
			var z=p.lerp(q,f)+normal*sin(j*2.3+clock*8.0)*r*.66
			point(z,2.0,tint(Color("#fff0d6"),alpha*.70))
func draw_drops(dr:PackedFloat32Array):
	for i in range(0,dr.size()-2,3):
		var p=Vector2(dr[i],dr[i+1])
		var actual=int(dr[i+2])
		if actual<0 or actual>5:continue
		if item_visual110!=null and item_visual110.draw_drop(actual,p,clock):continue
		var k=clampi(actual,0,4)
		var q=px(p+Vector2(0,sin(clock*4.4+p.x)*1.8))
		var c=[Color("#d1ad57"),Color("#71dbe4"),Color("#e57678"),Color("#a8b7cb"),Color("#d6acef")][k]
		n.draw_rect(Rect2(px(p)+Vector2(-3,2),Vector2(6,2)),Color(0,0,0,.35))
		if k==0:
			var w=2.0+floor(absf(cos(clock*4.5+p.y))*3.0)
			n.draw_rect(Rect2(q-Vector2(w*.5,3),Vector2(w,6)),c.darkened(.47))
			n.draw_rect(Rect2(q-Vector2(w*.5-1,2),Vector2(maxf(1,w-2),4)),c)
			point(q+Vector2(-1,-1),1.0,Color("#fff6c2"))
		elif k==2:
			art.glow(q,c,.52,8)
			n.draw_colored_polygon(PackedVector2Array([q+Vector2(-4,-2),q+Vector2(-2,-4),q,q+Vector2(2,-4),q+Vector2(4,-2),q+Vector2(0,4)]),c)
			point(q+Vector2(-2,-2),1,Color("#ffe3cf"))
		else:
			art.glow(q,c,.52 if k!=4 else .8,8 if k!=4 else 13)
			n.draw_colored_polygon(PackedVector2Array([q+Vector2(0,-4),q+Vector2(3,0),q+Vector2(0,4),q+Vector2(-3,0)]),c.darkened(.25))
			n.draw_line(q+Vector2(0,-3),q,Color("#e9ffff"),1)
		if sin(clock*6.0+i*2.3)>.94:point(q+Vector2(4,-4),1.0,c.lightened(.6))
func draw_crates(data:PackedFloat32Array,b:int=0):
	if obstacle_cover112==null:obstacle_cover112=ObstacleCover112.new(n)
	obstacle_cover112.reset_trace()
	for i in range(0,data.size()-5,6):
		var p=px(Vector2(data[i],data[i+1]))
		var hp=clampf(data[i+2]/maxf(1.,data[i+3]),0.,1.)
		obstacle_cover112.draw_cover(b,p,int(data[i+4]),0,hp,int(data[i+5]))

func draw_core_fx(data:PackedFloat32Array):
	var legacy_ultimate127=PackedFloat32Array()
	# Preserve legacy contact packet for sound, but render the distinct new impact once.
	var direct_impact1212:Dictionary={}
	for j1212 in range(0,data.size()-7,8):
		var code1212=int(data[j1212+4])
		if code1212>=327 and code1212<=350 and data[j1212+5]>0.:
			direct_impact1212[Vector3i(roundi(data[j1212]*16.),roundi(data[j1212+1]*16.),code1212-300)]=data[j1212+6]-data[j1212+5]
	for i in range(0,data.size()-7,8):
		var p=Vector2(data[i],data[i+1]);var q=Vector2(data[i+2],data[i+3])
		var k=int(data[i+4])
		var f=clampf(data[i+5]/maxf(.001,data[i+6]),0,1)
		if f<=0:continue
		if miniboss_fx1214!=null and miniboss_fx1214.draw_impact(k,p,q,data[i+5],data[i+6]):continue
		if impact1212!=null and impact1212.draw_packet(k,p,q,data[i+5],data[i+6]):continue
		if k>=136 and k<=138:
			if chain_fx129!=null and chain_fx129.draw_packet(k,p,q,data[i+5],data[i+6],data[i+7]):melee_draws128+=1;continue
		if k>=140 and k<=163:
			if ranged_fx129!=null and ranged_fx129.draw_muzzle(k-140+27,p,q,data[i+5],data[i+6]):ranged_draws129+=1;continue
		if k>=164 and k<=187:
			if ranged_power129!=null and ranged_power129.draw_charge(k-164+27,p,data[i+7],clock):ranged_draws129+=1;continue
		if k>=188 and k<=211:
			if ranged_power129!=null and ranged_power129.draw_area(k-188+27,p,data[i+7],data[i+5],data[i+6]):ranged_draws129+=1;continue
		if k>=212 and k<=235:
			var impact_key1212=Vector3i(roundi(p.x*16.),roundi(p.y*16.),k-212+27)
			if direct_impact1212.has(impact_key1212) and absf(float(direct_impact1212[impact_key1212])-(data[i+6]-data[i+5]))<.002:continue
			if ranged_fx129!=null and ranged_fx129.draw_hit(k-212+27,p,data[i+5],data[i+6]):ranged_draws129+=1;continue
		if k>=100 and k<=135:
			if melee_fx128!=null and melee_fx128.draw_packet(k,p,q,data[i+5],data[i+6],data[i+7]):melee_draws128+=1;continue
			var reach128=maxf(1.,data[i+7]);var dir128=(q-p).normalized()
			n.draw_arc(p,reach128,dir128.angle()-1.,dir128.angle()+1.,24,tint(Color("#d4d7e5"),f*.35),1.)
			continue
		if k>=18 and k<=22:
			var drawn127=false
			for effect127 in ultimate_effects127:
				if effect127.draw_packet(k,p,q,data[i+5],data[i+6],data[i+7]):
					drawn127=true;ult_draws127+=1;break
			if not drawn127:legacy_ultimate127.append_array(data.slice(i,i+8))
			continue
		if item_visual110!=null and item_visual110.draw_core_packet(k,p,data[i+5],data[i+6],biome101):continue
		if k==8 and item_visual110!=null and item_visual110.muzzle_active():continue
		var u=1-f
		var amount=maxf(1.0,data[i+7])
		var d0=(q-p).normalized()
		if k>=31 and k<=36:
			melee_trail126(k,p,q,f,amount)
			continue
		match k:
			0,1,6:
				var c=Color("#ffe3a2") if k==1 else (Color("#b28a64") if k==6 else Color("#f0c3bc"))
				for j in range(7 if k!=1 else 12):
					var d=Vector2.from_angle(j*TAU/(7 if k!=1 else 12)+k*.7)
					var z=p+d*(3+u*(8+int(j%3)*3))
					n.draw_line(z,z+d*3,tint(c,f*.85),1)
				if k==1:outline_circle(p,6+u*13,tint(c,f*.64),1)
			2:
				if attack_weapon==18:
					var span=acos(-.05);var end=lerpf(-span,span,u)
					for j in range(3):n.draw_arc(p,maxf(1.,amount-j*3.),d0.angle()+maxf(-span,end-.87),d0.angle()+end,24,tint(WEAPON_COLORS[18].lightened(.35),f*(.85-j*.20)),2. if j==0 else 1.)
				elif attack_age>=attack_len:n.draw_arc(p,minf(64,amount),d0.angle()-1.25,d0.angle()+1.25,28,tint(Color("#bfe9e8"),f*.7),2)
			3:
				var tangent=d0.orthogonal()
				var gold=Color("#ffdb84")
				var cyan=Color("#91ffdf")
				for j in [-1,1]:
					var tip=p+tangent*j*(4.+12.*u)
					n.draw_line(p+tangent*j*3,tip,tint(cyan,f*.8),2.)
					for k0 in [-1,1]:
						var ray=(tangent*j+d0*k0*.55).normalized()
						var at=p+ray*(3.+u*10.)
						n.draw_line(at,at+ray*4.,tint(gold,f),1.)
				n.draw_arc(p,3.+u*9.,d0.angle()-1.15,d0.angle()+1.15,10,tint(cyan,f),1.)
				n.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),tint(Color.WHITE,f*f))
			4:
				var points=PackedVector2Array([p])
				var normal=d0.orthogonal()
				for j in range(1,9):
					var x=j/9.0
					points.append(p.lerp(q,x)+normal*sin(j*3.1+clock*18)*5*sin(PI*x))
				points.append(q)
				n.draw_polyline(points,tint(Color("#78b9fa"),f*.5),3)
				n.draw_polyline(points,tint(Color("#eff5ff"),f*.95),1)
			5:
				for j in range(6):
					var d=Vector2.from_angle(j*TAU/6.0)
					n.draw_line(p+d*2,p+d*(7+u*10),tint(Color("#ace9ff"),f*.85),1)
			7:
				n.draw_line(p,q,tint(Color("#77cde9"),f*.35),5*f+1)
				n.draw_line(p,q,tint(Color("#e1ffff"),f*.95),1)
			8:
				point(p,2+floor(3*f),tint(Color("#fff7c6"),f*.9))
			9,10:
				outline_circle(p,minf(100,amount)*u,tint(Color("#ffd199") if k==10 else Color("#abe7ec"),f*.65),2)
			11:
				art.glow(p,Color("#eac477"),f*.5,15)
				for j in range(5):point(p+Vector2.from_angle(j*TAU/5.0)*u*9,2,tint(Color("#eac477"),f))
			12:
				# Tide trident: overlapping shallow wave crests and wakes
				# from the authoritative strike or knockback trajectory.
				var side=d0.orthogonal()
				var c=WEAPON_COLORS[10]
				for j in range(3):
					var z=p.lerp(q,(j+.5)/3.0)
					n.draw_arc(z,4.0+u*(8+j*3),d0.angle()-1.15,d0.angle()+1.15,20,tint(c.lightened(.3),f*(.65-j*.11)),1.5)
					n.draw_line(z-side*2,z+side*2,tint(c,f*.6),1)
			13:
				var c=WEAPON_COLORS[11]
				n.draw_line(p,q,tint(c,f*.4),3)
				var normal=d0.orthogonal()
				for j in range(4):
					var z=p.lerp(q,(j+.3)/4.0)
					var r=2.0+u*2.0
					n.draw_polyline(PackedVector2Array([z+d0*r,z+normal*r,z-d0*r,z-normal*r,z+d0*r]),tint(c.lightened(.42),f*.9),1)
				outline_circle(p,3+u*6,tint(c,f*.78),1)
			14:
				var c=WEAPON_COLORS[12]
				n.draw_line(p,q,tint(c,f*.42),4.5*f+1)
				n.draw_line(p,q,tint(Color("#ecf3ff"),f*.92),1)
				for j in range(5):
					var z=p.lerp(q,fmod(j*.2+clock*2.5,1.0))
					point(z,2,tint(c.lightened(.42),f*.64))
			15:
				# The real enhanced whip range is sent as amount. Thorns
				# sweep an articulated curve inside that same attack arc.
				var reach=clampf(amount,5,102)
				var angle=d0.angle()
				var c=WEAPON_COLORS[13]
				var sweep=lerpf(-1.6208,1.6208,u)
				var pts=PackedVector2Array([p])
				for j in range(1,17):
					var t0=j/16.0
					var a0=angle+sweep+sin(t0*5-clock*4)*.26*t0
					pts.append(p+Vector2.from_angle(a0)*reach*t0)
				n.draw_polyline(pts,tint(c.darkened(.30),f*.85),3)
				n.draw_polyline(pts,tint(c.lightened(.2),f*.96),1.2)
				n.draw_arc(p,reach,angle-1.6208,angle+sweep,24,tint(c,f*.40),1)
				for j in range(3,pts.size(),3):
					var z=pts[j]
					var d=(z-pts[j-1]).normalized().orthogonal()
					n.draw_line(z,z+d*3,tint(c.lightened(.45),f),1)
			16:
				var c=WEAPON_COLORS[14]
				if p.distance_squared_to(q)<.1:
					var r=amount*(.35+.65*u)
					n.draw_circle(p,r,tint(c,f*.15))
					outline_circle(p,r,tint(c.lightened(.2),f*.85),1.2)
					for j in range(8):
						var z=p+Vector2.from_angle(j*TAU/8.0)*r*.76
						outline_circle(z,2,tint(c.lightened(.4),f*.76),1)
				else:
					n.draw_line(p,q,tint(c,f*.66),2)
					point(q,3,tint(c.lightened(.4),f*.8))
			17:
				var c=WEAPON_COLORS[15]
				var raw=data[i+7]
				if p.distance_squared_to(q)<.1 and raw<=1.05:
					var charge=clampf(raw,0,1)
					art.glow(p,c,.24+.42*charge,8+charge*11)
					var r=2+5*charge
					n.draw_circle(p,r,tint(Color("#291536"),.85))
					outline_circle(p,r,tint(c.lightened(.46),.85),1.5)
					_spiral04(p,r+3,c,charge*.8,3,1.8,-1)
				elif p.distance_squared_to(q)<.1:
					var radius=clampf(raw,2,70)
					var r=radius*(.23+.77*u)
					art.glow(p,c,f*.55,minf(radius,35))
					outline_circle(p,r,tint(c.lightened(.55),f*.92),2)
					outline_circle(p,maxf(1,r*.74),tint(c,f*.52),1)
					for j in range(10):
						var d=Vector2.from_angle(j*TAU/10+u)
						n.draw_line(p+d*r*.72,p+d*r*.94,tint(c.lightened(.37),f),1.5)
				else:
					n.draw_line(p,q,tint(c,f*.52),4)
					point(q,3+floor(3*raw),tint(c.lightened(.5),f))
	if hero07!=null and not legacy_ultimate127.is_empty():hero07.draw_ultimate_fx(legacy_ultimate127)
	if skill_age127<.65 and (old_state.is_empty() or old_state[20]<=0.):
		if skill_effect127!=null and skill_effect127.draw_skill(skill_origin127,skill_dir127,skill_hero127,skill_age127):skill_draws127+=1
		elif skill_age127<.42:_draw_skill(skill_origin127,skill_dir127,skill_hero127,skill_age127/.42)

func _enemy_base(b:int,k:int,boss:bool,phase2:bool)->Texture2D:
	var tex:Texture2D=null
	if boss:
		tex=art.asset("boss_%d_phase%d"%[b,2 if phase2 else 1])
		if tex==null:tex=art.asset("boss_%d"%b)
	else:
		tex=art.asset("enemy_%d_%d"%[b,k])
		if tex==null:tex=art.enemy_tex(clampi(b,0,3),k)
	if tex==null:tex=art.enemy_tex(clampi(b,0,3),k)
	return tex
func _rig_style(b:int,k:int,boss:bool)->int:
	if boss:return 3 if b<4 else b+6
	if b==1 and k==1:return 2
	if b>=4:
		if b in [6,9] or (b==4 and k==1) or (b==5 and k==2) or (b==8 and k!=1):return 1
		if b in [7,8] and k==1:return 2
	if (b==0 and k==2) or (b==2 and k==1) or (b==3 and k!=0):return 1
	return 0
func _rig(tex:Texture2D,style:int,phase:int)->Texture2D:
	if tex==null:return null
	if phase==0:return tex
	var key=str(tex.get_rid().get_id())+":"+str(style)+":"+str(phase)
	if pose_cache.has(key):return pose_cache[key]
	# Giant boss animation cels are native lossless resources, baked from this
	# exact rig below. Loading a cached image on demand avoids pixel-by-pixel
	# GDScript synthesis in the middle of combat. Old enemies retain their rig.
	if style>=10:
		var source_name=tex.resource_path.get_file().get_basename()
		if source_name.begins_with("boss_"):
			var baked=art.asset("BossCels04/%s_cel%d"%[source_name,phase])
			if baked!=null:
				pose_cache[key]=baked
				return baked
	var src=tex.get_image()
	if src==null:return tex
	if src.is_compressed():src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var w=src.get_width();var h=src.get_height()
	var bound=src.get_used_rect()
	if bound.size.x<6 or bound.size.y<7:return tex
	var dst=Image.create(w,h,false,Image.FORMAT_RGBA8)
	dst.fill(Color.TRANSPARENT)
	var center=bound.position.x+bound.size.x*.5
	var a=phase*TAU/8.0
	# Discrete cels, keeping the trunk and original material pixels. The
	# lower limbs and outer branches use distinct opposing row movements.
	for y in range(bound.position.y,bound.end.y):
		var v=(y-bound.position.y)/maxf(1,bound.size.y-1)
		for x in range(bound.position.x,bound.end.x):
			var c=src.get_pixel(x,y)
			if c.a<=0:continue
			var u=(x-center)/maxf(1,bound.size.x*.5)
			var dx=0.0
			var dy=0.0
			var side=-1.0 if u<0 else 1.0
			if style==0:
				var bend=smoothstep(.57,.98,v)
				var stride=sin(a)*side
				dx=stride*bend*2.2
				# The protracting foot lifts while the opposite foot remains
				# planted. Trunk and the opposite support leg keep their pixels.
				dy=-maxf(0.0,stride)*bend*1.6
			elif style==1:
				var cloth=smoothstep(.23,.99,v)
				dx=sin(a+v*4.0+u)*cloth*2.0
				dy=-absf(sin(a+u*2))*cloth*.85
			elif style==2:
				var bend=smoothstep(.28,.92,absf(u))
				var stride=cos(a+v*8.0+side*.9)
				dx=side*stride*bend*2.0
				dy=-maxf(0.0,stride)*bend*1.6
			elif style==3:dx=sin(a+v*4.2+side)*smoothstep(.48,.97,absf(u))*smoothstep(.21,.82,v)*1.7
			else:
				var edge=smoothstep(.35,.96,absf(u))
				var lower=smoothstep(.44,.98,v)
				var amp=clampf(bound.size.x*.037,2.0,5.2)
				# Giant avatars keep the vulnerable middle stable. This
				# independently animates distinct branches/arms/spheres.
				match style:
					10:
						var phase0=a+v*7.0+side*.8
						dx=sin(phase0)*amp*maxf(edge,lower*.70)
						dy=cos(phase0+u*3.2)*amp*.48*lower
					11:
						var phase0=a+floor(v*5.0)*1.9+side*.8
						dx=sin(phase0)*amp*.85*edge
						dy=cos(phase0)*amp*.46*edge
					12:
						var phase0=a+floor((u+1.0)*2.5)*1.4+floor(v*4.0)*.8
						dx=sin(phase0)*amp*.58*edge
						dy=cos(phase0)*amp*.68*edge
					13:
						var phase0=a+v*5.7-u*4.3
						dx=sin(phase0)*amp*maxf(edge,lower*.62)
						dy=-absf(sin(phase0))*amp*.8*lower*edge
					14:
						var phase0=a+u*4.4+v*5.0
						dx=sin(phase0)*amp*.64*lower
						dy=-absf(cos(phase0))*amp*.63*lower
					_:
						var phase0=a+u*6.2+v*6.4
						dx=sin(phase0)*amp*maxf(edge,lower*.68)
						dy=cos(phase0+side)*amp*.61*edge
			var tx=clampi(x+roundi(dx),0,w-1)
			var ty=clampi(y+roundi(dy),0,h-1)
			dst.set_pixel(tx,ty,c)
			if tx!=x and x>0 and src.get_pixel(x-1,y).a>.5 and dst.get_pixel(maxi(0,tx-1),ty).a<.01 and absf(dx)<1.9:
				dst.set_pixel(maxi(0,tx-1),ty,c.darkened(.08))
	var pose=ImageTexture.create_from_image(dst)
	pose_cache[key]=pose
	return pose
func draw_actor(a:PackedFloat32Array,i:int,b:int):
	if i+7>=a.size():return
	var mini_kind1214=int(a[i+2])
	if miniboss_visual1214.is_kind(mini_kind1214) and a[i+5]<=0.:
		var idx1214=int(i/8)
		var rec1214:Dictionary=actors_live[idx1214] if idx1214<actors_live.size() else {}
		var id1214=int(rec1214.get("id1211",-1))
		miniboss_visual1214.draw_actor1214(n,Vector2(a[i],a[i+1]),b,mini_kind1214,id1214,clock,last_p)
		return
	if b==9 and az_music113!=null and az_music113.draw_actor113(floori(i/8.0)):return
	var p=Vector2(a[i],a[i+1])
	var k=clampi(int(a[i+2]),0,2)
	var boss=a[i+5]>0
	var index=int(i/8.0)
	var rec:Dictionary=actors_live[index] if index<actors_live.size() else {}
	if not boss and enemy_anim06.draw(n,p,b,k,index,clock,rec,a[i+6]):return
	if boss:
		if boss06!=null and boss06.draw_actor(a,i,b,rec):return
		# All 20 production boss phases must be native raster atlases. Do not silently
		# fall back to an old floating/upscaled picture if packaging missed a phase.
		var key=Vector2i(b,2 if a[i+3]<=a[i+4]*.5 else 1)
		if not missing_boss10.has(key):
			missing_boss10[key]=true
			push_error("Invalid or missing 0.10 boss atlas "+str(key))
		return
	var phase2=(a[i+3]<=a[i+4]*.5 if b>=4 else a[i+3]<a[i+4]*.5) and boss
	var base=_enemy_base(b,k,boss,phase2)
	if base==null:return
	var style=_rig_style(b,k,boss)
	var moving=bool(rec.get("moving",false))
	var gait=int(floor(float(rec.get("phase",0.0))))%8
	var frame=int(floor(clock*(7.0 if boss else 11.0)+p.x*.05))%8 if style==1 or boss else (gait if moving else 0)
	if boss and b>=4:
		var motion=_boss_windup04(p)
		frame=posmod(frame+int(motion*3.0),8)
	var tex=_rig(base,style,frame)
	var face=1.0 if boss else float(rec.get("face",1.0))
	var sz=_size04(base,b,boss)
	var lift=0.0 if boss and b>=4 else (sin(clock*4.9+p.x*.03)*1.5 if style==1 or boss else (absf(sin(float(rec.get("phase",0.0))*.78))*.9 if moving else 0.0))
	var q=px(p+Vector2(0,-lift)+Vector2(rec.get("recoil",Vector2.ZERO)))
	n.draw_set_transform(px(p+Vector2(0,4)),0.0,Vector2(1.0,.32))
	n.draw_circle(Vector2.ZERO,(24.0 if boss and b>=4 else sz.x*(.46 if boss else .29)),Color(0,0,0,.37))
	n.draw_set_transform(Vector2.ZERO)
	var r=Rect2(q-Vector2(sz.x/2,sz.y*(.50 if boss and b>=4 else .79)),sz)
	if boss and b>=4:r.position.y=clampf(r.position.y,40.0,331.0-sz.y)
	if face<0:r=Rect2(r.position+Vector2(sz.x,0),Vector2(-sz.x,sz.y))
	if boss:art.glow(q-Vector2(0,sz.y*.25),_light04(b),.24 if not phase2 else .33,sz.x*.65)
	var flash=clampf(a[i+6]/.15,0,1)
	var color=Color(1.18,1.18,1.18).lerp(Color(1.75,1.55,1.45),flash)
	n.draw_texture_rect(tex,r,false,color)
	# No always-on weak-point ring; real collision is native core data.
func draw_projectiles(shots:PackedFloat32Array,visuals=PackedInt32Array()):
	if item_visual110!=null:item_visual110.shot_visuals=visuals
	for i in range(0,shots.size()-5,6):
		var p=px(Vector2(shots[i],shots[i+1]))
		var v=Vector2(shots[i+2],shots[i+3])
		var d0=v.normalized() if v.length_squared()>.01 else Vector2.RIGHT
		var normal=d0.orthogonal()
		var hostile=shots[i+4]>0
		var kind=int(shots[i+5])
		var vid127:int=int(i/6)*2+1
		# Native ownership is still friendly after parry. Only the renderer
		# reads the negative marker and selects the exact original enemy art.
		if not hostile and vid127<visuals.size() and visuals[vid127]<0:
			kind=-1-int(visuals[vid127]);hostile=true
		if hostile and miniboss_fx1214!=null:
			var mini1214=kind if kind>=100 and kind<=105 else (int(visuals[vid127]) if vid127<visuals.size() else -1)
			if miniboss_fx1214.draw_projectile(mini1214,p,v,clock):continue
		if hostile and attack101!=null and attack101.draw_projectile(biome101,kind,p,v,clock):continue
		if not hostile and vid127<visuals.size():
			var variant127:int=visuals[vid127]
			if variant127==70:
				var rendered127=false
				for effect127 in ultimate_effects127:
					if effect127.has_method("draw_projectile") and effect127.draw_projectile(p,v,clock):rendered127=true;projectile_draws127+=1;break
				if rendered127:continue
			elif variant127 in [72,73,74] and skill_projectile127!=null and skill_projectile127.draw_projectile(variant127,p,v,clock):projectile_draws127+=1;continue
			elif variant127 in [75,76,77,78] and melee_fx128!=null and melee_fx128.draw_projectile(variant127,p,v,clock):projectile_draws127+=1;continue
		if not hostile and vid127<visuals.size() and legacy_projectile1211!=null and legacy_projectile1211.draw_projectile(kind,int(visuals[vid127]),p,v,clock):projectile_draws127+=1;continue
		if not hostile and Catalog129.new_id(kind) and kind!=38 and vid127<visuals.size() and int(visuals[vid127]) in [80,92,93] and ranged_fx129!=null and ranged_fx129.draw_projectile(kind,p,v,clock):ranged_draws129+=1;projectile_draws127+=1;continue
		if not hostile and item_visual110!=null and item_visual110.projectile_at(i/6,kind,p,v,clock):continue
		var c=WEAPON_COLORS[clampi(kind,0,Catalog129.MAX_ID)]
		var radius=2.0
		if hostile:
			var b=clampi(int(kind/4.0),0,9)
			var variant=posmod(kind,4)
			c=_light04(b).lerp(HOSTILE,.56)
			radius=2.9 if variant==1 or variant==3 else 2.1
		else:radius=3.0 if Catalog129.magic_projectile(kind) else 2.0
		var tail=clampf(v.length()*.047,5.0,25.0)
		n.draw_line(p-d0*tail,p,tint(c,.20),radius*1.15)
		n.draw_line(p-d0*tail*.62,p,tint(c,.72),maxf(1.0,radius))
		if hostile:
			art.glow(p,c,.56,8.0)
			n.draw_circle(p,radius+1,Color("#3a1c29"))
			n.draw_circle(p,radius,c)
			n.draw_line(p-d0*1.5,p+d0*1.5,Color("#fff1d2"),1)
			if posmod(kind,4)==1:n.draw_line(p-normal*radius,p+normal*radius,Color("#f7a28d"),1)
			if kind>=16:_projectile04(clampi(int(kind/4.0),4,9),posmod(kind,4),p,d0,radius,c)
		elif Catalog129.magic_projectile(kind):
			art.glow(p,c,.68,10.0)
			n.draw_colored_polygon(PackedVector2Array([p+d0*radius*1.4,p+normal*radius,p-d0*radius,p-normal*radius]),c)
			n.draw_line(p-d0*1.5,p+d0*2,Color("#ecffff"),1)
		else:
			n.draw_line(p-d0*3.0,p+d0*2.5,c.darkened(.14),radius*1.2)
			n.draw_line(p-d0*1.0,p+d0*2.5,Color("#fff7de"),1)
func _hero_sprite(p:Vector2,id:int,pose:int,face:float,color:Color):
	var tex:Texture2D=art.hero_tex(clampi(id,0,4),clampi(pose,0,2))
	if tex==null:return
	var sz=tex.get_size()*30.0/maxf(1,tex.get_height())
	var r=Rect2(px(p-Vector2(sz.x*.5,sz.y-7)),sz)
	if face<0:r=Rect2(r.position+Vector2(sz.x,0),Vector2(-sz.x,sz.y))
	n.draw_texture_rect(tex,r,false,color)
var weapon_actions1212:RefCounted
func draw_hero(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool):
	if s.size()<35:return
	var id=clampi(int(s[24]),0,4)
	var d0=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
	var weapon=clampi(int(s[14+int(s[16])]),0,Catalog129.MAX_ID)
	var c=WEAPON_COLORS[weapon]
	if hero07!=null and hero07._atlas(id)!=null:
		for e in echoes:
			if not hero07.echo_sector(e["p"],int(e["id"]),int(e.get("sector",hero07.facing_sector)),float(e["life"])/.19):
				_hero_sprite(e["p"],int(e["id"]),int(e["pose"]),float(e["face"]),tint(Color("#a2d8ec"),float(e["life"])/.19*.29))
		# Accepted native reload / charge only. Existing priority for roll,
		# hurt, skill, ultimate and death remains higher; actual cooldowns unchanged.
		if s[20]<=0. and s[34]<=0. and s[28]<=.025 and not hero07.hurt_active118 and hero07.roll_age>=hero07.dash_total+.075 and not (ultimate07.size()>=13 and ultimate07[5]>0.) and not (attack_skill and attack_age<attack_len):
			if weapon_actions1212==null:weapon_actions1212=preload("res://HeroWeaponAction1212.gd").new(n)
			var action1212:Dictionary=weapon_actions1212.state(s,n.core)
			if not action1212.is_empty() and weapon_actions1212.draw_action(id,weapon,str(action1212.mode),float(action1212.elapsed),float(action1212.duration),p,d0,hero07):
				if s[19]>0:
					for j in range(4):
						var a0=clock*2.2+j*PI*.5
						n.draw_arc(p,13,a0,a0+PI*.30,9,tint(Color("#aed9e4"),minf(.58,s[19]+.13)),1)
				return
		var pose:Dictionary=hero07.draw_body(s,p,d0,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,Recoil122.visual_age(weapon,recoil_age),hero_face)
		if not pose.is_empty():
			var att=attack_age<attack_len and pose["action"]!="ultimate"
			var hand:Vector2=pose["hand"];var draw_dir:Vector2=pose["weapon_dir"]
			# Actual attack trails stay centered on the core damage geometry.
			# The weapon itself is attached to the frame's articulated hand.
			if att and not attack_skill and not pose.has("combo128_stage") and attack_weapon in [0,3,4,13,16,18] and attack_weapon not in [13,18]:
				_draw_swing(p,attack_dir,attack_weapon,smoothstep(0.,1.,attack_age/maxf(.01,attack_len)))
			# F effects are drawn from their independent accepted-cast clock in draw_core_fx.
			if pose["draw_weapon"]:
				if Catalog129.new_id(weapon) and n.core!=null:
					var cd129:PackedFloat32Array=n.core.combat_data()
					if s[31]>0. and cd129.size()>=2:
						var stats129:PackedFloat32Array=n.core.weapon_stats110(weapon,int(cd129[clampi(int(s[16]),0,1)]))
						if stats129.size()>=6 and stats129[5]>0.:
							pose["mode129"]="reload";pose["action_progress129"]=clampf(1.-s[31]/stats129[5],0.,1.)
					elif Catalog129.charged(weapon) and cd129.size()>=13 and cd129[12]>0.:
						pose["mode129"]="charge";pose["action_progress129"]=clampf(cd129[12],0.,1.)
				weapon_grip091.set_attack_pose126(weapon,pose,attack_age,attack_len,recoil_age,attack_weapon,attack_skill)
				weapon_grip091.draw(weapon,pose,hero07)
			if pose["action"]!="ultimate" and weapon not in [0,3,4,13,16,18,21,22,23,24,25,26,38]:
				var q=weapon_grip091.tip(weapon,hand,draw_dir)
				var shown=item_visual110!=null and item_visual110.draw_muzzle(q,draw_dir,weapon)
				if not shown and recoil_age<.055:
					var f=1.-recoil_age/.055
					n.draw_colored_polygon(PackedVector2Array([q-draw_dir*2,q+draw_dir.orthogonal()*3,q+draw_dir*(5+f*6),q-draw_dir.orthogonal()*3]),tint(c.lightened(.47),f))
					point(q,2.,tint(Color("#fff8cf"),f))
			if s[19]>0:
				for j in range(4):
					var a0=clock*2.2+j*PI*.5
					n.draw_arc(p,13,a0,a0+PI*.30,9,tint(Color("#aed9e4"),minf(.58,s[19]+.13)),1)
			return
	for e in echoes:
		var col=tint(Color("#a2d8ec"),float(e["life"])/.19*.29)
		_hero_sprite(e["p"],int(e["id"]),int(e["pose"]),float(e["face"]),col)
	n.draw_set_transform(px(p+Vector2(0,4)),0.0,Vector2(1,.37))
	n.draw_circle(Vector2.ZERO,8.0,Color(0,0,0,.32))
	n.draw_set_transform(Vector2.ZERO)
	var offset=Vector2.ZERO
	if s[28]>0:offset=-d0*minf(1.5,s[28]*9)
	var bob=roundf(absf(sin(step_clock*PI))*1.0) if moving else 0.0
	var col=Color(1.13,1.13,1.13)
	if s[28]>0:col=col.lerp(Color(1.9,1.52,1.52),clampf(s[28]/.22,0,1))
	_hero_sprite(p+offset+Vector2(0,-bob),id,hero_pose if moving else 0,hero_face,col)
	var att=attack_age<attack_len
	var draw_dir=d0
	var profile:Vector3=Recoil122.profile(weapon)
	var duration=maxf(.13,profile.z)
	var muzzle_recoil=maxf(0.0,1-recoil_age/duration)*clampf(profile.x*.43,1.7,7.3)
	if att and not attack_skill and attack_weapon in [0,3,4,13,16,18]:
		var f=smoothstep(0.0,1.0,attack_age/attack_len)
		draw_dir=attack_dir.rotated(lerpf(-1.28,1.28,f))
		if attack_weapon not in [13,18]:_draw_swing(p,attack_dir,attack_weapon,f)
	# F effects use their independent accepted-cast clock in draw_core_fx.
	_weapon_at04(px(p+Vector2(draw_dir.x*5,0)-draw_dir*muzzle_recoil),draw_dir,weapon)
	if recoil_age<.055 and not (weapon in [0,3,4,13,16,18,21,22,23,24,25,26,38]):
		var q=px(p+draw_dir*25.0)
		var f=1-recoil_age/.055
		n.draw_colored_polygon(PackedVector2Array([q-draw_dir*2,q+draw_dir.orthogonal()*3,q+draw_dir*(5+f*6),q-draw_dir.orthogonal()*3]),tint(c.lightened(.47),f))
		point(q,2.0,tint(Color("#fff8cf"),f))
	if s[19]>0:
		for j in range(4):
			var a0=clock*2.2+j*PI*.5
			n.draw_arc(p,13,a0,a0+PI*.30,9,tint(Color("#aed9e4"),minf(.58,s[19]+.13)),1)
func draw_corridor_hero(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool):
	if s.size()<35:return
	var w=clampi(int(s[14+int(s[16])]),0,Catalog129.MAX_ID)
	var d=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
	if hero07!=null:
		var pose:Dictionary=hero07.draw_body(s,p,d,moving,10.,.18,false,w,d,10.,hero_face)
		if not pose.is_empty():
			if pose["draw_weapon"]:
				weapon_grip091.draw(w,pose,hero07)
			return
	art.hero(p,int(s[24]),clock,moving,d.x,false)
	_weapon_at04(p+Vector2(d.x*5.,0.),d,w)
func draw_hub_hero(p:Vector2,id:int,time:float,moving:bool,dir:float):
	_draw_hub_hero08(p,id,time,moving,Vector2(dir if absf(dir)>.01 else 1.,0.))
func draw_hub_hero_dir(p:Vector2,id:int,time:float,moving:bool,direction:Vector2):
	if direction.length_squared()>.01:hub_direction08=direction.normalized()
	_draw_hub_hero08(p,id,time,moving,hub_direction08)
func _draw_hub_hero08(p:Vector2,id:int,time:float,moving:bool,direction:Vector2):
	if hero07!=null:
		var pose:Dictionary=hero07.display_pose(p,id,time,moving,direction)
		if not pose.is_empty():
			weapon_grip091.draw([16,2,5,3,4][id],pose,hero07)
			return
	var dir=-1. if direction.x<0 else 1.
	art.hero(p,id,time,moving,dir,true)

func _draw_swing(p:Vector2,d0:Vector2,w:int,f:float):
	var c=WEAPON_COLORS[w]
	var r=54.0 if w==3 else (49.45 if w==16 else 36.0)
	var angle=d0.angle()
	var alpha=sin(PI*clampf(f,0,1))
	if w==3:
		for j in range(4):
			var radius=r*(.56+.105*j)
			outline_circle(p,radius,tint(c,(.09+.13*j)*alpha),1.0+j*.5)
		for j in range(10):
			var a0=TAU*j/10+f*.65
			var d=Vector2.from_angle(a0)
			n.draw_line(p+d*(r*.70),p+d*(r*.92),tint(c,alpha*.65),1)
	else:
		var cur=lerpf(-1.39,1.39,f)
		var old=maxf(-1.39,cur-.95)
		for j in range(4):n.draw_arc(p,r-(j*3.0),angle+old-j*.04,angle+cur,20,tint(c.lightened(.35),alpha*(.8-j*.16)),2.0 if j==0 else 1.0)
		var q=p+Vector2.from_angle(angle+cur)*r
		n.draw_line(q-d0.orthogonal()*2,q+d0.orthogonal()*2,tint(Color("#e5ffff"),alpha),1)
func _draw_skill(p:Vector2,d0:Vector2,id:int,f:float):
	var alpha=sin(PI*clampf(f,0,1))
	match id:
		0:
			for j in range(5):n.draw_arc(p,85.0-j*9,d0.angle()-1.36,d0.angle()+1.36,26,tint(Color("#9fe8ea"),alpha*(.68-j*.10)),2)
		1:
			for j in range(-3,4):
				var d=d0.rotated(j*.075)
				n.draw_line(p+d*14,p+d*(30+85*f),tint(Color("#d1e8fa"),alpha*.32),1)
		2:
			for j in range(3):outline_circle(p,95.0*(.76+.08*j),tint(Color("#a1e9fa"),alpha*(.23+j*.13)),2)
			for j in range(12):
				var angle=TAU*j/12.0
				var d=Vector2.from_angle(angle)
				var q=p+d*(95.0*(.55+.45*f))
				n.draw_line(q-d*7,q+d*4,tint(Color("#e4faff"),alpha),1)
		3:
			for j in range(3):outline_circle(p,85.0*(.56+.14*j),tint(Color("#f6c880"),alpha*(.18+j*.16)),3-j*.5)
		_:
			for j in range(5):n.draw_arc(p,62.0-j*8,d0.angle()-.8,d0.angle()+.8,24,tint(Color("#94dfe5"),alpha*(.7-j*.12)),2)
func draw_particles():
	enemy_death1211.draw1211(n)
	for r in corpses:
		var base=_enemy_base(int(r["biome"]),int(r["kind"]),bool(r["boss"]),bool(r["phase2"]))
		if base==null:continue
		var f=float(r["life"])/float(r["max"])
		var size=_size04(base,int(r["biome"]),bool(r["boss"]))
		var q=Vector2(r["p"])
		n.draw_set_transform(px(q),float(r["spin"])*(1-f)*.65)
		var rect=Rect2(-Vector2(size.x*.5,size.y*(.5 if bool(r["boss"]) and int(r["biome"])>=4 else .79))+Vector2(0,(1-f)*2),size)
		n.draw_texture_rect(base,rect,false,tint(Color("#70818b"),f*.64))
		n.draw_set_transform(Vector2.ZERO)
	for f in particles:
		var frac=clampf(float(f["life"])/float(f["max"]),0,1)
		point(f["p"],float(f["size"]),tint(f["c"],frac*.95))
	if item_visual110!=null:
		item_visual110.draw_feedback()
# Original non-musical synthesized Foley: filtered noise and decaying impulses.
func _make_audio():
	# Approved voice recordings stay on the original hurt_voice102 path.
	pass
func sfx(key:String,pitch:float=1.0,offset_db:float=0.0):
	if muted or effects_level113<=0. or n.score113==null:return
	if monitor113:sound_counts113[key]=int(sound_counts113.get(key,0))+1
	n.score113.sound.legacy(key,pitch,offset_db)

# Expansion04: six new families, rendered on exactly the core's collision shapes.
# A giant creature's appendages are decorative; the 25px target area is marked
# at the true simulation anchor, not dragged along with a decorative tentacle.
func _size04(base:Texture2D,b:int,boss:bool)->Vector2:
	if not boss or b<4:return base.get_size()*(104.0 if boss else 29.0)/maxf(base.get_width(),base.get_height())
	var size=base.get_size()
	var factor=minf(GOD_SIZE04[clampi(b-4,0,5)]/maxf(1,size.x),176.0/maxf(1,size.y))
	return size*factor
# Real independent satellite constructs must remain visible on top of a
# large boss, while the player and HUD still draw later. No second boundary.
func draw_hazard_edges(data:PackedFloat32Array):
	if not boss_room101 or attack101==null:return
	for i in range(0,data.size()-11,12):
		var kind=int(data[i]);var shape=int(data[i+1])
		if not _foreground_hazard102(kind,shape):continue
		var p=Vector2(data[i+2],data[i+3]);var q=Vector2(data[i+4],data[i+5])
		var r=maxf(1.0,data[i+6]);var w=maxf(.1,data[i+7])
		attack101.draw_hazard(biome101,kind,shape,p,q,r,w,data[i+8],data[i+10],data[i+11])
func _warning_disk04(kind:int,p:Vector2,r:float,c:Color,prog:float):
	# A distinct material motif helps identify what is about to happen.
	# Every hostile warning retains the warm, complete edge above.
	var alpha=(.28+.32*prog)*(.83+.17*sin(clock*8))
	var spin=clock*.56
	if kind in [20,29,31,32,33,36,43]:
		var points=PackedVector2Array()
		for j in range(7):
			var a=spin+j*TAU/6.0
			points.append(p+Vector2.from_angle(a)*r*.58)
		n.draw_polyline(points,tint(c,alpha),1)
		for j in range(6):
			var d=Vector2.from_angle(j*TAU/6.0+spin)
			n.draw_line(p+d*r*.73,p+d*r*.87,tint(c.lightened(.3),alpha),1)
	elif kind in [19,26,27,42]:
		outline_circle(p,r*.58,tint(c,alpha),1)
		for j in range(4):
			var a=j*PI*.5-spin
			n.draw_arc(p,r*.36,a,a+1.0,12,tint(c,alpha),1)
	elif kind in [22,23,24,35,38,39]:
		for j in range(8):
			var d=Vector2.from_angle(j*TAU/8.0)
			n.draw_line(p+d*r*.52,p+d*r*.75,tint(c,alpha),1)
	else:
		for j in range(4):
			var a=spin+j*PI*.5
			n.draw_line(p+Vector2.from_angle(a)*r*.42,p+Vector2.from_angle(a)*r*.68,tint(c,alpha),1)

func _spiral04(p:Vector2,r:float,c:Color,alpha:float,arms:int,turn:float,direction:float):
	for j in range(arms):
		var pts=PackedVector2Array()
		for k in range(16):
			var f=k/15.0
			var a=clock*direction*1.8+j*TAU/arms+f*turn
			pts.append(p+Vector2.from_angle(a)*r*(.14+.72*f))
		n.draw_polyline(pts,tint(c,alpha),1.5)
func _runes04(p:Vector2,r:float,c:Color,alpha:float,count:int=8):
	var rad=r*.78
	for j in range(count):
		var d=Vector2.from_angle(j*TAU/count+clock*.33)
		var u=d.orthogonal()
		var z=p+d*rad
		var size=clampf(r*.11,1.3,4.0)
		n.draw_polyline(PackedVector2Array([z-u*size,z+d*size,z+u*size,z-d*size*.6,z-u*size]),tint(c,alpha),1.0)
func _disk04(kind:int,p:Vector2,r:float,c:Color,alpha:float):
	var light=c.lightened(.44)
	match kind:
		19,25,26:
			# Pressure pulses under the water, not generic particles.
			for j in range(3):
				var f=fmod(clock*.72+j/3.0,1.0)
				outline_circle(p,r*(.24+.68*f),tint(light,alpha*(1-f)*.73),1.1)
			for j in range(12):
				var f=fmod(clock*.53+art.h(j,kind,11),1.0)
				var d=Vector2.from_angle(TAU*art.h(j,kind,13))
				var z=p+d*r*(.30+.54*f)
				outline_circle(z,minf(2.7,r*.12)*(1-f)+.7,tint(light,(1-f)*alpha),1)
		20,29:
			# Crimson-gold cursed sigil; four serrated gate motifs.
			outline_circle(p,r*.78,tint(light,alpha*.67),1)
			_runes04(p,r,c.lightened(.35),alpha,8)
			for j in range(4):
				var d=Vector2.from_angle(j*PI*.5+PI*.25)
				var ort=d.orthogonal()
				n.draw_polyline(PackedVector2Array([p+d*r*.60,p+ort*r*.23,p-d*r*.28,p-ort*r*.23,p+d*r*.60]),tint(light,alpha*.75),1)
		21,31:
			# Portal skin: calm black center and many differently rotated
			# cold-gold arcs in the real circular hazard.
			n.draw_circle(p,r*.64,tint(Color("#171a31"),alpha*.66))
			for j in range(6):
				var a=clock*(1.9+(j%2)*.7)+j*TAU/6.0
				n.draw_arc(p,r*(.46+(j%3)*.14),a,a+1.05,16,tint(c.lerp(Color("#ffd8a9"),.35 if j%2==0 else .03),alpha*.85),1.2)
			_runes04(p,r,light,alpha*.65,7)
		22,35:
			# Thorned branches rooted in the marked patch.
			for j in range(13):
				var a=TAU*j/13.0+art.h(j,kind,3)*.2
				var d=Vector2.from_angle(a)
				var normal=d.orthogonal()
				var z=p+d*r*(.18+art.h(j,kind,8)*.49)
				var len=r*(.13+.09*sin(clock*9+j))
				n.draw_colored_polygon(PackedVector2Array([z-d*len*.6,z+normal*2.0,z+d*len,z-normal*2.0]),tint(c.darkened(.42),alpha*.92))
				n.draw_line(z-d*len*.5,z+d*len,tint(light,alpha*.70),1)
		23,38:
			# Oily puddles with independent cells, trapped bubbles and sticky
			# strands anchored to the real pool instead of an opaque sprite.
			for j in range(15):
				var d=Vector2.from_angle(TAU*art.h(j,kind,44))
				var f=fmod(clock*.4+art.h(j,kind,3),1.0)
				var z=p+d*r*.69*sqrt(art.h(j,kind,14))
				var rad=minf(r*.15,2.1+f*3)
				n.draw_circle(z,rad,tint(c.darkened(.43),alpha*.47))
				n.draw_arc(z,rad*.86,PI*.91,PI*1.77,11,tint(light,alpha*(1-f)*.78),1)
				if f>.88:point(z+Vector2(1,-2),1,tint(light,alpha))
		24,43:
			# Abstract unstable cosmic core: three independent rotating
			# pulse arcs and inward light shards.
			var dark=Color("#351938") if kind==43 else Color("#4b312d")
			n.draw_circle(p,r*.4,tint(dark,alpha*.78))
			for j in range(3):
				var a=clock*2.3+j*TAU/3.0
				n.draw_arc(p,r*.77,a,a+1.54,20,tint(light,alpha*.85),2)
				var d=Vector2.from_angle(a+1.1)
				n.draw_line(p+d*r*.44,p+d*r*.70,tint(c,alpha),1)
			outline_circle(p,r*.44,tint(c.lightened(.55),alpha*.74),1.5)
		27,42:
			# Spiral current/gravity well. The dark core does not mask the
			# outer actual damage perimeter; flow direction reads inward.
			var dark=Color("#13232d") if kind==27 else Color("#171328")
			n.draw_circle(p,r*.43,tint(dark,alpha*.84))
			_spiral04(p,r,light,alpha*.85,3,2.7,-1.0 if kind==42 else 1.0)
			outline_circle(p,r*.29,tint(c.lightened(.32),alpha*.5),1)
		36:
			# Harmless brood portal: leaves, not a red damage tell.
			for j in range(5):
				var a=clock*.7+j*TAU/5.0
				var d=Vector2.from_angle(a)
				var o=d.orthogonal()
				var z=p+d*r*.52
				n.draw_colored_polygon(PackedVector2Array([p,z+o*r*.17,z+d*r*.18,z-o*r*.17]),tint(c,alpha*.45))
			_runes04(p,r,light,alpha*.65,5)
		39,40:
			_spiral04(p,r,light,alpha*.67,4,1.35,1)
			for j in range(8):
				var d=Vector2.from_angle(j*TAU/8.0+clock)
				n.draw_line(p+d*r*.29,p+d*r*.75,tint(c,alpha*.78),1)
		_:
			_runes04(p,r,light,alpha*.68,7)

func _capsule04(kind:int,p:Vector2,q:Vector2,r:float,c:Color,alpha:float):
	var d=(q-p).normalized()
	var normal=d.orthogonal()
	var count=clampi(int(p.distance_to(q)/8.0),5,64)
	if kind in [25,30,34,37,38]:
		# Each longitudinal section follows a separate phase. 25/37 are
		# curved tentacles with suckers, 34 bark/branches, 38 viscous bands.
		# Width + side-offset is strictly less than the capsule radius.
		var left=PackedVector2Array()
		var right=PackedVector2Array()
		var inner=PackedVector2Array()
		var width=r*(.66 if kind in [25,37,38] else .48)
		for j in range(count+1):
			var f=j/float(count)
			var off=sin(f*13.0-clock*8.0+kind)*r*.22*sin(PI*f)
			var z=p.lerp(q,f)+normal*off
			var thick=width*(.72+.28*sin(PI*f))*(.85+.15*sin(f*19+clock*5))
			left.append(z+normal*thick)
			right.append(z-normal*thick)
			inner.append(z-normal*thick*.3)
			if kind not in [38] and j%2==0:
				var z0=z+normal*thick*.30
				outline_circle(z0,maxf(1.1,minf(r*.26,3.8)),tint(c.lightened(.45),alpha*.75),1.1)
			if kind==34 and j%3==0:
				var sign0=-1.0 if j%2==0 else 1.0
				n.draw_line(z,z+normal*sign0*r*.63-d*2,tint(c.lightened(.32),alpha*.7),1)
		var pts=PackedVector2Array(left)
		for j in range(right.size()-1,-1,-1):pts.append(right[j])
		n.draw_colored_polygon(pts,tint(c.darkened(.30),alpha*.82))
		n.draw_polyline(left,tint(c.lightened(.22),alpha*.72),1)
		n.draw_polyline(inner,tint(c.lightened(.43),alpha*.78),maxf(1.0,r*.18))
		for j in range(2,count,3):
			var z=p.lerp(q,j/float(count))+normal*sin(j*.7+clock*5)*r*.32
			if kind==38:outline_circle(z,minf(r*.24,2.6),tint(c.lightened(.43),alpha*.69),1)
			elif kind in [25,37]:outline_circle(z,minf(r*.26,3.3),tint(c.lightened(.30),alpha*.78),1)
	elif kind==44:
		# Dark spatial tear with jagged braided edges, confined to its
		# physical width. Neon energy sits on the fractured surface.
		var a0=PackedVector2Array()
		var a1=PackedVector2Array()
		var center=PackedVector2Array()
		for j in range(count+1):
			var f=j/float(count)
			var z=p.lerp(q,f)+normal*sin(j*2.2+clock*12)*r*.25
			a0.append(z+normal*r*.43)
			a1.append(z-normal*r*.43)
			center.append(z)
		var poly=PackedVector2Array(a0)
		for j in range(a1.size()-1,-1,-1):poly.append(a1[j])
		n.draw_colored_polygon(poly,tint(Color("#141227"),alpha*.86))
		n.draw_polyline(a0,tint(c.lightened(.38),alpha),1.4)
		n.draw_polyline(a1,tint(c.lightened(.25),alpha),1.4)
		n.draw_polyline(center,tint(c.lightened(.58),alpha*.55),1)
	elif kind in [21,32,41]:
		# The real rotating or fixed beam radius is unchanged. Several
		# interior filaments travel forward and change color by family.
		n.draw_line(p,q,tint(c,.52*alpha),r*1.32)
		n.draw_line(p,q,tint(c.lightened(.36),alpha*.89),maxf(1.0,r*.32))
		for side in [-1,1]:
			var pts=PackedVector2Array()
			for j in range(count+1):
				var f=j/float(count)
				pts.append(p.lerp(q,f)+normal*side*r*(.38+.12*sin(j*1.7-clock*11)))
			n.draw_polyline(pts,tint(c.lerp(Color("#fff0c4"),.49 if kind==32 else .24),alpha*.75),1)
		for j in range(count):
			var f=fmod(j/float(count)+clock*.9,1.0)
			point(p.lerp(q,f)+normal*sin(j*2.1+clock*10)*r*.53,1.7,tint(Color("#eefaff"),alpha*.67))
	else:_capsule_effect(kind,p,q,r,c,alpha)

func _ring04(kind:int,p:Vector2,r:float,w:float,c:Color,alpha:float):
	var minr=maxf(.2,r-w*.70)
	var maxr=r+w*.70
	var light=c.lightened(.42)
	if kind in [26,19,27]:
		for j in range(3):
			var rad=lerpf(minr,maxr,.2+.3*j)
			var pts=PackedVector2Array()
			for i in range(49):
				var a=TAU*i/48.0
				pts.append(p+Vector2.from_angle(a)*(rad+sin(a*13+clock*9+j)*w*.16))
			n.draw_polyline(pts,tint(light,alpha*(.55-.11*j)),1.2)
	elif kind in [31,33]:
		for j in range(14):
			var a=clock*(1.2 if kind==31 else -1.6)+j*TAU/14
			n.draw_arc(p,lerpf(minr,maxr,(j%3)/2.0),a,a+.32,8,tint(c.lerp(Color("#ffe3a2"),.4 if j%2==0 else .1),alpha*.88),1.5)
	elif kind in [35,39]:
		for j in range(24):
			var a=TAU*j/24+clock*.35
			var d=Vector2.from_angle(a);var z=p+d*lerpf(minr,maxr,(.5+.45*sin(clock*7+j)))
			if kind==39:outline_circle(z,minf(w*.43,3.5),tint(light,alpha*.60),1.1)
			else:n.draw_line(z-d*w*.35,z+d*w*.31,tint(light,alpha*.75),1.4)
	else:
		for j in range(20):
			var a=TAU*j/20+clock*.8
			var d=Vector2.from_angle(a);var z=p+d*r
			n.draw_line(z-d*w*.68,z+d*w*.68,tint(light,alpha*.77),1.3)
			if j%4==0:point(z,2,tint(c.lightened(.6),alpha*.8))
		outline_circle(p,minr,tint(c,alpha*.52),1)

func _sector04(kind:int,p:Vector2,a:float,r:float,theta:float,c:Color,alpha:float):
	if kind not in [25,28,34,37,30]:return
	var count=5 if kind==28 else 3
	for j in range(count):
		var f=(j+.5)/count
		var angle=a-theta+theta*2*f
		var q=p+Vector2.from_angle(angle)*r*.87
		var width=minf(5.5,maxf(1.1,r*sin(theta)*.12))
		_capsule04(30 if kind==28 else kind,p+Vector2.from_angle(angle)*r*.13,q,width,c,alpha*.8)

func _projectile04(b:int,variant:int,p:Vector2,d:Vector2,r:float,c:Color):
	var norm=d.orthogonal()
	var light=c.lightened(.48)
	match b:
		4:
			n.draw_colored_polygon(PackedVector2Array([p+d*r*.96,p+norm*r*.78,p-d*r,p-norm*r*.78]),light)
			point(p-d*.7,1,Color("#eafdf8"))
		5:
			n.draw_polyline(PackedVector2Array([p+d*r,p+norm*r,p-d*r,p-norm*r,p+d*r]),Color("#f9c48e"),1)
		6:
			n.draw_arc(p,r*.88,clock*5+variant,clock*5+variant+2.7,12,Color("#ddd5fb"),1)
		7:
			n.draw_line(p-d*r,p+d*r,Color("#ead28b"),1.25)
		8:
			point(p+norm*r*.38,1.0,Color("#dce8b6"))
			outline_circle(p,r*.74,tint(light,.82),1)
		9:
			n.draw_line(p-d*r,p+d*r,Color("#ffe5f9"),1.4)
			n.draw_line(p-norm*r*.68,p+norm*r*.68,Color("#d296f0"),1)

func _boss_windup04(p:Vector2)->float:
	var f=0.0
	for h in hazard_prev:
		if h.size()<7:continue
		if p.distance_squared_to(h[1])>160.0:continue
		if bool(h[2]):f=maxf(f,.78)
		elif float(h[5])>0.0:f=maxf(f,1.0-float(h[5])/maxf(.01,float(h[6])))
	return clampf(f,0,1)
func _weapon_sound04(k:int)->String:
	if Catalog129.new_id(k):return Catalog129.sound_new(k)
	if k>=17 and k<=20:return ["magic","sword","scatter","rail"][k-17]
	if k==16:return "sword"
	if k>=10:return ["tide","glyph","time","roots","ooze","stellar"][clampi(k-10,0,5)]
	return "rail" if k==9 else ("scatter" if k==7 else ("magic" if k in [2,5,8] else "gun"))
func _weapon_at04(p:Vector2,d:Vector2,k:int):
	if k<10 or k>=16:
		art.weapon_at(p,d,k)
		return
	var tex:Texture2D=art.asset("weapon_%d"%k)
	if tex==null:
		art.weapon_at(p,d,clampi(k-10+3,0,9))
		return
	var sz=tex.get_size()*[24.0,23.0,25.0,22.0,26.0,24.0][k-10]/maxf(1,tex.get_width())
	var q=d.orthogonal()
	var start=p-d*2-q*sz.y*.5
	n.draw_polygon(PackedVector2Array([start,start+d*sz.x,start+d*sz.x+q*sz.y,start+q*sz.y]),PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),tex)


func set_item_packets110(core:Object,dt:float,s:PackedFloat32Array):
	if item_visual110==null:return
	for key in item_visual110.observe(core,s,dt):sfx(key)

# New weapons: these are short trails for the physical accepted native strike,
# not a second weapon sprite, hitbox, or pre-attack warning.
func melee_trail126(k:int,p:Vector2,q:Vector2,f:float,reach:float):
	var phase:float=1.-f
	var d:Vector2=(q-p).normalized()
	if d.length_squared()<.1:return
	var side:Vector2=d.orthogonal()
	var base:Color=Color("#b7e5df")
	var hot:Color=Color("#fff5d8")
	if k==31 or k==34:
		# Spear and rapier: a straight stabbing trail only. No sword arc
		# and no circular slash around the actor. Blade tip flies forward.
		base=Color("#90c9bb") if k==31 else Color("#abb9f2")
		var h:float=3.2 if k==31 else 1.8
		var head:Vector2=(p+d*reach).round()
		var tail:Vector2=(p+d*maxf(10.,reach-(27. if k==31 else 19.)*(.45+.55*f))).round()
		var wide:float=h*(.55+.45*f)
		n.draw_colored_polygon(PackedVector2Array([tail,(head-d*9.+side*wide).round(),head,(head-d*9.-side*wide).round()]),tint(base,f*.44))
		n.draw_line((tail+d*4.).round(),head,tint(hot,f*.84),1)
		for j in range(3 if k==31 else 2):
			var off:float=(float(j)-1.)*(2.5 if k==31 else 1.5)
			var start_pos:Vector2=(tail+side*off-d*(4.+float(j)*6.+7.*phase)).round()
			n.draw_line(start_pos,(start_pos+d*(7.+6.*f)).round(),tint(base,f*.70),1)
		# Only a few native pixels leave the tip after the hit.
		for j in range(3):
			var v:Vector2=(d+side*(float(j)-1.)*.37).normalized()
			point((head+v*phase*4.).round(),1,tint(hot,f*.66))
		return
	if k==35:
		# Mace: compact crushing impact on the hit-facing side. Individual
		# angular chips follow the short heavy impact instead of a ring.
		base=Color("#d99b76")
		var at:Vector2=(p+d*reach*.86).round()
		var radius:float=3.+phase*7.
		for j in range(7):
			var v:Vector2=d.rotated((float(j)-3.)*.28)
			var x:Vector2=(at+v*radius).round()
			n.draw_line(x,(x+v*(3.+4.*f)).round(),tint(base,f*.8),2. if j%3==0 else 1.)
			point(x,1,tint(hot,f*.7))
		var shape:PackedVector2Array=PackedVector2Array([(at-side*4.).round(),(at+d*5.).round(),(at+side*4.).round(),(at-d*3.).round()])
		n.draw_polyline(shape,tint(base,f*.66),1)
		return
	# Greatsword, axe and scythe have different trajectories and silhouettes.
	# Arc limits exactly match native profile bounds; no warning geometry.
	var span:float=1.8325957 if k==32 else (0.8726646 if k==33 else 2.0943951)
	var palette:Color=Color("#d7dee8") if k==32 else (Color("#cd9473") if k==33 else Color("#8ab891"))
	var tail_span:float=1.10 if k==32 else (.58 if k==33 else 1.28)
	var sweep:float=lerpf(-span*.15,span,clampf(phase*1.7,0.,1.))
	var end:float=sweep
	var start:float=maxf(-span,end-tail_span*(.5+.5*f))
	var rad:float=reach*(.9+.08*phase)
	var pts:PackedVector2Array=PackedVector2Array()
	for j in range(13):
		var a:float=lerpf(start,end,float(j)/12.)
		var r:float=rad-(3.*sin(float(j)*PI/12.) if k==33 else 0.)
		pts.append((p+d.rotated(a)*r).round())
	for j in range(12):
		var t:float=float(j+1)/12.
		var v:Vector2=(pts[j]-p).normalized()
		var u:Vector2=(pts[j+1]-p).normalized()
		var width:float=(4.5 if k==32 else (5.5 if k==33 else 3.2))*sin(t*PI)*f
		var poly:=PackedVector2Array([pts[j],pts[j+1],(pts[j+1]-u*width).round(),(pts[j]-v*width).round()])
		n.draw_colored_polygon(poly,tint(palette,f*(.28+.28*t)))
	n.draw_polyline(pts,tint(palette.lightened(.36),f*.85),1)
	# The scythe hooks its tip back; the axe drops several warm metallic sparks.
	if k==36:
		var tip:Vector2=pts[pts.size()-1]
		var normal:Vector2=(tip-p).normalized()
		var tang:Vector2=normal.orthogonal()
		var hook:=PackedVector2Array([tip,(tip-tang*5.-normal*4.).round(),(tip-tang*8.-normal*8.).round()])
		n.draw_polyline(hook,tint(hot,f*.71),1)
	else:
		for j in range(3 if k==33 else 2):
			var ray:Vector2=d.rotated(end-.12*float(j))
			point((p+ray*(rad+phase*(3.+float(j)*2.))).round(),1,tint(hot,f*.66))

