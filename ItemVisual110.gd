extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## Pixel-exact event visuals. Never modifies core physics or introduces a
## warning, hit, reward, projectile or sound without an authoritative event.
const PROJ_KEYS=["p17","p18","p19","p20"]
const COMMON=["hit","hit_armor","hit_critical","hit_player","wood","metal","chest","muzzle","muzzle_magic","muzzle_heavy"]
const COLS=[Color("#62c4d9"),Color("#acc7d3"),Color("#a6cb4a"),Color("#6ebab8")]
const GATES=[Vector2(320,56),Vector2(610,188),Vector2(320,331),Vector2(30,188)]
var n:Node2D
var tex:Dictionary={}
var failed:Dictionary={}
var effects:Array=[]
var crate_types:Dictionary={}
var shot_visuals=PackedInt32Array()
var previous_chest=PackedFloat32Array()
var previous_links:int=-1
var previous_event:int=-1
var previous_core_fx:Dictionary={}
var previous_reload:float=0.
var muzzle_age:float=10.
var muzzle_weapon:int=-1
var biome:int=-1
var draws:Dictionary={}
func _init(canvas:Node2D):
	n=canvas
func _key(k:String)->String:return k
func _dims(k:String)->Vector2i:
	if k.begins_with("bossdeath_b") or k.begins_with("wall_b"):return Vector2i(64,64)
	if k.begins_with("death_b") or k.begins_with("stone_b") or k in ["wood","metal","chest"]:return Vector2i(48,48)
	if k.begins_with("muzzle"):return Vector2i(32,24)
	return Vector2i(32,32)
func _load(k:String,path:String,expected:Vector2i)->Texture2D:
	if tex.has(k):return tex[k]
	if failed.has(k):return null
	var t:Texture2D=load(path) if ResourceLoader.exists(path) else null
	if t==null or Vector2i(t.get_size())!=expected:failed[k]=true;return null
	tex[k]=t;return t
func supply(k:String,t:Texture2D):
	if t!=null:tex[k]=t;failed.erase(k)
func _bank(key:String)->Texture2D:
	var cell=_dims(key)
	return _load("b:"+key,"res://Artwork/Feedback110/feedback_"+key+".png",Vector2i(cell.x*12,cell.y))
func _directed(key:String,projectile:bool)->Texture2D:
	var cell=32 if projectile else 64
	return _load("d:"+key,"res://Artwork/"+("WeaponFX110/" if projectile else "Feedback110/")+"angled_"+key+".png",Vector2i(cell*(8 if projectile else 12),cell*16))
func _note(k:String):draws[k]=int(draws.get(k,0))+1
func prepare(b:int):
	if b==biome:return
	biome=clampi(b,0,9)
	for key in COMMON:_bank(key)
	for base in ["death","bossdeath","stone","wall","dust"]:_bank(base+"_b"+str(biome))
	for key in PROJ_KEYS:_directed(key,true)
	_directed("p20charge",true)
	for key in ["muzzle","muzzle_magic","muzzle_heavy"]:_directed(key,false)
func clear_room():
	effects.clear();crate_types.clear();previous_chest.clear();previous_links=-1;previous_event=-1;previous_core_fx.clear();muzzle_age=10.;muzzle_weapon=-1
func reset():
	clear_room();shot_visuals=PackedInt32Array();previous_reload=0.;draws.clear();biome=-1
func tick(dt:float):
	var d=clampf(dt,0.,.05);muzzle_age+=d
	for i in range(effects.size()-1,-1,-1):
		effects[i]["age"]+=d
		if effects[i]["age"]>=effects[i]["total"]:effects.remove_at(i)
func spawn(key:String,p:Vector2,seconds:float)->bool:
	if _bank(key)==null:return false
	if effects.size()>=96:effects.pop_front()
	effects.append({"key":key,"p":p.round(),"age":0.,"total":maxf(.09,seconds)})
	return true
func launch(weapon:int):
	muzzle_age=0.;muzzle_weapon=weapon
