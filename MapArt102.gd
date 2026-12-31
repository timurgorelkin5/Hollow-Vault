extends RefCounted
## Stylized actual room graph. It visualizes only the native ID/kind/links/
## cleared/visited data; no invented rooms, hidden nodes or collision geometry.
const TYPES=[Color("#a6b0a7"),Color("#8296a3"),Color("#d2ac61"),Color("#78bec1"),Color("#ce7576"),Color("#78bec1"),Color("#ad9fbe"),Color("#78bec1"),Color("#d288a8"),Color("#cba971"),Color("#d78b6e"),Color("#9ac3a1"),Color("#8ebcc2"),Color("#ba9bd0")]
const DIRS=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const ICONS=[
 [".###.","##.##","#.#.#","#.#.#","#####"], # doorway
 ["#...#",".#.#.","..#..",".#.#.","#...#"], # combat swords
 [".###.","#####","#...#","##.##","#####"], # chest
 [".###.","##.##","#...#","##.##",".###."], # coin
 [".###.","#####","##.##",".###.",".#.#."], # skull
 [".###.","##.##","#...#","##.##",".###."],
 [".###.","#...#","..##.",".....","..#.."], # mystery
 [".###.","##.##","#...#","##.##",".###."],
 ["#####","#.#.#","#####","##.##","#####"], # cursed chest
 ["#####",".#.#.","..#..",".#.#.","#####"], # timed challenge
 ["#.#.#","#####",".###.","..#..",".###."], # champion crown
 ["..#..",".###.","#####",".###.","#####"], # shrine
 ["#####","#.#.#","#.#.#","#.#.#","#####"], # captive cage
 ["..#..",".#.#.","#...#",".#.#.","..#.."]] # secret vault
const MINI=[ [".#.","#.#","###"], ["#.#",".#.","#.#"], ["###","#.#","###"], [".#.","#.#",".#."], ["###","#.#",".#."], [".#.","#.#",".#."], ["##.",".#.",".#."], [".#.","#.#",".#."], ["###",".#.","###"], ["###",".#.","###"], ["#.#","###",".#."], [".#.","###","###"], ["###","#.#","###"], [".#.","#.#",".#."] ]
static func rows_from(data:PackedInt32Array)->Dictionary:
	var rows={}
	for i in range(0,data.size()-4,5):rows[int(data[i])]=[int(data[i+1]),int(data[i+2]),int(data[i+3]),int(data[i+4])]
	return rows
static func _grid(id:int)->Vector2i:
	return Vector2i(posmod(id,6),floori(id/6.0))
static func _point(id:int,origin:Vector2,gap:int)->Vector2:
	return (origin+Vector2(_grid(id))*gap).round()
static func _glyph(n:CanvasItem,center:Vector2,kind:int,ink:Color,mini:bool=false,scale:int=2):
	var a:Array=MINI[clampi(kind,0,TYPES.size()-1)] if mini else ICONS[clampi(kind,0,TYPES.size()-1)]
	var pixel:int=1 if mini else scale
	var pos=(center-Vector2(a.size()*pixel,a.size()*pixel)*.5).round()
	for y in range(a.size()):
		var row:String=a[y]
		for x in range(row.length()):
			if row.substr(x,1)=="#":n.draw_rect(Rect2(pos+Vector2(x*pixel,y*pixel),Vector2(pixel,pixel)),ink)
