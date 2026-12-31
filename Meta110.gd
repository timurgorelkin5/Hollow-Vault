extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## Permanent unlock catalogue, never a saved playable run or a stat modifier.
## Only the actual VaultCore state from an accepted campaign/rush run is observed.
const PATH="user://hollow_vault_meta_110.cfg"
const SCHEMA=1
const ALL_MASK=4095
const WEAPON_COUNT126=Catalog129.COUNT
const KEYS=["campaign_runs","campaign_deaths","campaign_wins","campaign_abandoned","campaign_kills","campaign_rooms","campaign_boss_mask","rush_runs","rush_deaths","rush_wins","rush_abandoned","rush_kills","rush_rooms","rush_boss_mask","seen_weapon_mask","seen_relic_mask","seen_enemy_mask","seen_boss_mask","seen_rescue_mask","seen_elite_mask","seen_mimic","campaign_flawless_boss_mask","rush_flawless_boss_mask","campaign_flawless_rooms","campaign_flawless_bosses","rush_flawless_rooms","rush_flawless_bosses","campaign_rescues","campaign_secret_clears","rush_rescues","rush_secret_clears"]
const METRICS=["bosses","rooms","kills","bosses","rooms","bosses","kills","deaths","rooms","kills","bosses","wins"]
const NEED=[1,25,100,4,10,2,50,3,45,160,6,1]
const ITEM_ID=[17,18,19,20,10,11,12,13,14,15,16,17]
const FALLBACK_NAMES=["Полярная катушка","Глефа зеркала","Гниющий сосуд","Фазовый гарпун","Грозовой иней","Зеркальная искра","Споровый детонатор","Перо рывка","Метроном глубин","Кокон убежища","Последний зубец","Узел равновесия"]
const REQ=["Победить разных хранителей","Зачистить обычные боевые комнаты","Уничтожить противников","Погибнуть в походах","Завершить весь поход"]
var counters:Dictionary={}
var unlock_mask:int=0
var run_active:bool=false
var run_seed:int=0
var run_mode:int=0
var run_hero:int=0
var last_kills:int=0
var run_rooms:Dictionary={}
var run_flawless_rooms:int=0
var run_flawless_bosses:int=0
var run_rescues:int=0
var run_secret_clears:int=0
var notifications:Array[int]=[]
var dirty:bool=false
var save_age:float=0.
var persist:bool=true
var path:String=PATH
var last_save_ok:bool=true
func _init(enable_persist:bool=true,save_path:String=PATH):
	persist=enable_persist;path=save_path
	for key in KEYS:counters[key]=0
	if persist:load_progress()
func _bounded(v:int)->int:return clampi(v,0,1000000000)
func _prefix()->String:return "rush_" if run_mode==1 else "campaign_"
func value(key:String)->int:return int(counters.get(key,0))
func _count_set(mask:int)->int:
	var count=0
	for i in range(10):
		if mask&(1<<i):count+=1
	return count
func active_boss_count117()->int:return _count_set(value("campaign_boss_mask")&1008)
func metric(name:String)->int:
	if name=="bosses":return _count_set(value("campaign_boss_mask"))
	return value("campaign_"+name)
func progress(bit:int)->Dictionary:
	if bit<0 or bit>=NEED.size():return {}
	return {"current":metric(METRICS[bit]),"need":NEED[bit],"metric":METRICS[bit],"unlocked":unlocked(bit),"item_id":ITEM_ID[bit]}
func requirement(bit:int)->String:
	if bit<0 or bit>=NEED.size():return ""
	var n=NEED[bit]
	match METRICS[bit]:
		"bosses":return "Разные хранители: %d"%n
		"rooms":return "Боевые комнаты: %d"%n
		"kills":return "Побеждённые враги: %d"%n
		"deaths":return "Поражения в походах: %d"%n
		"wins":return "Полная победа в походе: %d"%n
	return ""
func unlocked(bit:int)->bool:
	return bit>=0 and bit<12 and (unlock_mask&(1<<bit))!=0
