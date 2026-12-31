extends RefCounted
## Authored native boss-exit rifts. One opening only for a real locked→cleared
## transition in the same room; a return to a cleared room is already open.
## Pure presentation; no native interact, timers, collision or reward changes.
const CELL:=Vector2(96,96)
const PIVOT:=Vector2(48,78)
const CENTER:=Vector2(320,188)
const PALETTE={4:Color("#5cae98"),5:Color("#b88850"),6:Color("#9f92c2"),7:Color("#919c6a"),8:Color("#ae8296"),9:Color("#b479b1")}
var root_path:String="res://Artwork/BossPortal126/"
var textures:Dictionary={}
var room_key:Array=[]
var visible:bool=false
var opening_at:float=-1.
var trace_live:Dictionary={}
var trace_preview:Dictionary={}
func _init(path:String="res://Artwork/BossPortal126/"):
 root_path=path
func reset():
 room_key=[];visible=false;opening_at=-1.;trace_live.clear();trace_preview.clear()
func eligible(s:PackedFloat32Array)->bool:
 return s.size()>=26 and int(s[10])==4 and int(s[8]) in PALETTE and s[13]>0. and s[20]<=0.
func observe(s:PackedFloat32Array,seed:int,corridor:bool,clock:float):
 if s.size()<26 or corridor or int(s[10])!=4 or not PALETTE.has(int(s[8])) or s[20]>0.:
  room_key=[];visible=false;opening_at=-1.;return
 var key=[seed,int(s[7]),int(s[8]),int(s[9])]
 var cleared=eligible(s)
 if key!=room_key:
  room_key=key;visible=cleared;opening_at=-1.
 elif cleared and not visible:
  visible=true;opening_at=clock
 elif not cleared:
  visible=false;opening_at=-1.
func sample_live(s:PackedFloat32Array,clock:float)->Dictionary:
 if not eligible(s) or not visible:return {}
 var age=clock-opening_at if opening_at>=0. else 999.
 var opening=age>=0. and age<1.
 var frame=clampi(floori(age*12.+.000001),0,11) if opening else posmod(floori((age-1. if opening_at>=0. else clock)*12.+.000001),12)
 return {"biome":int(s[8]),"kind":"open" if opening else "loop","frame":frame,"center":CENTER,"pivot":PIVOT}
func sample_preview(s:PackedFloat32Array,origin:Vector2,clock:float)->Dictionary:
 if not eligible(s):return {}
 return {"biome":int(s[8]),"kind":"loop","frame":posmod(floori(clock*12.+.000001),12),"center":CENTER+origin,"pivot":PIVOT}
func _texture(b:int,kind:String)->Texture2D:
 var key="%d_%s"%[b,kind]
 if textures.has(key):return textures[key]
 var path=root_path+"portal_"+key+".png"
 var tex:Texture2D=null
 if ResourceLoader.exists(path):tex=load(path) as Texture2D
 elif root_path.begins_with("res://Tools/"):
  # Staged isolated proof only; production resources are normally imported.
  var im=Image.load_from_file(path)
  if im!=null and not im.is_empty():tex=ImageTexture.create_from_image(im)
 if tex==null or tex.get_size()!=Vector2(384,288):return null
 textures[key]=tex;return tex
func _draw(canvas,packet:Dictionary):
 var tex=_texture(int(packet.biome),str(packet.kind))
 if tex==null:return false
 var f:int=packet.frame
 var center:Vector2=packet.center
 var col:Color=PALETTE[packet.biome]
 # Native glow is a lighting accent only. Aperture shape, rim, particles and
 # every interior motion are completely separate authored raster cels.
 if canvas.get("art")!=null:
  var strength:float=.15+float(f)*.055 if packet.kind=="open" else .72
  canvas.art.glow(center+Vector2(0,-15),col,strength,32)
 var dst=Rect2((center-PIVOT).round(),CELL)
 var src=Rect2(Vector2(f%4,floori(float(f)/4.))*CELL,CELL)
 canvas.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
 packet["source"]=src;packet["target"]=dst;packet["texture"]=tex.resource_path
 return true
func draw_live(canvas,s:PackedFloat32Array,clock:float)->bool:
 trace_live=sample_live(s,clock)
 if trace_live.is_empty():return false
 return _draw(canvas,trace_live)
func draw_preview(canvas,s:PackedFloat32Array,origin:Vector2,clock:float)->bool:
 trace_preview=sample_preview(s,origin,clock)
 if trace_preview.is_empty():return false
 return _draw(canvas,trace_preview)
