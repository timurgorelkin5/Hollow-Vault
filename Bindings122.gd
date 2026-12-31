extends RefCounted
## Physical key codes and negative mouse-button indices. No duplicate bindings.
const ACTIONS=["up","down","left","right","fire","dash","skill","ultimate","reload","interact0","interact1","interact2","slot1","slot2","switch","map","pause","inventory"]
const LABELS=["Движение вверх","Движение вниз","Движение влево","Движение вправо","Атака","Перекат","Навык","Ультимейт","Перезарядка","Взаимодействие","Предмет 2","Предмет 3","Оружие 1","Оружие 2","Сменить оружие","Карта","Пауза","Инвентарь"]
const DEFAULTS={"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"fire":[-MOUSE_BUTTON_LEFT],"dash":[KEY_SPACE,-MOUSE_BUTTON_RIGHT],"skill":[KEY_F],"ultimate":[KEY_G],"reload":[KEY_R],"interact0":[KEY_E],"interact1":[KEY_Q],"interact2":[KEY_X],"slot1":[KEY_1],"slot2":[KEY_2],"switch":[-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN],"map":[KEY_M],"pause":[KEY_ESCAPE],"inventory":[KEY_TAB]}
const RESERVED=[KEY_ENTER,KEY_KP_ENTER,KEY_F1,KEY_F10,KEY_F11,KEY_BACKSPACE,KEY_J,KEY_3,KEY_4,KEY_5]
const HELD=["up","down","left","right","fire","dash","skill"]
var values:Dictionary=DEFAULTS.duplicate(true)
func reset():values=DEFAULTS.duplicate(true)
func code(event:InputEvent)->int:
 if event is InputEventKey:
  return int(event.physical_keycode if event.physical_keycode!=0 else event.keycode)
 if event is InputEventMouseButton:return -int(event.button_index)
 return 0
func pressed_event(event:InputEvent)->bool:
 return (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
func valid(action:String,c:int)->bool:
 if action not in ACTIONS or c==0 or c in RESERVED:return false
 if c==KEY_ESCAPE:return action=="pause"
 if c<0:
  if -c not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2,MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return false
  if (action in HELD or action=="ultimate") and -c in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return false
  return true
 return OS.get_keycode_string(c)!="" and c!=KEY_UNKNOWN
func owner(c:int)->String:
 for action in ACTIONS:
  if c in values[action]:return action
 return ""
func assign(action:String,c:int)->String:
 if not valid(action,c):return "Эта кнопка зарезервирована или недоступна для действия."
 var other=owner(c)
 if other!="" and other!=action:return "Занято: "+label(other)+". Сначала измените его."
 values[action]=[c]
 return ""
func label(action:String)->String:
 var i=ACTIONS.find(action);return LABELS[i] if i>=0 else action
func matches(action:String,event:InputEvent)->bool:return code(event) in values.get(action,[])
func held(action:String)->bool:
 for c in values.get(action,[]):
  if c<0:
   if Input.is_mouse_button_pressed(-c):return true
  elif Input.is_physical_key_pressed(c):return true
 return false
func name_of(c:int)->String:
 var mouse={-MOUSE_BUTTON_LEFT:"ЛКМ",-MOUSE_BUTTON_RIGHT:"ПКМ",-MOUSE_BUTTON_MIDDLE:"СКМ",-MOUSE_BUTTON_WHEEL_UP:"Колесо ↑",-MOUSE_BUTTON_WHEEL_DOWN:"Колесо ↓",-MOUSE_BUTTON_XBUTTON1:"Мышь 4",-MOUSE_BUTTON_XBUTTON2:"Мышь 5"}
 if c in mouse:return mouse[c]
 if c==KEY_SPACE:return "Пробел"
 if c==KEY_ESCAPE:return "Esc"
 if c==KEY_UP:return "↑"
 if c==KEY_DOWN:return "↓"
 if c==KEY_LEFT:return "←"
 if c==KEY_RIGHT:return "→"
 return OS.get_keycode_string(c)
func display(action:String,primary:bool=false)->String:
 var a:Array=values.get(action,[])
 if a.is_empty():return "—"
 if primary:return name_of(int(a[0]))
 var labels:PackedStringArray=[]
 for c in a:labels.append(name_of(c))
 return " / ".join(labels)
func hint(action:String)->String:
 if action=="move":
  var primary:Array=[]
  for k in ["up","left","down","right"]:primary.append(display(k,true))
  return "WASD" if primary==["W","A","S","D"] else " / ".join(PackedStringArray(primary))
 if action=="switch":return display("slot1",true)+" / "+display("slot2",true)+" / "+display("switch",true)
 if action in ACTIONS:return display(action)
 return ""
func read_cfg(cfg:ConfigFile):
 reset()
 var raw=cfg.get_value("bindings122","actions",{})
 if not raw is Dictionary:return
 var candidate={};var seen={}
 for action in ACTIONS:
  var list=raw.get(action,DEFAULTS[action])
  if not list is Array or list.is_empty() or list.size()>2:return
  var keys:Array=[]
  for item in list:
   if not item is int:return
   if not valid(action,item) or seen.has(item):return
   keys.append(item);seen[item]=true
  candidate[action]=keys
 values=candidate
func write_cfg(cfg:ConfigFile):cfg.set_value("bindings122","actions",values.duplicate(true))
