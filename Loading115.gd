extends RefCounted
# Two independently baked ceremonial halls, with distinct campaign and boss
# rush lighting. 16 separate 640 x 360 native pixel cels per mode at 12 FPS.
# Text and progress remain real-time; geometry never stretches or interpolates.
const MAIN=preload("res://Artwork/Portal115/loading_main.png")
const RUSH=preload("res://Artwork/Portal115/loading_rush.png")
const CELL=Vector2(640,360)
const FRAMES=16
const FPS=12.0
static func cel(age:float)->int:
	return clampi(floori(age*FPS),0,FRAMES-1)
static func draw(host,age:float,rush:bool):
	var index=cel(age)
	var texture:Texture2D=RUSH if rush else MAIN
	var source=Rect2(Vector2(index%4,floori(index/4.0))*CELL,CELL)
	host.draw_texture_rect_region(texture,Rect2(Vector2.ZERO,CELL),source,Color.WHITE,false,true)
