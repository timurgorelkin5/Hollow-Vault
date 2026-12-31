extends RefCounted
# 0.10: a fresh physical campaign entry is always a new seeded six-biome
# route. The previous ordinary entry is separate from Rush and run records.
# Explicit nonzero seeded replays/QA retain their exact determinism.
const PATH="user://hollow_vault_campaign_start_10.cfg"
var rng=RandomNumberGenerator.new()
var loaded=false
var previous_seed:int=0
var previous_biome:int=-1
func _init():
	rng.randomize()
func _load(persist:bool):
	if loaded:return
	loaded=true
	if not persist:return
	var cfg=ConfigFile.new()
	if cfg.load(PATH)!=OK:return
	previous_seed=int(cfg.get_value("campaign","seed",0))
	var v=int(cfg.get_value("campaign","first_biome",-1))
	previous_biome=v if v>=4 and v<9 else -1
func _save(persist:bool):
	if not persist:return
	var cfg=ConfigFile.new()
	cfg.set_value("campaign","seed",previous_seed)
	cfg.set_value("campaign","first_biome",previous_biome)
	if cfg.save(PATH)!=OK:push_warning("Hollow Vault: campaign start marker was not saved")
func choose(core:Object,requested_seed:int,persist:bool)->int:
	if requested_seed!=0:return requested_seed
	_load(persist)
	if not core.has_method("campaign_order_for_seed"):
		push_error("Hollow Vault: native random campaign API missing")
		return 0
	# A finite pure search, no transient new_run, view, history or save changes.
	for attempt in range(128):
		var candidate=int(rng.randi_range(1,2147483646))
		if candidate==previous_seed:continue
		var order:PackedInt32Array=core.campaign_order_for_seed(candidate)
		if order.size()!=6 or order[0]<4 or order[0]>=9 or order[5]!=9:
			push_error("Hollow Vault: invalid native campaign preview")
			return 0
		if order[0]!=previous_biome:return candidate
	# Deterministic sequential fallback protects against a pathological RNG.
	var initial=maxi(1,previous_seed)
	for i in range(1,2049):
		var candidate=1+posmod(initial+i,2147483646)
		var order:PackedInt32Array=core.campaign_order_for_seed(candidate)
		if order.size()==6 and order[0]>=4 and order[0]<9 and order[5]==9 and order[0]!=previous_biome and candidate!=previous_seed:return candidate
	push_error("Hollow Vault: could not find a different first biome")
	return 0
func begin(core:Object,hero:int,requested_seed:int,persist:bool)->int:
	var chosen=choose(core,requested_seed,persist)
	if chosen==0:return 0
	core.new_run(chosen,hero)
	if requested_seed==0:
		var s:PackedFloat32Array=core.state()
		var order:PackedInt32Array=core.campaign_order_for_seed(chosen)
		if s.size()<9 or order.size()!=6 or int(s[8])!=order[0]:
			push_error("Hollow Vault: seed preview and real native first biome differ")
			return 0
		previous_seed=chosen;previous_biome=int(s[8]);_save(persist)
	return chosen