func _sample(age:float,total:float,frames:int)->int:
	# All visible animation changes at 12Hz. Short physical packets sample
	# the corresponding authored sequence without extending the native event.
	var sampled=floorf(maxf(age,0.)*12.+.00001)/12.
	return clampi(floori(sampled/maxf(.0833,total)*frames),0,frames-1)
func _sprite(key:String,p:Vector2,f:int,col:Color=Color.WHITE)->bool:
	var t=_bank(key)
	if t==null:return false
	var cell=Vector2(_dims(key));var anchor=cell*.5
	if key=="chest":anchor.y+=1.
	n.draw_texture_rect_region(t,Rect2(p.round()-anchor,cell),Rect2(f*cell.x,0,cell.x,cell.y),col,false,true)
	_note(key);return true
func draw_feedback():
	for f in effects:
		var age:float=f["age"];var total:float=f["total"]
		_sprite(f["key"],f["p"],_sample(age,total,12),Color(1,1,1,clampf((total-age)/.10,0.,1.)))
func _angle(v:Vector2)->int:return posmod(roundi(v.angle()/TAU*16.),16) if v.length_squared()>.001 else 0
func draw_projectile(id:int,variant:int,p:Vector2,v:Vector2,clock:float)->bool:
	if id<17 or id>20:return false
	var key="p20charge" if id==20 and variant==91 else PROJ_KEYS[id-17]
	var t=_directed(key,true)
	if t==null:return false
	var f=posmod(floori(maxf(0.,clock)*12.),8);var a=_angle(v)
	n.draw_texture_rect_region(t,Rect2(p.round()-Vector2(16,16),Vector2(32,32)),Rect2(f*32,a*32,32,32),Color.WHITE,false,true)
	_note("projectile:"+key)
	return true
func projectile_at(index:int,kind:int,p:Vector2,v:Vector2,clock:float)->bool:
	var id=kind;var variant=0
	if index*2+1<shot_visuals.size():
		id=int(shot_visuals[index*2]);variant=int(shot_visuals[index*2+1])
	return draw_projectile(id,variant,p,v,clock)
func draw_muzzle(p:Vector2,dir:Vector2,weapon:int)->bool:
	if muzzle_weapon!=weapon or muzzle_age>=.19 or weapon in [0,3,4,13,16,18,21,22,23,24,25,26]:return false
	if weapon in Catalog129.NO_MUZZLE:return true
	var key="muzzle_heavy" if weapon in [2,6,7,9,19,20] or weapon in Catalog129.HEAVY_NEW else ("muzzle_magic" if Catalog129.magic_projectile(weapon) else "muzzle")
	var t=_directed(key,false)
	if t==null:return false
	var f=_sample(muzzle_age,.19,12);var a=_angle(dir)
	n.draw_texture_rect_region(t,Rect2(p.round()-Vector2(32,32),Vector2(64,64)),Rect2(f*64,a*64,64,64),Color(1,1,1,clampf((.19-muzzle_age)/.08,0.,1.)),false,true)
	_note(key);return true
func muzzle_active()->bool:return muzzle_age<.19 and muzzle_weapon>=0
func draw_core_packet(k:int,p:Vector2,life:float,total:float,b:int)->bool:
	if life<=0.:return false
	var key=""
	match k:
		0:key="hit"
		1:key="hit_critical"
		6:key=_crate_material(p,b)
		_:return false
	return _sprite(key,p,_sample(total-life,total,12),Color(1,1,1,clampf(life/.09,0.,1.)))
func _crate_material(p:Vector2,b:int)->String:
	var kind=int(crate_types.get(Vector2i(p.round()),1))
	return "wood" if kind==0 else ("metal" if kind==2 else "stone_b%d"%clampi(b,0,9))
