extends RefCounted
# Presentation reads this native schema; no gameplay or random selection here.
const CAMPAIGN:int=0
const RUSH:int=1
const PREP:int=0
const ARENA:int=1
const CLEARED:int=2
const FINISHED:int=3
const DEAD:int=4
const HEADER_LEN:int=12
const CHEST_STRIDE:int=5
# Keep native offer validation in lockstep with the shared catalog.
const WEAPON_COUNT126:int=preload("res://WeaponCatalog129.gd").COUNT
const MODE_NAME:String="Битвы с боссами"

static func available(core)->bool:
	return core!=null and core.has_method("run_mode") and core.has_method("boss_rush_data") and core.has_method("boss_rush_chest_data") and core.has_method("new_boss_rush") and core.has_method("new_boss_rush_after_death") and core.has_method("choose_rush_weapon")

static func read(core)->PackedInt32Array:
	if core==null or not core.has_method("run_mode") or int(core.run_mode())!=RUSH:return PackedInt32Array()
	if not core.has_method("boss_rush_data"):return PackedInt32Array()
	var raw:PackedInt32Array=core.boss_rush_data()
	if raw.size()<HEADER_LEN or raw[0]!=RUSH or raw[2]!=6 or raw[1]<0 or raw[1]>=raw[2] or raw[3]<PREP or raw[3]>DEAD or raw[5]<4 or raw[5]>9:return PackedInt32Array()
	return raw

static func chests(core)->PackedFloat32Array:
	var raw_state=read(core)
	if raw_state.is_empty() or raw_state[3]!=PREP or not core.has_method("boss_rush_chest_data"):return PackedFloat32Array()
	var raw:PackedFloat32Array=core.boss_rush_chest_data()
	if raw.size()!=CHEST_STRIDE*3:return PackedFloat32Array()
	for i in range(0,raw.size(),CHEST_STRIDE):
		for j in range(CHEST_STRIDE):
			if not is_finite(raw[i+j]):return PackedFloat32Array()
		if raw[i+2]<0 or raw[i+2]>=WEAPON_COUNT126 or raw[i+3]<0 or raw[i+3]>3 or raw[i+4]<0 or raw[i+4]>2:return PackedFloat32Array()
	return raw

static func defeated(d:PackedInt32Array)->int:
	if d.size()<HEADER_LEN:return 0
	if d[3]==FINISHED:return d[2]
	return mini(d[2],d[1]+(1 if d[3]==CLEARED else 0))

static func new_seed(old_seed:int)->int:
	var mix=int(Time.get_unix_time_from_system()*1000.0)+Time.get_ticks_usec()+old_seed*131
	var result=posmod(mix,2147483646)+1
	if result==old_seed:result=posmod(result+7321,2147483646)+1
	return result

static func campaign_economy_available(core)->bool:
	return core!=null and core.has_method("run_mode") and int(core.run_mode())==CAMPAIGN and core.has_method("campaign_chest_data") and core.has_method("campaign_shop_data")

static func campaign_chest(core)->PackedFloat32Array:
	if not campaign_economy_available(core):return PackedFloat32Array()
	var raw:PackedFloat32Array=core.campaign_chest_data()
	if raw.size()!=5:return PackedFloat32Array()
	for v in raw:
		if not is_finite(v):return PackedFloat32Array()
	if raw[2]<0 or raw[2]>=WEAPON_COUNT126 or raw[3]<0 or raw[3]>3 or raw[4]<0 or raw[4]>2:return PackedFloat32Array()
	return raw

static func campaign_shop(core)->PackedFloat32Array:
	if not campaign_economy_available(core):return PackedFloat32Array()
	var raw:PackedFloat32Array=core.campaign_shop_data()
	if raw.size()!=21:return PackedFloat32Array()
	for i in range(0,raw.size(),7):
		for j in range(7):
			if not is_finite(raw[i+j]):return PackedFloat32Array()
		var type=int(raw[i+2])
		if type<0 or type>6 or raw[i+5]<0 or raw[i+6]<0 or raw[i+6]>1:return PackedFloat32Array()
		if type==0 and (raw[i+3]<0 or raw[i+3]>=WEAPON_COUNT126 or raw[i+4]<0 or raw[i+4]>3):return PackedFloat32Array()
	return raw

static func campaign_reward(core)->PackedFloat32Array:
	if not campaign_economy_available(core) or not core.has_method("campaign_reward_data"):return PackedFloat32Array()
	var raw:PackedFloat32Array=core.campaign_reward_data()
	if raw.size()!=6:return PackedFloat32Array()
	for v in raw:
		if not is_finite(v):return PackedFloat32Array()
	if raw[2]<0 or raw[2]>2 or raw[3]<0 or raw[4]<0 or raw[5]<0 or raw[5]>1:return PackedFloat32Array()
	return raw
