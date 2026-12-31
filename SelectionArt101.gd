extends RefCounted
## Five independently pre-rasterized, fixed-pivot native selection animations.
## The host owns the camera/scene state and never transforms individual layers.
const CELL=Vector2(64,64)
const COUNT=24
const COLS=8
const FPS=12.0
const DURATION=2.0
const ROOT="res://Artwork/SelectionArt101/"
var host:Node2D
var atlases:Array[Texture2D]=[]
var floor_props:Array[Texture2D]=[]
func _init(canvas:Node2D):
	host=canvas
	for id in range(5):
		var path=ROOT+"select_%d.png"%id
		var loaded:Texture2D=load(path) if ResourceLoader.exists(path) else null
		atlases.append(loaded if loaded!=null and loaded.get_size()==Vector2(512,192) else null)
		path=ROOT+"left_%d.png"%id
		var props:Texture2D=load(path) if ResourceLoader.exists(path) else null
		floor_props.append(props if props!=null and props.get_size()==CELL else null)
func has_hero(hero:int)->bool:
	return hero>=0 and hero<5 and atlases[hero]!=null
func frame_index(progress:float)->int:
	return clampi(floori(progress*float(COUNT)),0,COUNT-1)
func frame_rect(progress:float)->Rect2:
	var f=frame_index(progress)
	return Rect2(Vector2((f%COLS)*64,floori(float(f)/float(COLS))*64),CELL)
func draw(hero:int,origin:Vector2,progress:float)->bool:
	if not has_hero(hero):return false
	host.draw_texture_rect_region(atlases[hero],Rect2(origin.round(),CELL),frame_rect(progress),Color.WHITE,false,true)
	return true
func draw_left_prop(hero:int,origin:Vector2)->bool:
	if hero<0 or hero>=5 or floor_props[hero]==null or hero==0:return false
	host.draw_texture_rect(floor_props[hero],Rect2(origin.round(),CELL),false)
	return true
