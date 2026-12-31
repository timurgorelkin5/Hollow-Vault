extends RefCounted
# 0.10 original sleeping/resting cels. Native 64×48 transparent cells.
# Each hero has sixteen independently rasterized frames; texture filtering
# and all draw coordinates retain the exact 640×360 authored room grid.
const CELL=Vector2(64,48)
const COUNT=16
const COLS=4
const ASSET_DIR="res://Artwork/RefugeNPC10/"
const POSE_ANCHORS=[Vector2(102,87),Vector2(103,231),Vector2(320,262),Vector2(537,130),Vector2(537,231)]
const OFFSETS=[Vector2(32,24),Vector2(32,26),Vector2(32,33),Vector2(32,25),Vector2(32,26)]
const FPS=[5.0,8.0,5.0,8.0,7.0]
const PHASE=[0.0,0.6,1.3,0.9,1.8]
const ACTIVITY=["Отдыхает","Точит стрелу","Читает гримуар","Упражняется","Чистит кинжал"]
const SELECT_BOUNDS=[Rect2(75,72,54,31),Rect2(83,207,40,45),Rect2(299,231,42,44),Rect2(518,106,39,47),Rect2(518,207,39,45)]
var game:Node2D
var atlases:Array[Texture2D]=[]
var veyl_read1214:Texture2D
const VEYL_READ_SECONDS1214=4.0
const VEYL_TURN_SECONDS1214=16.0/12.0
func _init(host:Node2D):
	game=host
	for id in range(5):
		var path=ASSET_DIR+"rest_%d.png"%id
		var loaded:Texture2D=load(path) if ResourceLoader.exists(path) else null
		atlases.append(loaded if loaded!=null and loaded.get_size()==Vector2(256,192) else null)
	var read_path="res://Artwork/TutorialVeyl1214/read_idle.png"
	var turn_path="res://Artwork/TutorialVeyl1214/page_turn.png"
	if ResourceLoader.exists(read_path) and ResourceLoader.exists(turn_path):
		var r=load(read_path)
		var turn=load(turn_path)
		if r is Texture2D and turn is Texture2D and r.get_size()==Vector2(768,48) and turn.get_size()==Vector2(256,192):
			veyl_read1214=r;atlases[2]=turn
func veyl_cycle1214(t:float)->float:return fposmod(t,VEYL_READ_SECONDS1214+VEYL_TURN_SECONDS1214)
func veyl_idle_frame1214(t:float)->int:
	var phase=veyl_cycle1214(t)
	if phase>=2.75 and phase<2.75+2.0/12.0:return 9+clampi(floori((phase-2.75)*12.0),0,1)
	var breath=[0,1,2,3,4,5,6,7,8,11]
	return breath[posmod(floori(phase*5.0),10)]
func frame_index(id:int,t:float)->int:
	if id==2 and veyl_read1214!=null:
		var phase=veyl_cycle1214(t)
		return 0 if phase<VEYL_READ_SECONDS1214 else clampi(floori((phase-VEYL_READ_SECONDS1214)*12.0),0,15)
	return posmod(floori((t+PHASE[id])*FPS[id]),COUNT)
func frame_rect(id:int,t:float)->Rect2:
	var f=frame_index(id,t)
	return Rect2(Vector2((f%COLS)*64,floori(float(f)/float(COLS))*48).floor(),CELL)
func pose_rect(id:int)->Rect2:
	return Rect2(POSE_ANCHORS[id]-OFFSETS[id],CELL)
func has_pose(id:int)->bool:
	return id>=0 and id<5 and atlases[id]!=null
func draw_pose(id:int,t:float)->bool:
	if not has_pose(id):return false
	if id==2 and veyl_read1214!=null and veyl_cycle1214(t)<VEYL_READ_SECONDS1214:
		var f=veyl_idle_frame1214(t)
		game.draw_texture_rect_region(veyl_read1214,pose_rect(id),Rect2(f*64,0,64,48));return true
	game.draw_texture_rect_region(atlases[id],pose_rect(id),frame_rect(id,t))
	return true
func hit_test(p:Vector2)->int:
	for i in range(5):
		if has_pose(i) and SELECT_BOUNDS[i].has_point(p):return i
	return -1