func hero_available(id:int)->bool:return id>=0 and id<5
func weapon_available(id:int)->bool:
	return id>=0 and (id<=16 or (id<=20 and unlocked(id-17)) or (id>=21 and id<WEAPON_COUNT126))
func relic_available(id:int)->bool:
	return id>=0 and (id<=9 or (id<=17 and unlocked(id-10+4)))
func _derive_mask()->int:
	var mask=0
	for bit in range(NEED.size()):
		if metric(METRICS[bit])>=NEED[bit]:mask|=1<<bit
	return mask
func _refresh_mask(notify:bool=true)->bool:
	var new_mask=_derive_mask()
	var fresh=new_mask&~unlock_mask
	unlock_mask=new_mask
	if fresh==0:return false
	dirty=true
	if notify:
		for bit in range(12):
			if fresh&(1<<bit):notifications.append(bit)
	return true
func pop_notification()->int:
	return -1 if notifications.is_empty() else notifications.pop_front()
func _increment(key:String,delta:int=1):
	if delta<=0:return
	var n=_bounded(value(key)+delta)
	if n!=value(key):counters[key]=n;dirty=true
func _boss(biome:int):
	if biome<4 or biome>=10:return
	var key=_prefix()+"boss_mask"
	var n=value(key)|(1<<biome)
	if n!=value(key):counters[key]=n;dirty=true
func _discover(key:String,mask:int):
	if mask<=0:return
	var new_mask=value(key)|mask
	if new_mask!=value(key):counters[key]=new_mask;dirty=true
func discovered_weapon(id:int)->bool:return id>=0 and id<WEAPON_COUNT126 and (value("seen_weapon_mask")&(1<<id))!=0
func discovered_relic(id:int)->bool:return id>=0 and id<18 and (value("seen_relic_mask")&(1<<id))!=0
func discovered_enemy(biome:int,kind:int)->bool:return biome>=0 and biome<10 and kind>=0 and kind<3 and (value("seen_enemy_mask")&(1<<(biome*3+kind)))!=0
func discovered_boss(biome:int)->bool:return biome>=0 and biome<10 and (value("seen_boss_mask")&(1<<biome))!=0
func discovered_rescue(id:int)->bool:return id>=0 and id<16 and (value("seen_rescue_mask")&(1<<id))!=0
func discovered_elite(role:int)->bool:return role>=1 and role<=6 and (value("seen_elite_mask")&(1<<(role-1)))!=0
func discovered_mimic()->bool:return value("seen_mimic")!=0
func mimic_biome()->int:
	for b in range(4,10):
		if value("seen_mimic")&(1<<b):return b
	return -1
func flawless_boss(biome:int)->bool:return biome>=0 and biome<10 and ((value("campaign_flawless_boss_mask")|value("rush_flawless_boss_mask"))&(1<<biome))!=0
func _discover_from_core(core:Object,s:PackedFloat32Array,biome:int):
	for slot in [14,15]:
		var id=int(s[slot])
		if id>=0 and id<WEAPON_COUNT126:_discover("seen_weapon_mask",1<<id)
	_discover("seen_relic_mask",int(s[32])&262143)
	var mimic_at=Vector2.INF
	if core.has_method("mimic_data"):
		var m:PackedFloat32Array=core.mimic_data()
		if m.size()>=4 and m[2]>0.:
			mimic_at=Vector2(m[0],m[1]);_discover("seen_mimic",1<<biome)
	if core.has_method("elite_data"):
		var elites:PackedFloat32Array=core.elite_data()
		for k in range(0,elites.size()-15,16):
			var role=int(elites[k+2])
			if role>=1 and role<=6:_discover("seen_elite_mask",1<<(role-1))
	if core.has_method("actors"):
		var actual:PackedFloat32Array=core.actors()
		for k in range(0,actual.size()-7,8):
			if actual[k+3]<=0.:continue
			if actual[k+5]>0.:_discover("seen_boss_mask",1<<biome)
			elif not mimic_at.is_finite() or Vector2(actual[k],actual[k+1]).distance_squared_to(mimic_at)>.01:
				var kind=int(actual[k+2])
				if kind>=0 and kind<3:_discover("seen_enemy_mask",1<<(biome*3+kind))
