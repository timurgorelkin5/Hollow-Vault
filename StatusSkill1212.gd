extends RefCounted
## Pure presentation. No delayed damage, slowed movement, protection or status
## state lives here; the native combat simulation provides authoritative timers.
const ICONS14=preload("res://Artwork/SkillStatus1212/ability_14.png")
const ICONS24=preload("res://Artwork/SkillStatus1212/ability_24.png")
const BANKS={
	"poison":[preload("res://Artwork/SkillStatus1212/poison_0.png"),preload("res://Artwork/SkillStatus1212/poison_1.png")],
	"frost":[preload("res://Artwork/SkillStatus1212/frost_0.png"),preload("res://Artwork/SkillStatus1212/frost_1.png")],
	"heat":[preload("res://Artwork/SkillStatus1212/heat_0.png"),preload("res://Artwork/SkillStatus1212/heat_1.png")],
	"protect":[preload("res://Artwork/SkillStatus1212/protect_0.png"),preload("res://Artwork/SkillStatus1212/protect_1.png")]
}
const GUARD=[
	preload("res://Artwork/SkillStatus1212/directional_guard_0.png"),preload("res://Artwork/SkillStatus1212/directional_guard_1.png"),
	preload("res://Artwork/SkillStatus1212/directional_guard_2.png"),preload("res://Artwork/SkillStatus1212/directional_guard_3.png"),
	preload("res://Artwork/SkillStatus1212/directional_guard_4.png"),preload("res://Artwork/SkillStatus1212/directional_guard_5.png"),
	preload("res://Artwork/SkillStatus1212/directional_guard_6.png"),preload("res://Artwork/SkillStatus1212/directional_guard_7.png")]
const CELLS=[Vector2(36,36),Vector2(92,58)]
static func ability(host,p:Vector2,hero:int,ultimate:bool,large:bool=false,opacity:float=1.0):
	var size=24 if large else 14
	var tex=ICONS24 if large else ICONS14
	var src=Rect2(clampi(hero,0,4)*size,(1 if ultimate else 0)*size,size,size)
	host.draw_texture_rect_region(tex,Rect2(p.round(),Vector2(size,size)),src,Color(1,1,1,clampf(opacity,0.,1.)),false,true)
static func packet(core)->Dictionary:
	# Return no fabricated status if old native library loaded.
	var result={"actors":{},"elite":{},"player":PackedFloat32Array()}
	if core==null or not core.has_method("status_visual1212"):return result
	var data:PackedFloat32Array=core.status_visual1212()
	if data.size()<4:return result
	result.player=data.slice(0,4)
	for i in range(4,data.size()-7,8):
		var row=data.slice(i,i+8)
		result.actors[int(row[0])]=row
	if core.has_method("elite_data"):
		var elites:PackedFloat32Array=core.elite_data()
		for j in range(0,elites.size()-15,16):
			# Native role1 only, shield HP positive. Facing is the actual
			# directional shield cone, not inferred from cursor.
			if int(elites[j+2])==1 and elites[j+5]>.001:
				result.elite[int(elites[j])]=elites.slice(j,j+16)
	return result
static func cel(host,kind:String,p:Vector2,boss:bool,frame:int):
	var n=1 if boss else 0
	var cell=CELLS[n];var src=Rect2(posmod(frame,4)*cell.x,floori(float(posmod(frame,12))/4.)*cell.y,cell.x,cell.y)
	host.draw_texture_rect_region(BANKS[kind][n],Rect2((p-cell*.5).round(),cell),src,Color.WHITE,false,true)
static func guard(host,p:Vector2,v:Vector2,f:int):
	if v.length_squared()<.001:return
	var direction=posmod(roundi(v.angle()/(TAU/8.)),8)
	var src=Rect2(posmod(f,4)*42,floori(float(posmod(f,12))/4.)*42,42,42)
	host.draw_texture_rect_region(GUARD[direction],Rect2((p-Vector2(21,21)).round(),Vector2(42,42)),src,Color.WHITE,false,true)
static func frame(t:float,serial:int=0)->int:
	return posmod(floori(maxf(0.,t)*12.+.000001)+serial,12)
static func draw_actor(host,a:PackedFloat32Array,i:int,status:Dictionary,t:float):
	if i+7>=a.size() or a[i+3]<=0.:return
	var p=Vector2(a[i],a[i+1])
	var actor=int(i/8)
	if status.get("elite",{}).has(actor):
		var shield:PackedFloat32Array=status.elite[actor]
		if p.distance_squared_to(Vector2(shield[3],shield[4]))<.02:
			guard(host,p,Vector2(shield[7],shield[8]),frame(t,int(shield[1])%12))
	if not status.actors.has(actor):return
	var row:PackedFloat32Array=status.actors[actor]
	var boss=a[i+5]>0.
	# Stable native index and same position; never attach to a different
	# creature after deaths/reorders. Giant bodies need a native wider foot bank.
	if p.distance_squared_to(Vector2(row[2],row[3]))>.02:return
	if boss:
		var b=int(host.state[8])
		var ph=2 if a[i+3]<=a[i+4]*.5 else 1
		var m=host.fx.boss06.spec10(b,ph)
		if m.size()>3:p.y+=float(m[3])*.27
	var f=frame(t,int(row[1])%12)
	if row[4]>0.001:cel(host,"poison",p+Vector2(-3,0),boss,f)
	if row[5]>0.001:cel(host,"frost",p+Vector2(3,0),boss,f)
	# Exact finite heat contact after accepted nuclear hit: no fake DoT or
	# persistent burning timer on the actor. Existing impact effect is separate.
	if row[6]>0.001:cel(host,"heat",p,boss,clampi(floori((1.-row[6])*12.),0,11))
static func draw_player(host,p:Vector2,status:Dictionary,t:float):
	var d:PackedFloat32Array=status.player
	if d.size()<4:return
	# Invulnerability and directional guard are real existing timers.
	if d[0]>.001:cel(host,"protect",p,false,frame(t))
	elif d[1]>.001:
		var v=Vector2(d[2],d[3]).normalized()
		guard(host,p,v,frame(t))
