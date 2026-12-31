extends "res://WeaponGripMelee126.gd"
const ROOT_COMBO128="res://Artwork/WeaponCombo128/"
const ROOT_BODY128="res://Artwork/HeroCombo128/"
const ROOT_BODY1211="res://Artwork/HeroLunge1211/"
var stage_tex128:Dictionary={}
var stage_lru128:Array[String]=[]
var patch_tex128:Dictionary={}
var patch_lru128:Array[String]=[]
var life_patches1212:Dictionary={}
func _stage_atlas128(k:int,stage:int)->Texture2D:
 var key="%d:%d"%[k,stage]
 if stage_tex128.has(key):
  stage_lru128.erase(key);stage_lru128.append(key)
  return stage_tex128[key]
 var path=ROOT_COMBO128+"weapon_%d_%d.png"%[k,stage]
 if not ResourceLoader.exists(path):return null
 var tex=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
 if tex==null or tex.get_size()!=Vector2(768,4096):return null
 stage_tex128[key]=tex;stage_lru128.append(key)
 while stage_lru128.size()>3:stage_tex128.erase(stage_lru128.pop_front())
 return tex
func _patch128(id:int,view:String,k:int,stage:int,lunge:bool=false)->Texture2D:
 var key=("lunge:" if lunge else "base:")+"%d:%s:%d:%d"%[id,view,k,stage]
 if patch_tex128.has(key):return patch_tex128[key]
 var path=(ROOT_BODY1211 if lunge else ROOT_BODY128)+"hero_%d_%s_%d_%d_grip.png"%[id,view,k,stage]
 if not ResourceLoader.exists(path):return null
 var tex=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
 if tex==null or tex.get_size()!=Vector2(108,18):return null
 patch_tex128[key]=tex;patch_lru128.append(key)
 while patch_lru128.size()>40:patch_tex128.erase(patch_lru128.pop_front())
 return tex
func _life_grip1212(k:int,pose:Dictionary,rig):
 var body:Dictionary=rig.last_body
 var id=int(body.get("id",0));var view:String=rig.view_name(int(body.get("sector",2)))
 var mode=String(pose.get("action","idle"));var f=int(pose.get("life1212_frame",0));var count=24 if mode=="idle" else 12
 var key="%d:%s:%s"%[id,view,mode]
 if not life_patches1212.has(key):
  var path="res://Artwork/HeroLife1212/hero_%d_%s_%s_grip.png"%[id,view,mode]
  if ResourceLoader.exists(path):
   var t:Texture2D=load(path)
   if t!=null and t.get_size()==Vector2(count*9,9):life_patches1212[key]=t
 var patch:Texture2D=life_patches1212.get(key)
 if patch!=null and f>=0 and f<count:
  var h=Vector2(pose.hand).round()
  n.draw_texture_rect_region(patch,Rect2(h-Vector2(4,4),Vector2(9,9)),Rect2(f*9,0,9,9),body.get("color",Color.WHITE),false,true)
func draw(k:int,pose:Dictionary,rig):
 if pose.has("life1212_frame"):
  if k<0 or k>=DATA.TIP.size():return
  var h=Vector2(pose.hand).round();var d=Vector2(pose.weapon_dir).normalized()
  if d.length_squared()<.001:d=Vector2.RIGHT
  var a=angle_index(d);var t=_weapon_atlas(k)
  if t!=null:n.draw_texture_rect_region(t,Rect2(h-Vector2(32,32),Vector2(64,64)),Rect2((a%8)*64,floori(float(a)/8.)*64,64,64),Color.WHITE,false,true)
  elif artist!=null:artist.weapon_at(h,d,k)
  if bool(pose.behind):rig.redraw_last_body()
  _life_grip1212(k,pose,rig)
  last_draw091={"weapon":k,"hero":int(rig.last_body.id),"view":rig.view_name(int(rig.last_body.sector)),"mode":String(pose.action),"frame":int(pose.life1212_frame),"hand":h,"angle":a,"behind":bool(pose.behind),"tip":tip(k,h,d)}
  return
 if not pose.has("combo128_stage") or int(pose.get("combo128_weapon",-1))!=k:
  super(k,pose,rig)
  return
 var stage=int(pose.combo128_stage);var f=clampi(int(pose.combo128_frame),0,11)
 var tex=_stage_atlas128(k,stage)
 if tex==null:
  super(k,pose,rig)
  return
 var h=Vector2(pose.hand).round();var support=Vector2(pose.support_hand128).round()
 var d=Vector2(pose.weapon_dir).normalized()
 if d.length_squared()<.001:d=Vector2.RIGHT
 var a=angle_index(d)
 n.draw_texture_rect_region(tex,Rect2(h-Vector2(32,32),Vector2(64,64)),Rect2(f*64,a*64,64,64),Color.WHITE,false,true)
 if bool(pose.combo128_dual):
  var other=d.rotated((-.48 if stage==0 else .48) if stage<2 else -1.05)
  n.draw_texture_rect_region(tex,Rect2(support-Vector2(32,32),Vector2(64,64)),Rect2(f*64,angle_index(other)*64,64,64),Color.WHITE,false,true)
 var body:Dictionary=rig.last_body
 var id=int(body.get("id",0));var view:String=rig.view_name(int(body.get("sector",2)))
 if bool(pose.behind):rig.redraw_last_body()
 var patch=_patch128(id,view,k,stage,bool(pose.get("lunge1211",false)))
 if patch!=null:
  var col:Color=body.get("color",Color.WHITE)
  n.draw_texture_rect_region(patch,Rect2(h-Vector2(4,4),Vector2(9,9)),Rect2(f*9,0,9,9),col,false,true)
  if bool(pose.combo128_dual) or bool(pose.combo128_twohand):
   n.draw_texture_rect_region(patch,Rect2(support-Vector2(4,4),Vector2(9,9)),Rect2(f*9,9,9,9),col,false,true)
 last_draw091={"weapon":k,"hero":id,"view":view,"mode":"melee128","stage":stage,"frame":f,"hand":h,"support":support,"angle":a,"behind":bool(pose.behind),"tip":tip(k,h,d),"native_attack128":true,"lunge1211":bool(pose.get("lunge1211",false))}
