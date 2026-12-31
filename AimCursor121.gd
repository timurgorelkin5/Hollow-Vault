extends RefCounted
const NATIVE_SIZE=26
const CENTER=Vector2i(13,13)
const NAMES=["Клинки","Скобы","Ромб","Оккультное кольцо"]
const STYLES=[preload("res://Artwork/Cursor124/A.png"),preload("res://Artwork/Cursor124/B.png"),preload("res://Artwork/Cursor124/C.png"),preload("res://Artwork/Cursor124/D.png")]
var native:Texture2D
var mouse:Texture2D
var native_image:Image
var applied=false
var pad_hidden=false
var style=2
func _init():
	set_style(style)
func set_style(value:int):
	style=clampi(value,0,STYLES.size()-1)
	native=STYLES[style]
	native_image=native.get_image()
	var doubled=native_image.duplicate() as Image
	doubled.resize(52,52,Image.INTERPOLATE_NEAREST)
	mouse=ImageTexture.create_from_image(doubled)
	if applied:Input.set_custom_mouse_cursor(mouse,Input.CURSOR_ARROW,Vector2(26,26))
func install():
	if DisplayServer.get_name()=="headless":return
	Input.set_custom_mouse_cursor(mouse,Input.CURSOR_ARROW,Vector2(26,26))
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if pad_hidden else Input.MOUSE_MODE_VISIBLE
	applied=true
func set_pad(pad:bool):
	if pad_hidden==pad:return
	pad_hidden=pad
	if applied:Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if pad else Input.MOUSE_MODE_VISIBLE
func draw_pad(n:CanvasItem,pos:Vector2):
	if native!=null:n.draw_texture(native,pos.round()-Vector2(CENTER))
func uninstall():
	if not applied:return
	Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	applied=false