static func _room(n:CanvasItem,r:Rect2,kind:int,links:int,visited:bool,cleared:bool,current:bool,focused:bool,mini:bool):
	var base:Color=TYPES[clampi(kind,0,TYPES.size()-1)]
	var edge=base.darkened(.42) if not visited else base.darkened(.15)
	var fill=Color("#29252c") if not visited else base.darkened(.78 if not cleared else .65)
	if current:edge=Color("#e8c482");fill=Color("#4d635c")
	elif focused:edge=Color("#f0ca82")
	var p=r.position;var s=r.size;var corner=1.0 if mini else 3.0
	# clipped corners maintain one pixel border without antialiasing.
	var a=PackedVector2Array([p+Vector2(corner,0),p+Vector2(s.x-corner,0),p+Vector2(s.x,corner),p+s-Vector2(0,corner),p+s-Vector2(corner,0),p+Vector2(corner,s.y),p+Vector2(0,s.y-corner),p+Vector2(0,corner)])
	n.draw_colored_polygon(a,fill)
	a.append(a[0]);n.draw_polyline(a,edge,1.0,false)
	var center=(r.get_center()).round()
	if not mini:
		n.draw_rect(Rect2(p+Vector2(4,4),Vector2(s.x-8,1)),edge.darkened(.40))
		n.draw_rect(Rect2(p+Vector2(4,s.y-5),Vector2(s.x-8,1)),edge.darkened(.4))
		if cleared:n.draw_rect(Rect2(p+Vector2(4,s.y-5),Vector2(3,2)),Color("#8bcfbb"))
	for j in range(4):
		if (links&(1<<j))==0:continue
		var q=center+Vector2(DIRS[j])*(s.x*.5-1.0)
		var along=Vector2(3,1) if j==0 or j==2 else Vector2(1,3)
		if not mini:along*=2
		n.draw_rect(Rect2((q-along*.5).round(),along),Color("#d0ae76") if visited else Color("#64564d"))
	_glyph(n,center,kind,Color("#e4d8bb") if visited or current else edge.lightened(.10),mini,2)
	if current:
		# Tiny marker pinned to top-left of room; never covers special icon.
		var marker=Vector2(1,1) if mini else Vector2(3,3)
		n.draw_rect(Rect2(p+marker,Vector2.ONE*(2 if mini else 3)),Color("#a2ffe5"))
	if focused and not mini:
		n.draw_rect(Rect2(p-Vector2.ONE*2,Vector2(4,1)),Color("#ffe2a4"));n.draw_rect(Rect2(p-Vector2.ONE*2,Vector2(1,4)),Color("#ffe2a4"))
		n.draw_rect(Rect2(p+s+Vector2(-2,1),Vector2(4,1)),Color("#ffe2a4"));n.draw_rect(Rect2(p+s+Vector2(1,-2),Vector2(1,4)),Color("#ffe2a4"))
static func draw_graph(n:CanvasItem,rows:Dictionary,origin:Vector2,gap:int,size:int,current:int,focus:int,mini:bool):
	# True reciprocal corridor links, one draw per shared edge behind nodes.
	for v in rows:
		var id=int(v);var info:Array=rows[id]
		var pos=_grid(id);var c=(_point(id,origin,gap)+Vector2(size*.5,size*.5)).round()
		for j in [1,2]:
			if (int(info[1])&(1<<j))==0:continue
			var np:Vector2i=pos+DIRS[j]
			if np.x<0 or np.x>=6 or np.y<0 or np.y>=6:continue
			var next=np.y*6+np.x
			if not rows.has(next) or (int(rows[next][1])&(1<<((j+2)%4)))==0:continue
			var end=(_point(next,origin,gap)+Vector2(size*.5,size*.5)).round()
			var seen=int(info[3])>0 or int(rows[next][3])>0
			var edge=Color("#92754e") if seen else Color("#403b40")
			n.draw_line(c,end,Color("#17191c"),3 if mini else 7,false)
			n.draw_line(c,end,edge,1 if mini else 5,false)
			if not mini:n.draw_line(c,end,Color("#343137") if not seen else Color("#5b5146"),3,false)
	for v in rows:
		var id=int(v);var info:Array=rows[id]
		_room(n,Rect2(_point(id,origin,gap),Vector2(size,size)),int(info[0]),int(info[1]),int(info[3])>0,int(info[2])>0,id==current,id==focus,mini)