func _mask_limit(key:String)->int:
	match key:
		"seen_weapon_mask":return (1<<WEAPON_COUNT126)-1
		"seen_relic_mask":return (1<<18)-1
		"seen_enemy_mask":return (1<<30)-1
		"seen_rescue_mask":return (1<<16)-1
		"seen_elite_mask":return 63
		"seen_mimic":return 1023
		"campaign_boss_mask","rush_boss_mask","seen_boss_mask","campaign_flawless_boss_mask","rush_flawless_boss_mask":return 1023
	return -1
func _decode_config(cfg:ConfigFile)->Dictionary:
	if int(cfg.get_value("meta","schema",0))!=SCHEMA:return {}
	var decoded:Dictionary={}
	for key in KEYS:
		if not cfg.has_section_key("progress",key):return {}
		var v=cfg.get_value("progress",key)
		if not v is int:return {}
		var limit=_mask_limit(key)
		decoded[key]=maxi(0,int(v))&limit if limit>=0 else _bounded(int(v))
	return decoded
func _load_config(which:String)->bool:
	var cfg=ConfigFile.new()
	if cfg.load(which)!=OK:return false
	var decoded=_decode_config(cfg)
	if decoded.is_empty():return false
	counters=decoded
	unlock_mask=_derive_mask()
	return true
func load_progress()->bool:
	if not persist:return false
	if _load_config(path):return true
	# Recover the prior consistent snapshot if an interrupted or damaged
	# write removed the primary. Do not fabricate old-run achievements.
	if _load_config(path+".bak"):
		dirty=true
		return true
	return false
func flush()->bool:
	if not dirty:return true
	if not persist:dirty=false;save_age=0.;return true
	var cfg=ConfigFile.new()
	cfg.set_value("meta","schema",SCHEMA)
	cfg.set_value("meta","mask",unlock_mask)
	for key in KEYS:cfg.set_value("progress",key,value(key))
	var tmp=path+".tmp"
	var bak=path+".bak"
	if cfg.save(tmp)!=OK:
		last_save_ok=false;return false
	# Validate the complete temporary file before rotating a previous good
	# snapshot. No current inventory, location, energy, or stats are saved.
	var probe=ConfigFile.new()
	if probe.load(tmp)!=OK or _decode_config(probe).is_empty():
		last_save_ok=false;return false
	var a=ProjectSettings.globalize_path(path)
	var b=ProjectSettings.globalize_path(bak)
	var t=ProjectSettings.globalize_path(tmp)
	if FileAccess.file_exists(path):
		# Never replace a good backup with a corrupt primary.
		var old=ConfigFile.new()
		if old.load(path)==OK and not _decode_config(old).is_empty():
			if FileAccess.file_exists(bak) and DirAccess.remove_absolute(b)!=OK:
				last_save_ok=false;return false
			if DirAccess.rename_absolute(a,b)!=OK:
				last_save_ok=false;return false
		else:
			if DirAccess.remove_absolute(a)!=OK:
				last_save_ok=false;return false
	if DirAccess.rename_absolute(t,a)!=OK:
		if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):DirAccess.copy_absolute(b,a)
		last_save_ok=false;return false
	dirty=false;save_age=0.;last_save_ok=true
	return true
func prepare_native(core:Object,hero:int)->bool:
	if core==null or not hero_available(hero):return false
	if core.has_method("set_meta_unlocks110"):
		core.set_meta_unlocks110(unlock_mask)
		if core.has_method("meta_unlocks110") and int(core.meta_unlocks110())!=unlock_mask:
			push_error("Permanent unlock mask was not accepted by native core")
			return false
		# This per-run snapshot affects only future random item availability.
	return true
