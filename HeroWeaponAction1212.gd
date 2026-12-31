extends RefCounted
const META=preload("res://HeroWeaponAction1212Meta.gd")
const CATALOG=preload("res://WeaponCatalog129.gd")
const RELOAD=[1,2,5,6,7,8,9,10,11,12,14,17,19,20,27,28,29,30,31,32,33,34,35,36,37,39,40,41,42,43,44,45,46,47,48,49,50]
const CHARGE=[15,28,45,46,47,48,49,50]
const RITUAL=[5,8,10,11,12,14,17,30,37,39,40,41,43,44,45,47,48,50]
const VIEWS=["right","front_right","front","front_left","left","back_left","back","back_right"]
var n:Node2D
var cache:Dictionary={}
var order:Array[String]=[]
var last_draw:Dictionary={}
func _init(canvas:Node2D):
 n=canvas
func _tex(path:String,expected:Vector2)->Texture2D:
 if cache.has(path):
  order.erase(path);order.append(path);return cache[path]
 if not ResourceLoader.exists(path):return null
 var t=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
 if t==null or t.get_size()!=expected:return null
 cache[path]=t;order.append(path)
 while order.size()>9:cache.erase(order.pop_front())
 return t
static func sample(elapsed:float,total:float)->int:
 if total<=0:return 0
 var ticks=maxi(1,ceili(total*12.-.00001))
 if elapsed>=total:return 11
 if ticks==1:return 0
 return clampi(roundi(float(clampi(floori(maxf(0.,elapsed)*12.+.00001),0,ticks-1))*11./float(ticks-1)),0,11)
func state(s:PackedFloat32Array,core)->Dictionary:
 if s.size()<35 or core==null:return {}
 var k=int(s[14+clampi(int(s[16]),0,1)])
 var cd:PackedFloat32Array=core.combat_data()
 if cd.size()<13:return {}
 var rank=int(cd[clampi(int(s[16]),0,1)])
 if s[31]>0. and k in RELOAD:
  var stat:PackedFloat32Array=core.weapon_stats110(k,rank)
  if stat.size()>=6 and stat[5]>0.:
   return {"weapon":k,"mode":"reload","duration":stat[5],"elapsed":maxf(0.,stat[5]-s[31])}
 elif k in CHARGE and cd[12]>0.:
  var dur=float(core.weapon_charge_duration129(k,rank))
  if dur>0.:return {"weapon":k,"mode":"charge","duration":dur,"elapsed":clampf(cd[12],0.,1.)*dur}
 return {}
func body_mode(k:int,mode:String)->String:
 if mode=="charge":return "draw" if k==28 else "power"
 return "ritual" if k in RITUAL or k==34 else "load"
func draw_action(id:int,k:int,mode:String,elapsed:float,duration:float,p:Vector2,aim:Vector2,rig)->bool:
 last_draw.clear()
 if not ((mode=="reload" and k in RELOAD) or (mode=="charge" and k in CHARGE)):return false
 var d=aim.normalized() if aim.length_squared()>.001 else Vector2.RIGHT
 var sector=posmod(roundi(d.angle()/(PI*.25)),8)
 var view:String=rig.view_name(sector)
 var m=body_mode(k,mode)
 var key="%d:%s:%s"%[id,view,m]
 if not META.HAND.has(key):return false
 var name="res://Artwork/HeroWeaponAction1212/hero_%d_%s_%s"%[id,view,m]
 var body=_tex(name+".png",Vector2(576,48))
 var patch=_tex(name+"_grip.png",Vector2(108,18))
 var wp="res://Artwork/LegacyWeaponAction1212/%s_%d.png"%[mode,k] if k<27 else "res://Artwork/Weapon%s129/weapon_%d.png"%["Reload" if mode=="reload" else "Charge",k]
 var tex=_tex(wp,Vector2(768,4096))
 if body==null or patch==null or tex==null:return false
 var f=sample(elapsed,duration);var q=p.round()
 var hand=q+META.HAND[key][f];var support=q+META.SUPPORT[key][f]
 var wd=d.rotated(float(META.ANGLE[key][f]))
 var a=posmod(roundi(wd.angle()/TAU*64.),64)
 var brect=Rect2(q-Vector2(24,32),Vector2(48,48));var bsrc=Rect2(f*48,0,48,48)
 var wrect=Rect2(hand-Vector2(32,32),Vector2(64,64));var wsrc=Rect2(f*64,a*64,64,64)
 var col=Color(1.05,1.05,1.05)
 for dy in range(-2,3):
  var r=roundi(7.0*sqrt(maxf(0.,1.-pow(float(dy)/3.,2))))
  n.draw_rect(Rect2(q.x-r,q.y+5+dy,r*2+1,1),Color(0,0,0,.24))
 if wd.y<-.32:
  n.draw_texture_rect_region(tex,wrect,wsrc,Color.WHITE,false,true)
  n.draw_texture_rect_region(body,brect,bsrc,col,false,true)
 else:
  n.draw_texture_rect_region(body,brect,bsrc,col,false,true)
  n.draw_texture_rect_region(tex,wrect,wsrc,Color.WHITE,false,true)
 n.draw_texture_rect_region(patch,Rect2(hand-Vector2(4,4),Vector2(9,9)),Rect2(f*9,0,9,9),col,false,true)
 if m in ["load","power","draw"]:
  n.draw_texture_rect_region(patch,Rect2(support-Vector2(4,4),Vector2(9,9)),Rect2(f*9,9,9,9),col,false,true)
 last_draw={"hero":id,"weapon":k,"mode":mode,"body_mode":m,"sample":f,"sector":sector,"hand":hand,"support":support,"weapon_src":wsrc,"body_src":bsrc,"elapsed":elapsed,"duration":duration}
 return true
