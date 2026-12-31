extends RefCounted
const B=preload("res://Bindings122.gd")
const Pad=preload("res://PadBindings1225.gd")
const Glyph=preload("res://PadGlyphs1225.gd")
const Theme122=preload("res://UITheme101.gd")
var page=false
var capture=""
var selected=0
var notice=""
var layout_family="keyboard"
var adjusting_setting=-1
var arm_button=-1
var b_pressed_ms=-1
var capture_axes={}
const ROWS=9
const RESET=18
const BACK=19
const PAD_DEADZONE=14
const PAD_ASSIST=15
const PAD_SWAP=16
const PAD_AUTOAIM=17
const PAD_RUMBLE=20
const PAD_HOLD=21
const KBD_GRID=[[0,1,2,3,4,5,6,7,8,RESET],[9,10,11,12,13,14,15,16,17,BACK]]
const PAD_GRID=[[0,1,2,3,4,5,6,PAD_DEADZONE,PAD_SWAP,PAD_RUMBLE,RESET],[7,8,9,10,11,12,13,PAD_ASSIST,PAD_AUTOAIM,PAD_HOLD,BACK]]
const PROFILE_NAMES={"xbox":"Xbox","ps4":"DualShock 4","ps5":"DualSense","generic":"Геймпад"}

func open(ui=null):
 page=true;selected=0;notice="";layout_family="keyboard"
 _clear_capture()
 if ui!=null:_sync(ui)
func close():
 page=false;notice=""
 _clear_capture()
func _clear_capture():
 capture="";adjusting_setting=-1;arm_button=-1;b_pressed_ms=-1;capture_axes.clear()
func _sync(ui):
 var next_family:String=ui.input.pad_family1225() if ui.input.pad_connected1225() else "keyboard"
 if next_family==layout_family:return
 layout_family=next_family;selected=0;notice=""
 _clear_capture()
func _is_pad()->bool:return layout_family!="keyboard"
func _grid()->Array:return PAD_GRID if _is_pad() else KBD_GRID
func _cell(i:int)->Vector2i:
 var grid=_grid()
 for col in range(2):
  var row_idx:int=grid[col].find(i)
  if row_idx>=0:return Vector2i(col,row_idx)
 return Vector2i.ZERO
func row(i:int)->Rect2:
 var cell=_cell(i)
 if i in [RESET,BACK]:return Rect2(85+cell.x*240,304,230,28)
 if not _is_pad():return Rect2(85+cell.x*240,67+cell.y*21,230,19)
 return Rect2(85+cell.x*240,81+cell.y*20,230,19)
func _cancel_capture():
 _clear_capture();notice="Отменено."
func _save_binding(ui):
 _clear_capture();notice="Сохранено."
 ui.input.suppress_until_release();ui.save_settings()
func _begin_capture(ui,action:String,event:InputEvent=null):
 _clear_capture();capture=action
 if not _is_pad():
  notice="Нажмите новую кнопку. Esc — отмена."
  return
 notice="Кнопка или курок · удержать "+Glyph.token(layout_family,"b")+" — отмена"
 # Opening with A / Cross is navigation, not a binding. Only a fresh press
 # may be assigned. A held analog trigger must first cross its release point.
 if event is InputEventJoypadButton and event.pressed:
  arm_button=event.button_index
 var device:int=ui.input._get_device()
 if device>=0:
  for axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
   if Input.get_joy_axis(device,axis)>.30:capture_axes[axis]=true
func _change_pad_option(ui,index:int,delta:int=1):
 var pad=ui.input.pad_bindings1225
 match index:
  PAD_DEADZONE:ui.change_setting(4,delta)
  PAD_ASSIST:ui.change_setting(5,delta)
  PAD_HOLD:ui.change_setting(8,delta)
  PAD_RUMBLE:
   ui.rumble_level1225=posmod(ui.rumble_level1225+delta,3)
   ui.apply_settings();ui.save_settings()
  PAD_SWAP:
   pad.set_swap_sticks(layout_family,not pad.swap_sticks(layout_family))
   ui.input.suppress_until_release();ui.save_settings()
  PAD_AUTOAIM:
   pad.set_autoaim_enabled(layout_family,not pad.autoaim_enabled(layout_family))
   ui.input.suppress_until_release();ui.save_settings()