func begin(core:Object,s:PackedFloat32Array)->bool:
	if core==null or s.size()<35 or not core.has_method("seed_number") or not core.has_method("run_mode"):return false
	var h=int(s[24]);var seed=int(core.seed_number());var mode=int(core.run_mode())
	if seed==0 or mode not in [0,1] or not hero_available(h) or s[20]>0. or s[21]>0.:return false
	if run_active:abandon()
	run_seed=seed;run_mode=mode;run_hero=h;run_active=true
	last_kills=maxi(0,int(s[22]));run_rooms.clear();run_flawless_rooms=0;run_flawless_bosses=0;run_rescues=0;run_secret_clears=0
	_increment(_prefix()+"runs")
	_refresh_mask()
	flush()
	return true
func observe(core:Object,s:PackedFloat32Array,dt:float=0.)->bool:
	if not run_active or core==null or s.size()<35 or not core.has_method("seed_number") or not core.has_method("run_mode"):return false
	if int(core.seed_number())!=run_seed or int(core.run_mode())!=run_mode or int(s[24])!=run_hero:return false
	var prefix=_prefix()
	var k=maxi(0,int(s[22]))
	if k>last_kills:_increment(prefix+"kills",k-last_kills);last_kills=k
	var floor_id=clampi(int(s[7]),0,9)
	var biome=clampi(int(s[8]),0,9)
	var side=0
	if core.has_method("secret_floor_data"):
		var branch=core.secret_floor_data()
		if branch.size()>0 and branch[0]==1:side=1
	_discover_from_core(core,s,biome)
	if core.has_method("world_resource_data"):
		var world=core.world_resource_data()
		if world.size()>=8:
			_discover("seen_rescue_mask",int(world[4])&31)
			if int(world[5])>run_rescues:
				_increment(prefix+"rescues",int(world[5])-run_rescues);run_rescues=int(world[5])
			if int(world[6])>run_secret_clears:
				_increment(prefix+"secret_clears",int(world[6])-run_secret_clears);run_secret_clears=int(world[6])
	if core.has_method("flawless_data"):
		var f:PackedInt32Array=core.flawless_data()
		if f.size()>=5:
			var exact_rooms=maxi(0,f[1]);var exact_boss_mask=f[2]&1023
			if exact_rooms>run_flawless_rooms:
				_increment(prefix+"flawless_rooms",exact_rooms-run_flawless_rooms);run_flawless_rooms=exact_rooms
			var boss_count=_count_set(exact_boss_mask)
			if boss_count>run_flawless_bosses:
				_increment(prefix+"flawless_bosses",boss_count-run_flawless_bosses);run_flawless_bosses=boss_count
			_discover(prefix+"flawless_boss_mask",exact_boss_mask)
	if core.has_method("map_data"):
		var rows:PackedInt32Array=core.map_data()
		for j in range(0,rows.size()-4,5):
			var kind=int(rows[j+1])
			if rows[j+3]==0 or rows[j+4]==0:continue
			if kind==4 and side==0:_boss(biome)
			elif kind==1:
				var key=Vector3i(floor_id,rows[j],side)
				if not run_rooms.has(key):
					run_rooms[key]=true;_increment(prefix+"rooms")
	# Native completed floor counter and its actual route also recover the
	# previous boss if a zero-dt portal interaction moved to the next floor.
	if core.has_method("run_order_data"):
		var order:PackedInt32Array=core.run_order_data()
		var completed=clampi(int(s[23]),0,order.size())
		for i in range(completed):_boss(order[i])
	var ended=s[20]>0. or s[21]>0.
	if ended:
		_increment(prefix+("deaths" if s[20]>0. else "wins"))
		run_active=false
		run_rooms.clear()
	var fresh=_refresh_mask()
	save_age+=clampf(dt,0.,.1)
	# Unlock/terminal are synchronous for durability. Frequent kills/rooms
	# batch within 2s or at a native opened door, avoiding disk I/O every hit.
	if fresh or ended or (dirty and (save_age>=2. or s[13]>0.)):flush()
	return fresh
func abandon():
	if not run_active:return
	_increment(_prefix()+"abandoned")
	run_active=false;run_rooms.clear()
	_refresh_mask();flush()