static func legend(n:CanvasItem,p:Vector2,kind:int):
	_room(n,Rect2(p,Vector2(11,11)),kind,0,true,true,false,false,true)
static func local_rows(rows:Dictionary,current:int)->Dictionary:
	# A room is visible only if it is the current cell or has a real,
	# reciprocal passage straight from it. Distant links are not leaked.
	var result={}
	if not rows.has(current):return result
	var center:Array=rows[current].duplicate()
	center[1]=0
	result[current]=center
	var p=_grid(current)
	for j in range(4):
		if (int(rows[current][1])&(1<<j))==0:continue
		var q=p+DIRS[j]
		if q.x<0 or q.y<0 or q.x>=6 or q.y>=6:continue
		var other=q.y*6+q.x
		var back=(j+2)%4
		if not rows.has(other) or (int(rows[other][1])&(1<<back))==0:continue
		var record:Array=rows[other].duplicate()
		record[1]=1<<back
		# Fog of discovery: only the existence and reciprocal corridor are
		# visible until physical entry. No role, color, or clear-state leaks.
		if int(record[3])<=0:
			record[0]=-1;record[2]=0
		result[other]=record
		center[1]=int(center[1])|(1<<j)
	return result

static func _mini_frame(n:CanvasItem,p:Vector2):
	# Aged bronze relief inset into dark, mottled slate. All details align
	# to the same integer game pixel grid; no filtered UI texture.
	n.draw_rect(Rect2(p+Vector2(1,2),Vector2(73,71)),Color("#0c0a10"))
	n.draw_rect(Rect2(p,Vector2(72,70)),Color("#211b1d"))
	n.draw_rect(Rect2(p+Vector2.ONE,Vector2(70,68)),Color("#593d2e"))
	n.draw_rect(Rect2(p+Vector2(2,2),Vector2(68,66)),Color("#a77d4e"))
	n.draw_rect(Rect2(p+Vector2(3,3),Vector2(66,64)),Color("#352a2b"))
	n.draw_rect(Rect2(p+Vector2(4,4),Vector2(64,62)),Color(.062,.072,.10,.95))
	for y in range(6,64,7):
		for x in range(6,65,10):
			var k=posmod(x*31+y*73,7)
			var col=Color("#20212a") if k<3 else Color("#171b24")
			var q=p+Vector2(x+(3 if floori(float(y)/7.)%2==1 else 0),y)
			n.draw_rect(Rect2(q,Vector2(minf(7.,66.-(q.x-p.x)),3)),col)
			if k==1:n.draw_rect(Rect2(q+Vector2(1,0),Vector2(3,1)),Color("#2b2830"))
	for x in range(8,65,7):
		n.draw_rect(Rect2(p+Vector2(x,2),Vector2(2,1)),Color("#dfad69") if x%3==0 else Color("#7d5133"))
		n.draw_rect(Rect2(p+Vector2(x,67),Vector2(2,1)),Color("#6f482e"))
	for x in [3,67]:
		for y in [3,65]:
			var q=p+Vector2(x,y)
			n.draw_rect(Rect2(q-Vector2.ONE,Vector2(4,4)),Color("#2b201e"))
			n.draw_rect(Rect2(q,Vector2(2,2)),Color("#d0a76e"))
			n.draw_rect(Rect2(q,Vector2.ONE),Color("#ffe3a3"))