func _pickup123(k:int,p:Vector2,clock:float)->bool:
	if k<0 or k>2:return false
	var key=["coin","mana","heart"][k]
	var t=_load("pickup123:"+key,"res://Artwork/Pickup123/"+key+".png",Vector2i(384,32))
	if t==null:return false
	# Native 12Hz authored cels; core packet position is authoritative (including magnet).
	# The body and its fixed floor shadow were painted separately inside each cel.
	var frame=posmod(floori(maxf(0.,clock)*12.)+k*3,12)
	n.draw_texture_rect_region(t,Rect2(p.round()-Vector2(16,25),Vector2(32,32)),Rect2(frame*32,0,32,32),Color.WHITE,false,true)
	_note("pickup123:"+key)
	return true
func draw_drop(k:int,p:Vector2,clock:float)->bool:
	if _pickup123(k,p,clock):return true
	if k!=5:return false
	var q=(p+Vector2(0,roundf(sin(clock*4.4+p.x)*1.4))).round()
	n.draw_rect(Rect2(p.round()+Vector2(-5,3),Vector2(10,2)),Color(0,0,0,.4))
	n.draw_rect(Rect2(q-Vector2(6,5),Vector2(12,10)),Color("#342a25"))
	n.draw_rect(Rect2(q-Vector2(5,4),Vector2(10,8)),Color("#876d42"))
	for j in [-3,0,3]:
		n.draw_rect(Rect2(q+Vector2(j-1,-3),Vector2(2,5)),Color("#e2af55"))
		n.draw_rect(Rect2(q+Vector2(j-1,-4),Vector2(2,1)),Color("#f8e3a8"))
	_note("drop%d"%k);return true
func foot_sound(b:int)->String:
	return "step_mud" if b in [1,4,7,8] else ("step_sand" if b in [5,9] else "step_stone")
func observe(core:Object,s:PackedFloat32Array,dt:float)->Array:
	var audio=[]
	if core==null or s.size()<35:return audio
	prepare(int(s[8]))
	if core.has_method("shot_visuals110"):shot_visuals=core.shot_visuals110()
	else:shot_visuals=PackedInt32Array()
	if core.has_method("crate_data"):
		var crates:PackedFloat32Array=core.crate_data()
		for j in range(0,crates.size()-5,6):crate_types[Vector2i(Vector2(crates[j],crates[j+1]).round())]=int(crates[j+4])
	if core.has_method("combat_fx_data"):
		var packets:PackedFloat32Array=core.combat_fx_data()
		var cur:Dictionary={}
		for j in range(0,packets.size()-7,8):
			if int(packets[j+4])!=6 or packets[j+5]<=0.:continue
			var p=Vector2(packets[j],packets[j+1]);var key=str(Vector2i(p.round()))
			cur[key]=packets[j+5]
			if not previous_core_fx.has(key) or packets[j+5]>float(previous_core_fx[key])+.03:
				var material=_crate_material(p,int(s[8]))
				audio.append("shatter_wood" if material=="wood" else ("shatter_metal" if material=="metal" else "shatter_stone"))
		previous_core_fx=cur
	if core.has_method("chest_lock_data"):
		var chest:PackedFloat32Array=core.chest_lock_data()
		var corpse1210:bool=core.has_method("mimic_corpse1210") and core.mimic_corpse1210().size()==6
		if not corpse1210 and chest.size()>=6 and previous_chest.size()>=6 and int(chest[4])!=int(previous_chest[4]) and int(chest[4]) in [2,3]:
			if int(previous_chest[4])==0 or int(previous_chest[4])==1:
				if spawn("chest",Vector2(chest[0],chest[1]),.6):audio.append("chest_unlock")
		previous_chest=chest
	if core.has_method("loot_data"):
		var loot:PackedInt32Array=core.loot_data()
		if loot.size()>9:
			var event=int(loot[9])
			if event==5 and event!=previous_event and previous_links>=0:
				var opened=int(s[12])&~previous_links
				for i in range(4):
					if opened&(1<<i):
						spawn("wall_b%d"%int(s[8]),GATES[i],.8);audio.append("shatter_stone")
			previous_event=event
	previous_links=int(s[12])
	if s[31]>.01 and previous_reload<=.001:audio.append("reload")
	previous_reload=s[31]
	return audio


