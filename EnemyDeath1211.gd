extends RefCounted
# Actual native defeat events, not index removal guesses. Every ordinary
# species has a bank of separately rasterized directions and corpse poses.
const CELL:=Vector2(72,64)
const PIVOT:=Vector2(36,46) # transparent +8,+4 from unchanged 56px live anchor
const FRAMES:=12
const FPS:=12.
const END:=1.25
var textures:Dictionary={}
var mini_death1214=preload("res://MinibossVisual1214.gd").new()
var live:Dictionary={}
var seen:Dictionary={}
var trace1211:Dictionary={}
func reset()->void:
 live.clear();seen.clear();trace1211.clear()
func texture1211(b:int,k:int)->Texture2D:
 if mini_death1214.is_kind(k):
  return mini_death1214.texture1214(b,"death") if mini_death1214.biome_for(k)==b else null
 if b<4 or b>9 or k<0 or k>2:return null
 var key:int=b*3+k
 if textures.has(key):return textures[key] as Texture2D
 var path:String="res://Artwork/EnemyDeath1211/enemy_death_%d_%d.png"%[b,k]
 if not ResourceLoader.exists(path):return null
 var tex:Texture2D=load(path) as Texture2D
 if tex==null or tex.get_width()!=int(CELL.x)*FRAMES or tex.get_height()!=int(CELL.y)*8:return null
 textures[key]=tex;return tex
func observe1211(packet:PackedFloat32Array,previous:Dictionary,player:Vector2)->Array:
 var next:Dictionary={};var fresh:Array=[]
 for i in range(0,packet.size()-7,8):
  var id:int=int(packet[i]);var k:int=int(packet[i+1]);var b:int=int(packet[i+2]);var p:=Vector2(packet[i+3],packet[i+4]);var age:float=packet[i+7]
  if id<=0 or age<0. or age>=END or not p.is_finite() or texture1211(b,k)==null:continue
  var rec:Dictionary=live.get(id,{})
  if rec.is_empty():
   # Latch last *actually displayed* facing; no direction mirroring/turning
   # after death. Native aim or position is the safe first-tick fallback.
   var prior:Dictionary=previous.get(id,{})
   var heading:=Vector2(packet[i+5],packet[i+6])
   if heading.length_squared()<.001:heading=p.direction_to(player)
   var dir:int=int(prior.get("dir",posmod(roundi(heading.angle()/(TAU/8.)),8)))
   rec={"id":id,"kind":k,"biome":b,"p":p,"dir":clampi(dir,0,7)}
  rec["age"]=age
  next[id]=rec
  if not seen.has(id):seen[id]=true;fresh.append(rec)
 live=next
 return fresh
func handles1211(id:int)->bool:return live.has(id) or seen.has(id)
func draw1211(n:Node2D)->void:
 trace1211.clear()
 for rec in live.values():
  var tex:=texture1211(int(rec.biome),int(rec.kind))
  if tex==null:continue
  var f:int=clampi(floori(float(rec.age)*FPS+.00001),0,FRAMES-1)
  var p:Vector2=rec.p
  var cell1214=Vector2(96,96) if mini_death1214.is_kind(int(rec.kind)) else CELL
  var pivot1214=Vector2(48,48) if mini_death1214.is_kind(int(rec.kind)) else PIVOT
  var dst:=Rect2(p.round()-pivot1214,cell1214);var src:=Rect2(Vector2(float(f)*cell1214.x,float(rec.dir)*cell1214.y),cell1214)
  # One fully opaque authored frame. Native timing holds the intact last
  # pose briefly, then cleans up. Not a dying color filter or global transform.
  n.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
  trace1211[int(rec.id)]={"position":p,"dir":int(rec.dir),"frame":f,"source":src,"destination":dst,"texture":tex.resource_path}