func activate(ui,event:InputEvent=null):
 if selected==RESET:
  if _is_pad():
   ui.input.pad_bindings1225.reset(layout_family)
   notice="Профиль "+PROFILE_NAMES.get(layout_family,"Геймпад")+" восстановлен."
  else:
   ui.input.bindings122.reset();notice="Настройки восстановлены."
  ui.input.suppress_until_release();ui.save_settings();return
 if selected==BACK:close();return
 if _is_pad():
  if selected in [PAD_DEADZONE,PAD_RUMBLE,PAD_HOLD]:
   adjusting_setting=selected
   notice="← / → — изменить · "+Glyph.token(layout_family,"a")+" — готово"
   return
  if selected in [PAD_ASSIST,PAD_SWAP,PAD_AUTOAIM]:
   _change_pad_option(ui,selected);notice="Сохранено.";return
  _begin_capture(ui,Pad.ACTIONS[selected],event)
 else:_begin_capture(ui,B.ACTIONS[selected],event)
func _apply_pad_code(ui,c:int):
 if c==0:return
 var error:String=ui.input.pad_bindings1225.assign(capture,c,layout_family)
 if error!="":notice=error;return
 _save_binding(ui)
func _capture_pad(ui,event:InputEvent)->bool:
 # Escape and clicking the dedicated cancel control are always safe, and
 # holding the fixed Back button cancels by gamepad. A short Back-button tap
 # can still be assigned as a gameplay action.
 if event is InputEventKey and event.pressed and not event.echo and ui.input.bindings122.code(event)==KEY_ESCAPE:
  _cancel_capture();return true
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and row(BACK).has_point(ui._event_local110(event)):
  _cancel_capture();return true
 if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):return true
 var device:int=ui.input._get_device()
 if device>=0 and event.device!=device:return true
 if event is InputEventJoypadButton:
  if event.button_index==arm_button:
   if not event.pressed:arm_button=-1
   return true
  if event.button_index==JOY_BUTTON_B:
   if event.pressed:
    if b_pressed_ms<0:b_pressed_ms=Time.get_ticks_msec()
   elif b_pressed_ms>=0:
    var duration:int=Time.get_ticks_msec()-b_pressed_ms
    b_pressed_ms=-1
    if duration>=650:_cancel_capture()
    else:_apply_pad_code(ui,JOY_BUTTON_B+1)
   return true
  if b_pressed_ms>=0 or not event.pressed:return true
 elif event is InputEventJoypadMotion:
  if event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:return true
  if event.axis_value<=.30:
   capture_axes.erase(event.axis);return true
  if capture_axes.has(event.axis) or event.axis_value<=.60:return true
  capture_axes[event.axis]=true
  if b_pressed_ms>=0:return true
 _apply_pad_code(ui,ui.input.pad_bindings1225.code(event))
 return true
func _capture_keyboard(ui,event:InputEvent)->bool:
 var binding=ui.input.bindings122
 if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B:
  _cancel_capture();return true
 if not binding.pressed_event(event):return true
 var c:int=binding.code(event)
 if c==KEY_ESCAPE:
  _cancel_capture();return true
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and row(BACK).has_point(ui._event_local110(event)):
  _cancel_capture();return true
 var error:String=binding.assign(capture,c)
 if error!="":notice=error;return true
 _save_binding(ui);return true
func _navigate(cmd:String):
 var cell=_cell(selected)
 if cmd=="up":cell.y=posmod(cell.y-1,_grid()[cell.x].size())
 elif cmd=="down":cell.y=posmod(cell.y+1,_grid()[cell.x].size())
 elif cmd in ["left","right"]:cell.x=1-cell.x
 selected=_grid()[cell.x][cell.y]
func command(ui,event:InputEvent)->bool:
 if not page:return false
 _sync(ui)
 if capture!="":
  return _capture_pad(ui,event) if _is_pad() else _capture_keyboard(ui,event)
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var p:Vector2=ui._event_local110(event)
  for i in range(22 if _is_pad() else 20):
   if row(i).has_point(p):
    selected=i;adjusting_setting=-1
    if _is_pad() and i in [PAD_DEADZONE,PAD_RUMBLE,PAD_HOLD]:
     _change_pad_option(ui,i,-1 if p.x<row(i).end.x-53 else 1);notice="Сохранено."
    else:activate(ui,event)
    return true
  return true
 var cmd:String=ui.input.event_command(event)
 # An event from another connected pad can change the active family.
 _sync(ui)
 if adjusting_setting>=0:
  if cmd in ["left","right"]:_change_pad_option(ui,adjusting_setting,-1 if cmd=="left" else 1);return true
  if cmd in ["back","pause","cancel_skill","settings","confirm"]:
   adjusting_setting=-1;notice="Сохранено.";return true
  if cmd in ["up","down"]:adjusting_setting=-1;notice="Сохранено.";_navigate(cmd)
  return true
 if cmd in ["back","pause","cancel_skill","settings"]:close();return true
 if cmd in ["up","down","left","right"]:_navigate(cmd)
 elif cmd=="confirm":activate(ui,event)
 return true
