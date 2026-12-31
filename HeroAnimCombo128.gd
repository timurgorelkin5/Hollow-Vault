extends "res://HeroAnimMelee126.gd"
const LEGACY128=preload("res://HeroComboLegacy128.gd")
const NEW128=preload("res://HeroComboNew128.gd")
const CHAIN128=preload("res://HeroComboChain129.gd")
const ROOT128="res://Artwork/HeroCombo128/"
const LUNGE1211=preload("res://HeroLunge1211.gd")
const LUNGE_ROOT1211="res://Artwork/HeroLunge1211/"
var lunge_loaded1211:Dictionary={}
const IDS128=[0,3,4,13,16,18,21,22,23,24,25,26,38]
var packet128=PackedFloat32Array()
var combo_cache128:Dictionary={}
var combo_lru128:Array[String]=[]
var combo_draw128:Dictionary={}
var last_combo128:Dictionary={}
func set_combo128(packet:PackedFloat32Array):
 packet128=packet
func reset():
 super()
 packet128=PackedFloat32Array()
 combo_draw128.clear()
 last_combo128.clear()
func observe(dt:float,s:PackedFloat32Array,aim:Vector2,moving:bool,ud:PackedFloat32Array=PackedFloat32Array()):
 combo_draw128.clear()
 super(dt,s,aim,moving,ud)
func _key128(h:int,sector:int,k:int,stage:int)->String:
 return "%d:%s:%d:%d"%[h,view_name(sector),k,stage]
