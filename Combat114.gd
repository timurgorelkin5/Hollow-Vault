extends RefCounted
# Combat cues follow native entity identifiers, independent of draw order.
const INK=Color("#100d16")
const BRASS=Color("#ab7451")
const GOLD=Color("#ffe0a0")
const PALE=Color("#fff3c9")
const ROSE=Color("#fc6474")
const BLOOD=Color("#9f243f")
const LAG=Color("#ffc586")
var g
var bars={}
var ids=PackedInt32Array()
var plan=PackedFloat32Array()
var volley=-1
var blocked=-1
var current=Vector3i(-1,-1,-1)
var occupied=[]
func _init(game):
	g=game
func reset():
	bars.clear()
	ids=PackedInt32Array()
	plan=PackedFloat32Array()
	current=Vector3i(-1,-1,-1)
	volley=-1
	blocked=-1
func update(dt:float,a:PackedFloat32Array,s:PackedFloat32Array):
	if s.size()<35:return
	var token=Vector3i(g.seed,int(s[8]),int(s[9]))
	if token!=current or g.corridor_active:
		reset()
		current=token
	if g.corridor_active:return
	plan=g.core.combat_intentions114()
	if plan.size()>=4:
		if volley>=0 and int(plan[0])!=volley:
			var kind=int(plan[1])
			g.fx.sfx(("boss%d"%(kind-10)) if kind>=10 else ("mob%d"%posmod(kind,16)),1.18,-4.)
		if blocked>=0 and int(plan[3])!=blocked:g.fx.sfx("guard",1.17,0.)
		volley=int(plan[0]);blocked=int(plan[3])
	ids=g.core.enemy_identity112()
	var live={}
	for j in mini(ids.size(),floori(a.size()/8.0)):
		var i=j*8
		var hp=clampf(a[i+3]/maxf(a[i+4],.01),0.,1.)
		var id=ids[j]
		var row=bars.get(id,{"hp":1.,"trail":1.,"hold":0.,"flash":0.})
		if hp<row.hp-.00001:
			row.hold=.17
			row.flash=.115
		row.hp=hp
		row.hold=maxf(0.,row.hold-dt)
		row.flash=maxf(0.,row.flash-dt)
		row.trail=maxf(row.trail,hp)
		if row.hold<=0.:row.trail=move_toward(row.trail,hp,dt*1.52)
		live[id]=row
	bars=live
func draw_intentions():
	# Short, dotted muzzle guides. Native directions stay fixed until release.
	for i in range(4,plan.size()-5,6):
		var p=Vector2(plan[i],plan[i+1])
		var q=Vector2(plan[i+2],plan[i+3])
		var progress=clampf(plan[i+4],0.,1.)
		var axis=p.direction_to(q)
		if axis==Vector2.ZERO:continue
		var c=Color("#ff9664") if plan[i+5]>0 else Color("#ffcd84")
		for j in range(2,int(p.distance_to(q)),8):
			var z=(p+axis*j).round()
			g.draw_line(z,z+axis*4,Color(INK,.53),3.)
			g.draw_line(z,z+axis*4,Color(c,.39+.58*progress),1.)
		var tip=(p+axis*minf(p.distance_to(q),8.+progress*26.)).round()
		for sign114 in [-1,1]:
			var tail=tip-axis*4.+axis.orthogonal()*sign114*3.
			g.draw_line(tip,tail,INK,3.)
			g.draw_line(tip,tail,c,1.)
		g.draw_rect(Rect2(tip-Vector2.ONE*2,Vector2(5,5)),Color("#511c32"))
		g.draw_rect(Rect2(tip-Vector2.ONE,Vector2(3,3)),c.lerp(PALE,progress))
func crystal(p:Vector2,r:int,tint:Color):
	for y in range(-r,r+1):
		var w=r-absi(y)
		g.draw_rect(Rect2(p.x-w,p.y+y,w*2+1,1),INK)
	for y in range(1-r,r):
		var w=r-absi(y)-1
		g.draw_rect(Rect2(p.x-w,p.y+y,w*2+1,1),tint.darkened(.37) if y>0 else tint)
	g.draw_rect(Rect2(p.x,p.y-1,1,1),PALE)
func meter(at:Vector2,w:int,h:int,hp:float,data:Dictionary,large:bool):
	var bars122=preload("res://Bars122.gd")
	var trail:float=clampf(float(data.get("trail",hp)),0.,1.)
	# Preserve native current/lag values, same screen or world anchor.
	bars122.draw(g,at-Vector2(2,2),w+4,h+4,hp,bars122.BOSS if large else bars122.ENEMY,10 if large else 2,trail)

func health(a:PackedFloat32Array,i:int,boss:bool):
	if a[i+3]<=0. or a[i+4]<=0.:return
	var j=floori(i/8.)
	var row=bars.get(ids[j],{}) if j<ids.size() else {}
	var ratio=a[i+3]/a[i+4]
	if boss:
		meter(Vector2(187,21),288,7,ratio,row,true)
		return
	if ratio>=.99999:return
	var w=28 if a[i+4]>12. else 22
	var p=(Vector2(a[i],a[i+1])-Vector2(w*.5,33)).round()
	if p.y<39:p.y=a[i+1]+10
	for r in occupied:
		if r.intersects(Rect2(p.x-4,p.y-2,w+8,7)):p.y=r.position.y-7
	occupied.append(Rect2(p.x-4,p.y-2,w+8,7))
	meter(p,w,3,ratio,row,false)
