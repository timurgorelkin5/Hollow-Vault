extends "res://UI04.gd"
# Main menu is now a walkable sanctuary; all in-run menus/settings and
# the existing 0.3/0.4 journal are inherited unchanged.
func _init(host,controls):
	super(host,controls)
	if "--qa-hub05" in OS.get_cmdline_user_args():persist_enabled=false

func _menu_input(cmd:String)->bool:
	var hub=game.hub05
	if hub==null:return true
	if hub.loading or hub.card>=0:return hub.handle_command(cmd)
	if cmd in ["settings","pause","back"]:
		open_settings();return true
	if cmd=="map":
		records_open=true;records_focus=0;return true
	if cmd=="click":
		var mouse=game.get_local_mouse_position()
		if Rect2(438,6,88,23).has_point(mouse):
			records_open=true;records_focus=0;return true
		if Rect2(532,6,91,23).has_point(mouse):
			open_settings();return true
	return hub.handle_command(cmd)

func _home():
	super._home()
	if game.hub05!=null:game.hub05.enter()

func _retry(same_seed:bool=false):
	var seed_value=game.seed if same_seed else 0
	_home()
	if game.hub05!=null:game.hub05.pending_seed=seed_value

func draw_menu_additions():
	if settings_open:draw_settings()
	elif records_open:draw_records()
