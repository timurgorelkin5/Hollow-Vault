extends RefCounted
## Pure display of the authoritative frozen source/destination room snapshots.
## No core step, damage, enemy AI or projectile/attack FX. Each enemy uses the
## existing independently authored idle atlas in the correct direction.
const Art119=preload("res://Art.gd")
const Enemy119=preload("res://EnemyDirections112.gd")
const Cover119=preload("res://ObstacleArt112.gd")
const Theme119=preload("res://UITheme101.gd")
const Yog119=preload("res://YogLiving118.gd")
# Independent preview-only host: live Yog renderer clock/cache/state untouched.
class OrbitHost119:
	var node:Node2D
	var t:float=0.
var g:Node2D
var miniboss_preview1214=preload("res://MinibossVisual1214.gd").new()
var idle_enemy:RefCounted
var cover:RefCounted
var yog_preview=Yog119.new()
var yog_host=OrbitHost119.new()
var packets:Array[Dictionary]=[{},{}]
var origins:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var boss_tex:Dictionary={}
var draw_trace:Array=[]
func _init(host:Node2D):
	g=host
	idle_enemy=Enemy119.new()
	cover=Cover119.new(g)
	yog_host.node=g
func set_rooms(src:Dictionary,dst:Dictionary,a:Vector2,b:Vector2):
	packets=[src,dst]
	origins=[a,b]
	idle_enemy.reset()
	draw_trace.clear()
func clear():
	packets=[{},{}]
	origins=[Vector2.ZERO,Vector2.ZERO]
	idle_enemy.reset()
	draw_trace.clear()
func _dir(v:Vector2)->int:
	return 2 if v.length_squared()<.001 else posmod(roundi(v.angle()/TAU*8.),8)
func _p(data:PackedFloat32Array,i:int,o:Vector2)->Vector2:
	return (Vector2(data[i],data[i+1])+o).round()
func _draw_boss(a:PackedFloat32Array,i:int,b:int,o:Vector2,arrival:Vector2,time:float):
	if g.fx==null or g.fx.boss06==null:return
	var renderer=g.fx.boss06
	var ph:int=2 if a[i+3]<=a[i+4]*.5 else 1
	var local=Vector2(a[i],a[i+1])
	var direction=_dir(arrival-local)
	var path:String=renderer.path101(b,ph,direction,direction in [3,4,5])
	var m:Array=renderer.spec10(b,ph)
	if m.size()<7:return
	var fw:int=int(m[0]);var fh:int=int(m[1])
	var tex:Texture2D=boss_tex.get(path,null)
	if tex==null:
		if ResourceLoader.exists(path):tex=load(path)
		if tex!=null:boss_tex[path]=tex
	if tex==null or tex.get_size()!=Vector2(fw*8,fh*6):return
	var p=(local+o).round()
	var foot=roundf(p.y+float(m[3])*.45);var radius=roundi(float(m[2])*.27)
	for dy in range(-3,4):
		var rw=roundi(radius*sqrt(maxf(0.,1.-pow(float(dy)/4.,2))))
		g.draw_rect(Rect2(p.x-rw,foot+dy,rw*2+1,1),Color(0,0,0,.19))
	var clock=posmod(floori(time*12.),48)
	var frame=40+clock-36 if clock>=36 and clock<44 else posmod(clock,8)
	var src=Rect2((frame%8)*fw,floori(float(frame)/8.)*fh,fw,fh)
	if b==6:
		yog_host.t=time
		yog_preview._eyes(yog_host,p,ph,direction,false)
	g.draw_texture_rect_region(tex,Rect2((p-Vector2(m[5],m[6])).round(),Vector2(fw,fh)),src,Color(1.09,1.09,1.09),false,true)
	if b==6:yog_preview._eyes(yog_host,p,ph,direction,true)
	draw_trace.append({"kind":"boss","position":p,"local":local,"frame":frame,"direction":direction,"orbit_count":yog_preview._eye_count(ph) if b==6 else 0,"orbit_frame":yog_preview._orbit_clock(yog_host) if b==6 else -1})
