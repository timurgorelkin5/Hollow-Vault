extends "res://Input03.gd"
# A shared binding emits a tap skill OR a hold ultimate, never both.
# Independent binds preserve normal held skill and edge-trigger ultimate.
var hold_seconds07:float=0.42
var b_down07:bool=false
var b_device07:int=-1
var tracked_code07:int=0
var b_tracking07:bool=false
var b_elapsed07:float=0.0
var skill_pending07:bool=false
var ultimate_pending07:bool=false
var g_down07:bool=false
func _init(host):super(host)
func _can_action07()->bool:
 if game==null or game.menu or game.paused or game.expanded:return false
 if game.ui03==null or not game.ui03.can_simulate() or game.ui03.in_corridor():return false
 if game.hub05!=null and (game.hub05.loading or game.hub05.arrival>0.0):return false
 return true
func _cancel_gesture07():
 b_down07=false;b_device07=-1;tracked_code07=0;b_tracking07=false;b_elapsed07=0.0
 skill_pending07=false;ultimate_pending07=false
func reset_run():
 super.reset_run();g_down07=false;_cancel_gesture07()
func suppress_until_release():
 super.suppress_until_release();g_down07=false;_cancel_gesture07()
func hold_progress07()->float:
 if not b_tracking07 or not _can_action07():return 0.0
 return clampf(b_elapsed07/maxf(hold_seconds07,.01),0.0,1.0)
func event_command(event:InputEvent)->String:
 var was_pad=using_pad()
 var old_device=active_device
 if bindings122.matches("ultimate",event) and not menu_navigation122():
  if not event.pressed:g_down07=false;return ""
  if not bindings122.pressed_event(event) or g_down07:return ""
  g_down07=true;super.event_command(event);_cancel_gesture07()
  if _can_action07() and not suppress_actions:ultimate_pending07=true
  return ""
 if bindings122.matches("ultimate",event) and not event.pressed:g_down07=false
 var cmd=super.event_command(event)
 if was_pad!=using_pad() or (using_pad() and active_device!=old_device):_cancel_gesture07()
 if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):return cmd
 if not _can_action07() or suppress_actions:return cmd
 if not using_pad() or event.device!=active_device:return cmd
 var family=pad_family1225()
 var skill_code=pad_bindings1225.value("skill",family)
 var ult_code=pad_bindings1225.value("ultimate",family)
 if pad_pressed1225 and pad_event_code1225==ult_code:
  if skill_code==ult_code:
   _cancel_gesture07();b_down07=true;b_device07=event.device;tracked_code07=ult_code;b_tracking07=true
  else:ultimate_pending07=true
  return ""
 if pad_released1225 and b_down07 and tracked_code07==pad_event_code1225 and b_device07==event.device:
  if b_tracking07:skill_pending07=true
  b_down07=false;b_device07=-1;tracked_code07=0;b_tracking07=false;b_elapsed07=0.0
  return ""
 return cmd
func sample(dt:float,player:Vector2,mouse:Vector2)->Dictionary:
 var was_suppressed=suppress_actions
 var raw=super.sample(dt,player,mouse)
 raw["ultimate"]=false
 if using_pad() and pad_bindings1225.shared_skill(pad_family1225()):raw["skill"]=false
 if not _can_action07() or was_suppressed or suppress_actions:
  _cancel_gesture07();return raw
 if b_tracking07:
  if not using_pad() or b_device07!=active_device or not connected_devices1225().has(b_device07) or not button_code_held1225(b_device07,tracked_code07):
   _cancel_gesture07()
  else:
   b_elapsed07+=clampf(dt,0.,.10)
   if b_elapsed07+.00001>=hold_seconds07:
    b_tracking07=false;b_elapsed07=0.;skill_pending07=false;ultimate_pending07=true
 if ultimate_pending07:
  raw["ultimate"]=true;raw["skill"]=false
 elif skill_pending07 and using_pad():raw["skill"]=true
 skill_pending07=false;ultimate_pending07=false
 return raw
