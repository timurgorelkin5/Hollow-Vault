extends RefCounted
# Exact connected-aperture masks of the approved refuge. Each frame is an
# independently baked sprite: no procedural transforms, lines or stretched
# geometry, and the masonry is never overwritten.
const MAIN=preload("res://Artwork/Portal115/gate_main.png")
const RUSH=preload("res://Artwork/Portal115/gate_rush.png")
const MAIN_CELL=Vector2(68,58)
const RUSH_CELL=Vector2(36,45)
const FRAMES=16
const FPS=12.0
static func cel(t:float)->int:
	return posmod(floori(t*FPS),FRAMES)
static func aperture(host,texture:Texture2D,cell:Vector2,origin:Vector2,t:float):
	var frame=cel(t)
	var region=Rect2(Vector2(frame%4,floori(frame/4.0))*cell,cell)
	host.draw_texture_rect_region(texture,Rect2(origin,cell),region,Color.WHITE,false,true)
static func draw_main(host,_art,t:float,_near:bool):
	aperture(host,MAIN,MAIN_CELL,Vector2(286,34),t)
static func draw_rush(host,_art,t:float,_near:bool):
	aperture(host,RUSH,RUSH_CELL,Vector2(390,42),t)