func _card(ui,r:Rect2,focused:bool=false):
 if ui.game.menu:Theme122.panel(ui.game,r,Color.WHITE,1 if focused else 0)
 else:Theme122.dark_panel122(ui.game,r,1 if focused else 4)
func _label_color(ui)->Color:
 return ui.GOLD if ui.game.menu else Color("#e2d4bd")
func _help_color(ui)->Color:
 return ui.MUTED if ui.game.menu else Color("#baab9a")
func _draw_value(ui,r:Rect2,left:String,value:String,focused:bool=false):
 _card(ui,r,focused)
 ui._text(left,r.position.x+7,r.position.y+13,9,ui.INK,139)
 ui._text(value,r.end.x-45,r.position.y+13,10,_label_color(ui),86,true)
func _footer(ui,rect:Rect2,text:String,focused:bool):
 if ui.game.menu:ui._button(rect,text,focused)
 else:ui._pause_button122(rect,text,focused)
func draw(ui):
 _sync(ui)
 if ui.game.menu:
  Theme122.shade(ui.game,.42);ui._panel(Rect2(73,17,494,326),ui.BG)
 else:
  Theme122.pause_shade122(ui.game,.42);Theme122.dark_panel122(ui.game,Rect2(73,17,494,326),3)
 var subtitle:String="КЛАВИАТУРА И МЫШЬ  /  НАЖМИТЕ НА ДЕЙСТВИЕ"
 if _is_pad():subtitle=str(PROFILE_NAMES.get(layout_family,"Геймпад"))+"  /  НАСТРОЙКА ПРОФИЛЯ"
 if ui.game.menu:ui._title("Управление",subtitle)
 else:ui._pause_settings_heading1223("Управление",subtitle)
 if _is_pad():
  var pad=ui.input.pad_bindings1225
  _draw_value(ui,Rect2(85,62,230,19),"Движение",pad.display("move",layout_family))
  _draw_value(ui,Rect2(325,62,230,19),"Прицеливание",pad.display("aim",layout_family))
  for i in range(Pad.ACTIONS.size()):
   var action:String=Pad.ACTIONS[i]
   var label:String=Pad.LABELS[i]
   if pad.value("skill",layout_family)==pad.value("ultimate",layout_family):
    if action=="skill":label+=" (нажать)"
    elif action=="ultimate":label+=" (удерж.)"
   _draw_value(ui,row(i),label,"..." if capture==action else pad.display(action,layout_family),selected==i)
  var zone:String=ui._setting_value(4)
  if adjusting_setting==PAD_DEADZONE:zone="< "+zone+" >"
  _draw_value(ui,row(PAD_DEADZONE),"Мёртвая зона",zone,selected==PAD_DEADZONE)
  _draw_value(ui,row(PAD_ASSIST),"Помощь при прицеливании",ui._setting_value(5),selected==PAD_ASSIST)
  _draw_value(ui,row(PAD_SWAP),"Поменять стики",ui._on(pad.swap_sticks(layout_family)),selected==PAD_SWAP)
  _draw_value(ui,row(PAD_AUTOAIM),"Автоприцел",ui._on(pad.autoaim_enabled(layout_family)),selected==PAD_AUTOAIM)
  var rumble:String=["Выкл.","Слабая","Обычная"][ui.rumble_level1225]
  if adjusting_setting==PAD_RUMBLE:rumble="< "+rumble+" >"
  _draw_value(ui,row(PAD_RUMBLE),"Вибрация",rumble,selected==PAD_RUMBLE)
  var hold:String=ui._setting_value(8)
  if adjusting_setting==PAD_HOLD:hold="< "+hold+" >"
  _draw_value(ui,row(PAD_HOLD),"Удержание навыка",hold,selected==PAD_HOLD)
 else:
  for i in range(B.ACTIONS.size()):
   var action:String=B.ACTIONS[i]
   _draw_value(ui,row(i),B.LABELS[i],"..." if capture==action else ui.input.bindings122.display(action),selected==i)
 var help:String=notice
 if help=="":
  if _is_pad():help=Glyph.token(layout_family,"dpad")+" — выбор   "+Glyph.token(layout_family,"a")+" — изменить   "+Glyph.token(layout_family,"b")+" — назад"
  else:help="Выберите действие, чтобы назначить новую кнопку."
 ui._text(help,320,295,9,_help_color(ui),470,true)
 var resetting:String="Сбросить профиль" if _is_pad() else "По умолчанию"
 var back_hint:String=Glyph.token(layout_family,"b") if _is_pad() else "Esc"
 # Capture is a modal state: ignore reset and other rows until complete.
 _footer(ui,row(RESET),resetting,selected==RESET and capture=="")
 _footer(ui,row(BACK),("Отмена" if capture!="" else "Назад")+" ["+back_hint+"]",selected==BACK or capture!="")
