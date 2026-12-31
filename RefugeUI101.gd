extends "res://RushUI09.gd"
# Exact event coords for inspection and overlay actions, including touchpad/
# scaled viewport, preserving ordinary combat, pause, records and settings.
func handle_input(event:InputEvent)->bool:
	if game.menu and game.hub05!=null and not settings_open and not records_open and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var hub=game.hub05
		var local=game.get_global_transform_with_canvas().affine_inverse()*event.position
		if hub.tutorial_click1214(local):input.event_command(event);return true
		if hub.has_method("inspect_click101") and hub.inspect_click101(local):
			input.event_command(event);return true
		if hub.has_method("inspect_hero_at101") and hub.card<0 and not hub.loading:
			if hub.inspect_hero_at101(local):
				input.event_command(event);return true
	return super.handle_input(event)
func _menu_input(cmd:String)->bool:
	if game.hub05!=null and game.hub05.tutorial_busy1214():return game.hub05.handle_command(cmd)
	if game.hub05!=null and game.hub05.has_method("locked101") and game.hub05.locked101():
		return game.hub05.handle_command(cmd)
	return super._menu_input(cmd)
