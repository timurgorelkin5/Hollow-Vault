extends RefCounted
## Pixel-exact chest art. Gameplay remains authoritative: the animation only
## observes a real native status transition. Corridor snapshots never animate
## fake opening or reveal a duplicate mimic.
const W=48
const H=44
const PIVOT=Vector2(24,28)
const RANK=[Color("#afa99c"),Color("#6a9fb6"),Color("#ad86c5"),Color("#d8b15d")]
var g:Node2D
var tex:Dictionary={}
var seen:Dictionary={}
var current_run=""
var current_room1212=""
var trace:Dictionary={}
var loot_tex1212:Dictionary={}
func _init(host:Node2D):
	g=host
func _atlas(rank:int)->Texture2D:
	if tex.has(rank):return tex[rank]
	var path="res://Artwork/Chest126/chest_%d.png"%rank
	if not ResourceLoader.exists(path):return null
	var t:Texture2D=load(path)
	if t==null or t.get_size()!=Vector2(672,44):return null
	tex[rank]=t
	return t
func select_frame(key:String,status:int,clock:float,live:bool)->int:
	if not live:
		return 13 if status==1 else (1 if status==2 else 0)
	if not seen.has(key):seen[key]={"status":status,"opened":-1000.}
	var entry:Dictionary=seen[key]
	if status==1 and int(entry.status)!=1:entry.opened=clock
	elif status!=1:entry.opened=-1000.
	entry.status=status
	seen[key]=entry
	if seen.size()>512:
		var old=seen.keys()
		for i in range(old.size()-384):
			if old[i]!=key:seen.erase(old[i])
	if status==2:return 1
	if status!=1:return 0
	return 2+clampi(floori(maxf(0.,clock-float(entry.opened))*12.+.00001),0,11)
func sync_room1212(run_key:String,room_key:String):
	if run_key!=current_run or room_key!=current_room1212:
		current_run=run_key;current_room1212=room_key;seen.clear()
func draw(p:Vector2,rarity:int,status:int,biome:int,claimed:bool,live:bool,run_key:String,room_key:String,clock:float,player:Vector2,reward_id:int=-1)->bool:
	var rank=clampi(rarity,0,3)
	var t=_atlas(rank)
	if t==null:return false
	if live:sync_room1212(run_key,room_key)
	var q=p.round()
	var key=room_key+":"+str(Vector2i(q))
	var frame=select_frame(key,status,clock,live)
	var c=RANK[rank]
	var near=live and q.distance_to(player)<=30.
	if status==0:
		g.art.glow(q-Vector2(0,6),c,.23 if near else .08,15)
	elif status==1 and not claimed:
		g.art.glow(q-Vector2(0,8),c,.24,19)
	g.draw_texture_rect_region(t,Rect2(q-PIVOT,Vector2(W,H)),Rect2(frame*W,0,W,H),Color.WHITE,false,true)
	var loot_frame1212:int=-1
	if live and status==1 and reward_id>=0 and seen.has(key):
		var age1212:float=clock-float(seen[key].opened)
		if age1212>=.16 and age1212<1.16:
			var path1212:String="res://Artwork/Environment1212/loot_%d.png"%reward_id
			if not loot_tex1212.has(reward_id) and ResourceLoader.exists(path1212):loot_tex1212[reward_id]=load(path1212)
			if loot_tex1212.has(reward_id):
				loot_frame1212=clampi(floori((age1212-.16)*12.),0,11)
				g.draw_texture_rect_region(loot_tex1212[reward_id],Rect2(q-Vector2(40,48),Vector2(80,80)),Rect2(loot_frame1212*80,0,80,80),Color.WHITE,false,true)
	if near and status==0:
		# Delicate floor glints, not the former ugly rectangular selection box.
		for side in [-1,1]:
			var x=q.x+side*20.
			g.draw_rect(Rect2(x,q.y+7,1,2),Color(c,.62))
			g.draw_rect(Rect2(x-side*2.,q.y+9,2,1),Color(c,.48))
	trace={"position":q,"rarity":rank,"status":status,"frame":frame,"live":live,"claimed":claimed,"biome":biome,"loot_frame":loot_frame1212}
	return true
