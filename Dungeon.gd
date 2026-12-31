extends RefCounted
const DIR = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
var rooms: Dictionary = {}
var start=Vector2i(2,2)
var boss=Vector2i.ZERO
var rng=RandomNumberGenerator.new()
func generate(s:int):
	rng.seed=s
	rooms.clear()
	rooms[start]={"kind":"start","links":[],"shape":0,"cleared":true,"visited":false,"loot":false,"depth":0}
	var count=rng.randi_range(9,12)
	var frontier=[start]
	while rooms.size()<count:
		var parent=frontier[rng.randi_range(0,frontier.size()-1)]
		var d=DIR[rng.randi_range(0,3)]
		var p=parent+d
		if p.x<0 or p.x>5 or p.y<0 or p.y>5 or rooms.has(p):
			continue
		rooms[p]={"kind":"combat","links":[-d],"shape":rng.randi_range(0,4),"cleared":false,"visited":false,"loot":false,"depth":rooms[parent].depth+1}
		rooms[parent].links.append(d)
		frontier.append(p)
	boss=start
	for p in rooms:
		if rooms[p].depth>rooms[boss].depth:
			boss=p
	rooms[boss].kind="boss"
	rooms[boss].shape=0
	var special=[]
	for p in rooms:
		if p!=start and p!=boss:
			special.append(p)
	for i in range(special.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=special[i];special[i]=special[j];special[j]=tmp
	rooms[special[0]].kind="treasure"; rooms[special[0]].cleared=true; rooms[special[0]].shape=0
	rooms[special[1]].kind="shop"; rooms[special[1]].cleared=true; rooms[special[1]].shape=0
