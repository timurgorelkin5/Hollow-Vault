extends RefCounted
## Mini-boss renderer reads only the native accepted state. Cells are original
## independently rasterized anatomy, 96x96/pivot48,48. No runtime warping.
const ROOT="res://Artwork/Miniboss1214/"
const CELL=Vector2(96,96)
const PIVOT=Vector2(48,48)
const FPS=12.
const ACTIONS=["idle","walk","spawn","windup1","attack1","windup2","attack2","hurt","death"]
var textures:Dictionary={}
var previous:Dictionary={}
var live:Dictionary={}
var trace:Dictionary={}
var missing:Dictionary={}
static func is_kind(k:int)->bool:return k>=100 and k<=105
static func biome_for(k:int)->int:return k-96
func reset():
 previous.clear();live.clear();trace.clear()
func texture1214(b:int,action:String)->Texture2D:
 if b<4 or b>9 or not action in ACTIONS:return null
 var key="%d:%s"%[b,action]
 if textures.has(key):return textures[key] as Texture2D
 var path=ROOT+"miniboss_%d_%s.png"%[b,action]
 var tex:Texture2D=load(path) as Texture2D if ResourceLoader.exists(path) else null
 if tex==null or tex.get_size()!=Vector2(1152,768):
  if not missing.has(key):missing[key]=true;push_error("Missing native miniboss atlas "+path)
  return null
 textures[key]=tex
 return tex
static func direction1214(heading:Vector2,last:int=-1)->int:
 if heading.length_squared()<.001:return last if last>=0 else 2
 var angle=heading.angle()
 if last>=0 and absf(wrapf(angle-last*PI/4.,-PI,PI))<PI*.153:return last
 return posmod(roundi(angle/(PI/4.)),8)
static func sample1214(age:float,total:float)->int:
 # 12Hz display clock, complete authored trajectory within actual native
 # state duration. Short attack actions skip a few cels, never delay hits.
 if total<=.0001:return 0
 var count=maxi(1,ceili(total*FPS-.00001))
 if count==1:return 0
 var tick=clampi(floori(maxf(0.,age)*FPS+.00001),0,count-1)
 return clampi(roundi(float(tick)*11./float(count-1)),0,11)
func update1214(clock:float,packet:PackedFloat32Array):
 var next:Dictionary={}
 for i in range(0,packet.size()-15,16):
  var id=int(packet[i]);var k=int(packet[i+1]);var b=int(packet[i+2])
  var p=Vector2(packet[i+3],packet[i+4]);var hp=packet[i+5];var maxhp=packet[i+6]
  if id<=0 or not is_kind(k) or biome_for(k)!=b or not p.is_finite() or hp<=0. or maxhp<=0.:continue
  var heading=Vector2(packet[i+7],packet[i+8]);var state=int(packet[i+9]);var attack=clampi(int(packet[i+10]),0,1)
  var age=maxf(0.,packet[i+11]);var total=maxf(.001,packet[i+12]);var serial=int(packet[i+13]);var move_speed=maxf(0.,packet[i+15])
  var old:Dictionary=previous.get(id,{})
  var delta=p-Vector2(old.get("p",p))
  var dir=direction1214(heading,int(old.get("dir",-1)))
  if state==0:
   if delta.length_squared()>.0004 and delta.length()<30.:dir=direction1214(delta,int(old.get("dir",-1)))
   elif not old.is_empty() and move_speed<.01:dir=int(old.dir)
  elif state==3 and not old.is_empty():dir=int(old.dir)
  var mode="walk" if move_speed>.01 or delta.length_squared()>.0004 else "idle"
  var f=posmod(floori(clock*FPS+.00001),12)
  if state==1:mode="windup%d"%(attack+1);f=sample1214(age,total)
  elif state==2:mode="attack%d"%(attack+1);f=sample1214(age,total)
  elif state==3:mode="hurt";f=sample1214(age,total)
  elif state==4:mode="spawn";f=sample1214(age,total)
  next[id]={"id":id,"kind":k,"biome":b,"p":p,"hp":hp,"max":maxhp,"dir":dir,"mode":mode,"frame":f,"serial":serial,"state":state,"attack":attack,"age":age,"total":total,"radius":packet[i+14],"speed":move_speed}
 previous=next;live=next
func _draw1214(n:Node2D,p:Vector2,b:int,mode:String,dir:int,f:int,id:int,preview:bool=false)->bool:
 var tex=texture1214(b,mode)
 if tex==null:return false
 # Native floor contact shadow under the same world pivot, no sprite scaling.
 var q=p.round()
 for dy in range(-3,4):
  var r=roundi(13.*sqrt(maxf(0.,1.-pow(float(dy)/4.,2))))
  n.draw_rect(Rect2(q.x-r,q.y+4+dy,r*2+1,1),Color(0,0,0,.24))
 var dst=Rect2(p.round()-PIVOT,CELL)
 var src=Rect2(float(f)*CELL.x,float(dir)*CELL.y,CELL.x,CELL.y)
 n.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
 trace[id]={"id":id,"biome":b,"mode":mode,"dir":dir,"frame":f,"position":p,"source":src,"destination":dst,"preview":preview,"texture":tex.resource_path}
 return true
func draw_actor1214(n:Node2D,p:Vector2,b:int,k:int,id:int,clock:float,target:Vector2)->bool:
 if not is_kind(k) or biome_for(k)!=b:return false
 var q:Dictionary=live.get(id,{})
 # On a first render before native state observer, draw only native known
 # live identity in idle. Never fabricate a wind-up or a release.
 var dir=int(q.get("dir",direction1214(p.direction_to(target),-1)))
 var f=int(q.get("frame",posmod(floori(clock*FPS+.00001),12)))
 return _draw1214(n,p,b,String(q.get("mode","idle")),dir,f,id)
func draw_preview1214(n:Node2D,p:Vector2,b:int,k:int,id:int,heading:Vector2,time:float)->bool:
 if not is_kind(k) or biome_for(k)!=b:return false
 return _draw1214(n,p,b,"idle",direction1214(heading),posmod(floori(time*FPS+.00001),12),id,true)