func _draw_actors(d:Dictionary,b:int,o:Vector2,arrival:Vector2,time:float,which:int):
	var a:PackedFloat32Array=d.get("actors",PackedFloat32Array())
	var ids:PackedInt32Array=d.get("identities",PackedInt32Array())
	var mimic:PackedFloat32Array=d.get("mimic",PackedFloat32Array())
	var champion:PackedFloat32Array=d.get("champion",PackedFloat32Array())
	var order:Array[int]=[]
	for i in range(0,a.size()-7,8):
		if a[i+3]>0.:order.append(i)
	order.sort_custom(func(i,j):
		if a[i+5]!=a[j+5]:return a[i+5]>a[j+5]
		return a[i+1]<a[j+1] if a[i+1]!=a[j+1] else i<j)
	for i in order:
		var local=Vector2(a[i],a[i+1]);var p=(local+o).round()
		if a[i+5]>0.:
			_draw_boss(a,i,b,o,arrival,time)
			continue
		var mi126:int=floori(float(i)/8.)
		var raw_kind1214=int(a[i+2])
		if miniboss_preview1214.is_kind(raw_kind1214):
			var mini_id1214:int=ids[mi126] if mi126<ids.size() else mi126
			var heading1214=arrival-local
			if miniboss_preview1214.draw_preview1214(g,p,b,raw_kind1214,mini_id1214,heading1214,time):
				var tr1214:Dictionary=miniboss_preview1214.trace[mini_id1214]
				draw_trace.append({"kind":"miniboss","position":p,"local":local,"direction":tr1214.dir,"frame":tr1214.frame,"id":mini_id1214})
			continue
		if mimic.size()==6 and mi126<ids.size() and ids[mi126]==int(mimic[5]) and g.world_ui110!=null:
			var chest126:PackedFloat32Array=d.get("campaign_chest",PackedFloat32Array())
			var rank126:int=clampi(int(chest126[3]),0,3) if chest126.size()>=5 else 1
			var dir126:int=_dir(arrival-local)
			if not g.world_ui110.mimic126.draw_preview(rank126,dir126,p,time):
				g.world_ui110._sprite("mimic_"+str(b),p,Vector2(64,64),posmod(floori(time*12.),12))
			draw_trace.append({"kind":"mimic","position":p,"local":local,"direction":dir126})
			continue
		var idx=floori(float(i)/8.)
		var id:int=ids[idx] if idx<ids.size() else idx
		var key=idx+which*1000
		var frame=posmod(floori(time*7.+id*.371),12)
		var heading=_dir(arrival-local)
		var actual_kind=clampi(int(a[i+2]),0,2)
		idle_enemy.poses[key]={"row":0,"cel":frame,"dir":heading,"moving":false,"flash":0.}
		if idle_enemy.draw(g,p,b,actual_kind,key,time,{},0.):
			draw_trace.append({"kind":"enemy","position":p,"local":local,"frame":frame,"direction":heading,"id":id})
		if champion.size()>=7 and local.distance_squared_to(Vector2(champion[0],champion[1]))<.01 and absf(a[i+4]-champion[4])<.02:
			var q=p+Vector2(0,-29);g.draw_rect(Rect2(q.x-3,q.y-2,6,3),Color("#8d704f"));g.draw_rect(Rect2(q.x-3,q.y-4,1,3),Color("#efba78"));g.draw_rect(Rect2(q.x+2,q.y-4,1,3),Color("#efba78"))
func _draw_crates(d:Dictionary,b:int,o:Vector2):
	var raw:PackedFloat32Array=d.get("crates",PackedFloat32Array())
	var flipped:PackedFloat32Array=d.get("covers",PackedFloat32Array())
	for i in range(0,raw.size()-5,6):
		var p=_p(raw,i,o);var status=0;var id=int(raw[i+5])
		for j in range(0,flipped.size()-6,7):
			if int(flipped[j+2])==id:status=int(flipped[j+3]);break
		var hp=clampf(raw[i+2]/maxf(.1,raw[i+3]),0.,1.)
		cover.draw_cover(b,p,int(raw[i+4]),status,hp,id)
		draw_trace.append({"kind":"crate","position":p,"local":Vector2(raw[i],raw[i+1]),"id":id,"status":status})
func _portal(p:Vector2,b:int,time:float,secret:bool=false):
	var c=Color("#b79cce") if secret else Art119.LIGHT[b]
	g.art.glow(p,c,.4 if secret else 1.2,28 if secret else 45)
	g.draw_arc(p,16.+(0. if secret else sin(time*3)*2.),0.,TAU,32,c,1 if secret else 2)
	g.draw_arc(p,21. if secret else 23.,time*.6 if secret else 0.,time*.6+TAU*.83 if secret else TAU,32,c.darkened(.2),1)
func _chest(p:Vector2,b:int,rarity:int,status:int,_id:int=-1,claimed:bool=false):
	if g.ui03==null:return
	g.ui03._chest_sprite09(p,rarity,status,b,claimed)
	# Closed chest rewards are never rendered by corridor snapshots.
	draw_trace.append({"kind":"chest","position":p,"status":status})