func _atlas128(h:int,sector:int,k:int,stage:int)->Texture2D:
 var key=_key128(h,sector,k,stage)
 if combo_cache128.has(key):
  combo_lru128.erase(key);combo_lru128.append(key)
  return combo_cache128[key]
 var name="hero_%d_%s_%d_%d"%[h,view_name(sector),k,stage]
 var path=ROOT128+name+".png"
 var tex:Texture2D=null
 var use_new=LUNGE1211.has_stage(k,stage) and LUNGE1211.HAND.has(key) and LUNGE1211.SUPPORT.has(key) and LUNGE1211.ANGLE.has(key)
 if use_new and ResourceLoader.exists(LUNGE_ROOT1211+name+".png") and ResourceLoader.exists(LUNGE_ROOT1211+name+"_grip.png"):
  tex=ResourceLoader.load(LUNGE_ROOT1211+name+".png","Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
  if tex==null or tex.get_size()!=Vector2(576,48):tex=null
 lunge_loaded1211[key]=(tex!=null)
 if tex==null:
  if not ResourceLoader.exists(path):return null
  tex=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
 if tex==null or tex.get_size()!=Vector2(576,48):return null
 combo_cache128[key]=tex;combo_lru128.append(key)
 while combo_lru128.size()>40:
  var old=combo_lru128.pop_front();combo_cache128.erase(old);lunge_loaded1211.erase(old)
 return tex
## Sample a true 12 Hz clock, spanning contact through recovery over the actual
## native action duration; rapid attacks skip authored cels, never change hit timing.
func _lunge_sample1211(elapsed:float,duration:float)->int:
 var count=maxi(1,ceili(duration*12.-.00001))
 if count<=1:return 0
 var tick=clampi(floori(elapsed*12.+.00001),0,count-1)
 return clampi(roundi(float(tick)*11./float(count-1)),0,11)
func _combo_valid128(s:PackedFloat32Array,attack_skill:bool)->bool:
 return s.size()>=35 and packet128.size()>=9 and int(packet128[1]) in IDS128 and int(s[14+clampi(int(s[16]),0,1)])==int(packet128[1]) and packet128[3]>0. and packet128[8]>=0. and packet128[8]<packet128[3] and s[20]<=0. and s[34]<=0. and not hurt_active118 and not attack_skill and not (ultimate.size()>=13 and ultimate[5]>0.)
func _draw_for(p:Vector2,id:int,frame:int,sector:int,c:Color)->bool:
 if not combo_draw128.is_empty() and id==int(combo_draw128.hero) and sector==int(combo_draw128.sector) and frame==int(combo_draw128.slot):
  var tex:Texture2D=combo_draw128.tex
  var f:int=combo_draw128.sample
  n.draw_texture_rect_region(tex,Rect2(snap(p)-Vector2(24,32),Vector2(48,48)),Rect2(f*48,0,48,48),c,false,true)
  return true
 return super(p,id,frame,sector,c)
func draw_body(s:PackedFloat32Array,p:Vector2,aim:Vector2,moving:bool,attack_age:float,attack_len:float,attack_skill:bool,attack_weapon:int,attack_dir:Vector2,recoil_age:float,face_hint:float)->Dictionary:
 combo_draw128.clear()
 if not _combo_valid128(s,attack_skill):
  last_combo128.clear()
  return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
 var id=clampi(int(s[24]),0,4)
 var k=int(packet128[1]);var stage=clampi(int(packet128[2]),0,2)
 var d=Vector2(packet128[4],packet128[5]).normalized()
 if d.length_squared()<.001:d=Vector2.RIGHT
 var sector=posmod(roundi(d.angle()/(PI*.25)),8)
 var key=_key128(id,sector,k,stage)
 var hands:Dictionary=CHAIN128.HAND if k==38 else (NEW128.HAND if k>=21 else LEGACY128.HAND)
 var supports:Dictionary=CHAIN128.SUPPORT if k==38 else (NEW128.SUPPORT if k>=21 else LEGACY128.SUPPORT)
 var angles:Dictionary=CHAIN128.ANGLE if k==38 else (NEW128.ANGLE if k>=21 else LEGACY128.ANGLE)
 var tex=_atlas128(id,sector,k,stage)
 var lunge:bool=bool(lunge_loaded1211.get(key,false))
 if lunge:
  hands=LUNGE1211.HAND;supports=LUNGE1211.SUPPORT;angles=LUNGE1211.ANGLE
 if tex==null or not hands.has(key) or not supports.has(key) or not angles.has(key):
  return super(s,p,aim,moving,attack_age,attack_len,attack_skill,attack_weapon,attack_dir,recoil_age,face_hint)
 var f=_lunge_sample1211(packet128[8],packet128[3]) if lunge else clampi(floori(packet128[8]/packet128[3]*12.),0,11)
 current_action="melee";current_frame=26+clampi(floori(float(f)*8./12.),0,7)
 facing_sector=sector
 face=-1. if sector in [3,4,5] else 1.
 var center=snap(p)
 for dy in range(-2,3):
  var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
  n.draw_rect(Rect2(center.x-r,center.y+5+dy,r*2+1,1),Color(0,0,0,.24))
 var col=Color(1.05,1.05,1.05)
 combo_draw128={"hero":id,"sector":sector,"slot":current_frame,"sample":f,"tex":tex}
 _draw_for(center,id,current_frame,sector,col)
 last_body={"p":center,"id":id,"frame":current_frame,"sector":sector,"color":col}
 var hand=snap(center+Vector2(hands[key][f]));var support=snap(center+Vector2(supports[key][f]))
 var wd=d.rotated(float(angles[key][f]))
 last_combo128={"hero":id,"weapon":k,"stage":stage,"frame":f,"sector":sector,"hand":hand,"support":support,"serial":int(packet128[0]),"lunge1211":lunge,"native_duration":packet128[3],"native_elapsed":packet128[8]}
 return {"hand":hand,"support_hand128":support,"weapon_dir":wd,"draw_weapon":true,"action":"melee","frame":current_frame,"aim":d,"sector":sector,"view":view_name(sector),"behind":wd.y<-.32,"combo128_stage":stage,"combo128_frame":f,"combo128_weapon":k,"combo128_twohand":k in [3,18,21,22,23,26],"combo128_dual":k==4,"lunge1211":lunge}
