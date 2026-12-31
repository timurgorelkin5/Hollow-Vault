extends "res://HeroAnimCombo128.gd"
## Separate native idle/arrival cels. The Rust action packet always prevails.
const LIFE=preload("res://HeroLife1212Frames.gd")
const LIFE_ROOT="res://Artwork/HeroLife1212/"
var life_atlases:Dictionary={}
var entry_age1212:float=0.
var arrived1212:bool=false
var life_last1212:Dictionary={}
func reset():
 super()
 entry_age1212=0.;arrived1212=false;life_last1212.clear()
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
 super(dt,s,aim,moving,ud)
 if s.size()<35:return
 if moving or s[20]>0. or s[34]>0. or s[31]>0. or hurt_active118 or (ud.size()>=13 and ud[5]>0.):arrived1212=true
 entry_age1212+=maxf(0.,dt)
 if entry_age1212>=1.:arrived1212=true
func life_atlas1212(id:int,sector:int,mode:String)->Texture2D:
 var k="%d:%s:%s"%[id,view_name(sector),mode]
 if not life_atlases.has(k):
  var path=LIFE_ROOT+"hero_%d_%s_%s.png"%[id,view_name(sector),mode]
  if not ResourceLoader.exists(path):return null
  var t:Texture2D=load(path)
  var count=24 if mode=="idle" else 12
  if t==null or t.get_size()!=Vector2(count*48,48):return null
  life_atlases[k]=t
 return life_atlases[k]
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
 if frame>=100 and frame<136:
  var mode="idle" if frame<124 else "appear"
  var f=frame-(100 if mode=="idle" else 124)
  var t=life_atlas1212(id,sector,mode)
  if t==null:return false
  n.draw_texture_rect_region(t,Rect2(snap(p)-Vector2(24,32),Vector2(48,48)),Rect2(f*48,0,48,48),c,false,true)
  return true
 return super(p,id,frame,sector,c)
func _life_pose1212(p:Vector2,id:int,sector:int,mode:String,f:int,shadow:bool)->Dictionary:
 var key="%d:%s:%s"%[id,view_name(sector),mode]
 if not LIFE.HAND.has(key) or life_atlas1212(id,sector,mode)==null:return {}
 var q=snap(p)
 if shadow:
  for dy in range(-2,3):
   var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
   n.draw_rect(Rect2(q.x-r,q.y+5+dy,r*2+1,1),Color(0,0,0,.24))
 var slot=(100 if mode=="idle" else 124)+f
 var col=Color(1.05,1.05,1.05)
 _draw_for(q,id,slot,sector,col)
 last_body={"p":q,"id":id,"frame":slot,"sector":sector,"color":col}
 var dir=Vector2.from_angle(sector*PI*.25)
 var sign=-1. if sector in [3,4,5] else 1.
 var hand=snap(q+Vector2(LIFE.HAND[key][f]))
 var wd=dir.rotated(-.5*sign)
 life_last1212={"hero":id,"sector":sector,"mode":mode,"sample":f,"hand":hand,"slot":slot}
 return {"hand":hand,"weapon_dir":wd,"draw_weapon":true,"action":mode,"frame":slot,"aim":dir,"sector":sector,"view":view_name(sector),"behind":wd.y<-.32,"life1212_frame":f}
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
 life_last1212.clear()
 if s.size()<35:return {}
 select_pose(s,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,recoil_age)
 if current_action!="idle" or moving or _combo_valid128(s,attack_skill):
  arrived1212=true
  return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
 var id=clampi(int(s[24]),0,4)
 var sector=move_sector103
 facing_sector=sector
 face=-1. if sector in [3,4,5] else 1.
 var mode="idle" if arrived1212 else "appear"
 var f=posmod(floori(clock*12.),24) if arrived1212 else clampi(floori(entry_age1212*12.),0,11)
 var life=_life_pose1212(p,id,sector,mode,f,true)
 if life.is_empty():return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
 current_action=mode;current_frame=int(life.frame)
 return life
func display_pose(p:Vector2,id:int,time:float,moving:bool,direction:Vector2)->Dictionary:
 # Only stand or walk with the selected player. NPC rest activities use their
 # own existing RefugeHub authored animation assets; never override them.
 if not moving:
  var q=_life_pose1212(p,clampi(id,0,4),sector_for(direction,-1),"idle",posmod(floori(time*12.),24),false)
  if not q.is_empty():return q
 return super(p,id,time,moving,direction)