func _draw_loot(d:Dictionary,s:PackedFloat32Array,b:int,k:int,o:Vector2,time:float):
	if g.ui03==null:return
	var center=(Vector2(320,188)+o).round()
	var risk:PackedFloat32Array=d.get("risk",PackedFloat32Array())
	var world:PackedFloat32Array=d.get("world",PackedFloat32Array())
	var sec:PackedFloat32Array=d.get("secret_floor",PackedFloat32Array())
	var locked:PackedFloat32Array=d.get("chest_lock",PackedFloat32Array())
	if sec.size()>=7 and (sec[0]<=0. or int(s[9])==14):_portal(_p(sec,3,o),b,time,true)
	if risk.size()>=14:
		if int(risk[1])!=1 and g.world_ui110!=null:
			g.world_ui110._sprite("ritual_"+str(b),_p(risk,2,o),Vector2(64,64),k-8)
		return
	if world.size()>=8 and g.world_ui110!=null:
		var p=_p(world,2,o);var phase=int(world[1])
		if k==11:g.world_ui110._sprite("ritual_"+str(b),p,Vector2(64,64),3)
		elif k==12 and phase<3:
			g.world_ui110._sprite("rescue_"+str(clampi(int(world[4]),0,4)),p,Vector2(32,40))
			if phase<2:
				var cage=Rect2(p-Vector2(21,27),Vector2(42,49))
				g.draw_rect(cage,Color("#292b32"),false,2);g.draw_rect(cage.grow(-2),Theme119.GOLD.darkened(.38),false,1)
				for x in range(-18,20,7):g.draw_line(p+Vector2(x,-24),p+Vector2(x,20),Color("#817a78"),1)
		elif k==13 and s[13]>0.:_portal(p,b,time,true)
		return
	if locked.size()>=6 and int(locked[4])==1:return
	var corpse1210:PackedFloat32Array=d.get("mimic_corpse1210",PackedFloat32Array())
	if corpse1210.size()==6 and g.world_ui110!=null:
		var p1210:=_p(corpse1210,1,o)
		var rank1210:int=clampi(int(corpse1210[3]),0,3)
		var dir1210:int=posmod(int(corpse1210[4]),8)
		if g.world_ui110.mimic126.draw_corpse_preview1210(rank1210,dir1210,p1210):
			draw_trace.append({"kind":"mimic_corpse","local":Vector2(corpse1210[1],corpse1210[2]),"position":p1210,"id":int(corpse1210[0]),"direction":dir1210,"rank":rank1210,"frame":11,"claimed":corpse1210[5]>0.})
		if corpse1210[5]<=0.:
			var cw1210:PackedFloat32Array=d.get("campaign_chest",PackedFloat32Array())
			var rw1210:PackedFloat32Array=d.get("campaign_reward",PackedFloat32Array())
			if cw1210.size()==5 and cw1210[4]==0. and int(cw1210[2])>=0 and int(cw1210[2])<g.WEAPONS.size():
				g.art.weapon_at(p1210+Vector2(-9,-32),Vector2.RIGHT,int(cw1210[2]))
			elif rw1210.size()==6 and rw1210[5]==0.:
				var typ1210:int=int(rw1210[2])
				if typ1210==0:
					g.draw_circle(p1210-Vector2(0,30),4,Color("#d2ab5d"));g.draw_circle(p1210-Vector2(0,30),2,Color("#956a3d"))
				else:g.ui03._shop_icon09(p1210-Vector2(0,30),1 if typ1210==1 else 3,-1,0)
		return
	var rush:PackedFloat32Array=d.get("rush_chests",PackedFloat32Array())
	if rush.size()==15:
		for i in range(0,15,5):_chest(_p(rush,i,o),b,int(rush[i+3]),int(rush[i+4]),int(rush[i+2]))
		return
	var shop:PackedFloat32Array=d.get("campaign_shop",PackedFloat32Array())
	if shop.size()==21:
		for i in range(0,21,7):
			var p=_p(shop,i,o);var status=int(shop[i+6])
			g.ui03._shop_stand09(p,b,status)
			if status==0:g.ui03._shop_icon09(p-Vector2(0,18),int(shop[i+2]),int(shop[i+3]),int(shop[i+4]))
			draw_trace.append({"kind":"shop","position":p,"status":status})
		return
	var chest:PackedFloat32Array=d.get("campaign_chest",PackedFloat32Array())
	if chest.size()==5:
		var status=int(chest[4])
		var id=int(chest[2]) if status==0 else -1
		_chest(_p(chest,0,o),b,int(chest[3]),status,id,status==1)
		return
	var reward:PackedFloat32Array=d.get("campaign_reward",PackedFloat32Array())
	if reward.size()==6:
		var p=_p(reward,0,o);var typ=int(reward[2]);var status=int(reward[5])
		_chest(p,b,mini(typ+1,3),status,-1,status==1)
		if status==0:
			if typ==0:
				g.draw_circle(p-Vector2(0,17),4,Color("#d2ab5d"));g.draw_circle(p-Vector2(0,17),2,Color("#956a3d"))
			else:g.ui03._shop_icon09(p-Vector2(0,17),1 if typ==1 else 3,-1,0)
		return
	if k==4:
		if s[13]>0.:
			if b in [4,5,6,7,8,9]:
				if g.boss_portal126!=null and g.boss_portal126.draw_preview(g,s,o,time):draw_trace.append({"kind":"boss_portal","position":center,"biome":b})
			else:_portal(center,b,time)
		return
	# Ordinary safe starting rooms have no phantom offers. Only actual hidden
	# room rewards use the existing native loot stands.
	if k!=6:return
	var ld:PackedInt32Array=d.get("loot",PackedInt32Array())
	if ld.size()<10:return
	var spent=int(ld[7]);var all_used=s[25]>0.
	for i in range(3):
		var q=center+Vector2((i-1)*105,0);var id=int(ld[1+2*i]);var rr=clampi(int(ld[2+2*i]),0,3)
		var used=all_used or bool(spent&(1<<i))
		var cc=Color("#46535a") if used else (g.RARITY_COLORS[rr] if id>=0 else Color("#dcbb77"))
		g.art.block(q-Vector2(17,7),Vector2(34,14),Art119.WALLS[b].lightened(.28));g.draw_rect(Rect2(q-Vector2(15,9),Vector2(30,2)),cc)
		if not used:g.art.glow(q-Vector2(0,4),cc,.32,19)
		if id>=0 and id<g.WEAPONS.size():g.art.weapon_at(q-Vector2(9,8),Vector2.RIGHT,id)
		else:g.draw_arc(q-Vector2(0,8),6,0,TAU,4,cc,2);g.draw_circle(q-Vector2(0,8),2,cc)
