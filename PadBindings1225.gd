extends RefCounted
# Per-family physical profiles. Positive codes = Godot JoyButton index + 1,
# -1 = left trigger, -2 = right trigger, zero = invalid.
# Confirm/back/menu navigation always stay on standard physical controls.
const Glyph=preload("res://PadGlyphs1225.gd")
const FAMILIES=["xbox","ps4","ps5","generic"]
const ACTIONS=["fire","dash","skill","ultimate","reload","interact0","interact1","interact2","slot1","slot2","switch","map","pause","inventory"]
const LABELS=["Атака","Кувырок","Навык","Ультимейт","Перезарядка","Взаимодействие","Предмет 2","Предмет 3","Оружие 1","Оружие 2","Смена оружия","Карта","Пауза","Инвентарь"]
const ORDINARY={ "fire":-2,"dash":JOY_BUTTON_A+1,"skill":JOY_BUTTON_B+1,"ultimate":JOY_BUTTON_B+1,
 "reload":JOY_BUTTON_RIGHT_STICK+1,"interact0":JOY_BUTTON_X+1,"interact1":JOY_BUTTON_RIGHT_SHOULDER+1,
 "interact2":JOY_BUTTON_LEFT_SHOULDER+1,"slot1":JOY_BUTTON_DPAD_LEFT+1,"slot2":JOY_BUTTON_DPAD_RIGHT+1,
 "switch":JOY_BUTTON_Y+1,"map":JOY_BUTTON_BACK+1,"pause":JOY_BUTTON_START+1,"inventory":JOY_BUTTON_LEFT_STICK+1}
var profiles:Dictionary={}
var swapped:Dictionary={}
var autoaim:Dictionary={}
func _init():
 for family in FAMILIES:reset(family)
static func family_key(family:String)->String:return family if family in FAMILIES else "generic"
func defaults(family:String)->Dictionary:
 var result=ORDINARY.duplicate(true)
 if family in ["ps4","ps5"]:result["map"]=JOY_BUTTON_TOUCHPAD+1
 return result
func reset(family:String):
 family=family_key(family)
 profiles[family]=defaults(family)
 swapped[family]=false
 autoaim[family]=false
func label(action:String)->String:
 var i=ACTIONS.find(action)
 if i>=0:return LABELS[i]
 return "Движение" if action=="move" else ("Прицел" if action=="aim" else action)
func value(action:String,family:String)->int:return int(profiles[family_key(family)].get(action,0))
func shared_skill(family:String)->bool:return value("skill",family)==value("ultimate",family)
func swap_sticks(family:String)->bool:return bool(swapped[family_key(family)])
func set_swap_sticks(family:String,enabled:bool):swapped[family_key(family)]=enabled
func autoaim_enabled(family:String)->bool:return bool(autoaim[family_key(family)])
func set_autoaim_enabled(family:String,enabled:bool):autoaim[family_key(family)]=enabled
static func glyph_key(c:int)->String:
 if c==-1:return "lt"
 if c==-2:return "rt"
 var keys={JOY_BUTTON_A:"a",JOY_BUTTON_B:"b",JOY_BUTTON_X:"x",JOY_BUTTON_Y:"y",JOY_BUTTON_LEFT_SHOULDER:"lb",JOY_BUTTON_RIGHT_SHOULDER:"rb",JOY_BUTTON_LEFT_STICK:"l3",JOY_BUTTON_RIGHT_STICK:"r3",JOY_BUTTON_START:"start",JOY_BUTTON_BACK:"back",JOY_BUTTON_DPAD_UP:"dpad_up",JOY_BUTTON_DPAD_DOWN:"dpad_down",JOY_BUTTON_DPAD_LEFT:"dpad_left",JOY_BUTTON_DPAD_RIGHT:"dpad_right",JOY_BUTTON_TOUCHPAD:"touchpad",JOY_BUTTON_GUIDE:"guide"}
 return str(keys.get(c-1,""))
func display(action:String,family:String)->String:
 family=family_key(family)
 if action=="move":return Glyph.token(family,"rs" if swap_sticks(family) else "ls")
 if action=="aim":return Glyph.token(family,"ls" if swap_sticks(family) else "rs")
 var key=glyph_key(value(action,family))
 return "-" if key=="" else Glyph.token(family,key)
func code(event:InputEvent)->int:
 if event is InputEventJoypadButton and event.pressed:return event.button_index+1
 if event is InputEventJoypadMotion and event.axis_value>=.6:
  if event.axis==JOY_AXIS_TRIGGER_LEFT:return -1
  if event.axis==JOY_AXIS_TRIGGER_RIGHT:return -2
 return 0
func valid(c:int,family:String)->bool:
 var key=glyph_key(c)
 # Home/Guide and console-specific inaccessible touch clicks must not trap a profile.
 return key!="" and key!="guide" and (key!="touchpad" or family in ["ps4","ps5"])
func compatible(action:String,other:String)->bool:
 return action==other or (action in ["skill","ultimate"] and other in ["skill","ultimate"])
func owner(c:int,family:String)->String:
 if c==0:return ""
 for action in ACTIONS:
  if value(action,family)==c:return action
 return ""
func assign(action:String,c:int,family:String)->String:
 family=family_key(family)
 if action not in ACTIONS or not valid(c,family):return "Эта кнопка недоступна."
 for other in ACTIONS:
  if value(other,family)==c and not compatible(action,other):return "Занято: "+label(other)+". Сначала измените это действие."
 profiles[family][action]=c
 return ""
func read_cfg(cfg:ConfigFile):
 for family in FAMILIES:
  reset(family)
  var raw=cfg.get_value("pad1225",family,{})
  if not raw is Dictionary:continue
  var actions=raw.get("actions",{})
  if actions is Dictionary:
   var candidate=defaults(family)
   var used={}
   var good=true
   for action in ACTIONS:
    var c=actions.get(action,candidate[action])
    if not c is int or not valid(c,family) or (used.has(c) and not compatible(action,used[c])):
     good=false;break
    candidate[action]=c;used[c]=action
   if good:profiles[family]=candidate
  var swap=raw.get("swap_sticks",false)
  var auto=raw.get("autoaim",false)
  if swap is bool:swapped[family]=swap
  if auto is bool:autoaim[family]=auto
func write_cfg(cfg:ConfigFile):
 for family in FAMILIES:
  cfg.set_value("pad1225",family,{"actions":profiles[family].duplicate(true),"swap_sticks":swap_sticks(family),"autoaim":autoaim_enabled(family)})