static func _mini_chamber(n:CanvasItem,center:Vector2,info:Array,current:bool):
	var k=clampi(int(info[0]),0,TYPES.size()-1)
	var visited=int(info[3])>0
	var cleared=int(info[2])>0
	var base:Color=TYPES[k] if visited or current else Color("#73717b")
	var edge=base.darkened(.46 if not visited else .14)
	var floorcol=base.darkened(.80 if not visited else .69)
	if current:
		edge=Color("#d7a866")
		floorcol=Color("#345152")
	var z=center-Vector2(7,7)
	var shape=PackedVector2Array([z+Vector2(3,0),z+Vector2(11,0),z+Vector2(14,3),z+Vector2(14,11),z+Vector2(11,14),z+Vector2(3,14),z+Vector2(0,11),z+Vector2(0,3)])
	var shadow=PackedVector2Array()
	for q in shape:shadow.append(q+Vector2(1,2))
	n.draw_colored_polygon(shadow,Color("#0c0c14"))
	n.draw_colored_polygon(shape,edge)
	var inside=PackedVector2Array([z+Vector2(3,2),z+Vector2(11,2),z+Vector2(12,3),z+Vector2(12,10),z+Vector2(10,12),z+Vector2(3,12),z+Vector2(2,10),z+Vector2(2,3)])
	n.draw_colored_polygon(inside,floorcol)
	n.draw_rect(Rect2(z+Vector2(3,1),Vector2(8,1)),edge.lightened(.23))
	n.draw_rect(Rect2(z+Vector2(1,3),Vector2(1,7)),edge.lightened(.10))
	n.draw_rect(Rect2(z+Vector2(3,12),Vector2(9,1)),edge.darkened(.33))
	n.draw_rect(Rect2(z+Vector2(3,3),Vector2(3,1)),floorcol.lightened(.12))
	n.draw_rect(Rect2(z+Vector2(9,11),Vector2(3,1)),floorcol.darkened(.25))
	for j in range(4):
		if (int(info[1])&(1<<j))==0:continue
		var q=center+Vector2(DIRS[j])*7.
		var size=Vector2(5,2) if j==0 or j==2 else Vector2(2,5)
		n.draw_rect(Rect2((q-size*.5).round(),size),Color("#b28c5e") if visited else Color("#625244"))
	if visited or current:_glyph(n,center,k,Color("#f5ddaf"),false,1)
	if cleared and visited and not current:
		n.draw_rect(Rect2(z+Vector2(10,10),Vector2(2,1)),Color("#83b89b"))
	if current:
		for q in [z+Vector2(1,1),z+Vector2(12,1),z+Vector2(1,12),z+Vector2(12,12)]:
			n.draw_rect(Rect2(q,Vector2(2,2)),Color("#ffcf83"))
		# Player marker within chamber, separate from the room-type icon.
		n.draw_rect(Rect2(z+Vector2(5,1),Vector2(5,2)),Color("#0d3534"))
		n.draw_rect(Rect2(z+Vector2(6,0),Vector2(3,3)),Color("#58c4ae"))
		n.draw_rect(Rect2(z+Vector2(7,1),Vector2.ONE),Color("#d3ffed"))

static func draw_local(n:CanvasItem,rows:Dictionary,current:int,origin:Vector2):
	_mini_frame(n,origin)
	var local=local_rows(rows,current)
	if local.is_empty():return
	var pivot=origin+Vector2(36,35)
	var grid=_grid(current)
	for id in local:
		if id==current:continue
		var center=pivot+Vector2(_grid(int(id))-grid)*20.
		var horizontal=absf(center.x-pivot.x)>0.
		var a=Vector2(minf(center.x,pivot.x),minf(center.y,pivot.y))
		var size=Vector2(21,5) if horizontal else Vector2(5,21)
		var q=a-Vector2(0,2) if horizontal else a-Vector2(2,0)
		n.draw_rect(Rect2(q+Vector2(1,1),size),Color("#0c0b11"))
		n.draw_rect(Rect2(q,size),Color("#584028"))
		var inner=Vector2(21,3) if horizontal else Vector2(3,21)
		n.draw_rect(Rect2(q+(Vector2(0,1) if horizontal else Vector2(1,0)),inner),Color("#ad8050"))
		n.draw_rect(Rect2(a,Vector2(21,1) if horizontal else Vector2(1,21)),Color("#5f493e"))
	for id in local:
		var center=pivot+Vector2(_grid(int(id))-grid)*20.
		_mini_chamber(n,center,local[id],id==current)