func _draw_secrets(d:Dictionary,b:int,o:Vector2,time:float):
	var sd:PackedInt32Array=d.get("secret",PackedInt32Array())
	if sd.is_empty():return
	for i in range(4):
		if int(sd[0])&(1<<i)==0:continue
		var p=[Vector2(320,56),Vector2(592,188),Vector2(320,320),Vector2(48,188)][i]+o
		var c=Color("#b2a689");var pts=PackedVector2Array([p+Vector2(-5,-7),p+Vector2(1,-2),p+Vector2(-3,4),p+Vector2(5,8)])
		g.draw_polyline(pts,c.darkened(.65),3);g.draw_polyline(pts,c,1);g.art.glow(p,Color("#d6bd89"),.23+sin(time*3)*.10,15)
func draw(time:float):
	draw_trace.clear()
	idle_enemy.poses.clear()
	for which in range(2):
		var d=packets[which]
		var s:PackedFloat32Array=d.get("state",PackedFloat32Array())
		if s.size()<26:continue
		var b=clampi(int(s[8]),0,9);var k=int(s[10]);var o=origins[which]
		# Real room ambient torches are still visible during the safe crossing.
		for p in [Vector2(88,61),Vector2(239,61),Vector2(401,61),Vector2(552,61),Vector2(65,298),Vector2(575,298)]:
			g.art.torch(p+o,b,time)
		_draw_secrets(d,b,o,time)
		_draw_loot(d,s,b,k,o,time)
		_draw_crates(d,b,o)
		var drops:PackedFloat32Array=d.get("drops",PackedFloat32Array()).duplicate()
		for i in range(0,drops.size()-2,3):drops[i]+=o.x;drops[i+1]+=o.y
		if g.fx!=null and not drops.is_empty():g.fx.draw_drops(drops)
		if g.ground_weapons124!=null:g.ground_weapons124.draw(d.get("ground_weapons124",PackedFloat32Array()),o,time)
		_draw_actors(d,b,o,Vector2(s[0],s[1]),time,which)
	g.draw_set_transform(Vector2.ZERO)

