extends RefCounted
## Pixel-exact weapon anchor/occlusion renderer. Weapon placed at real grip pivot,
## body or back side occludes blade, and actual frame's hand pixels clench above handle.
const DATA=preload("WeaponGrip091Frames.gd")
const WROOT="res://Artwork/WeaponCels091/"
const HROOT="res://Artwork/HeroGrip091/"
var n:Node2D
var artist
var weapon_textures:Dictionary={}
var grip_textures:Dictionary={}
var last_draw091:Dictionary={}
func _init(canvas:Node2D,art_ref):
    n=canvas;artist=art_ref
func supply_weapon(id:int,t:Texture2D):
    weapon_textures[id]=t
func supply_patch(key:String,t:Texture2D):
    grip_textures[key]=t
func _weapon_atlas(k:int)->Texture2D:
    if weapon_textures.has(k):return weapon_textures[k]
    var path=WROOT+"weapon_%d.png"%k
    if not ResourceLoader.exists(path):return null
    var t:Texture2D=load(path)
    if t==null or t.get_size()!=Vector2(512,512):return null
    weapon_textures[k]=t
    return t
func _patch_atlas(id:int,view:String,mode:String)->Texture2D:
    var key=str(id)+":"+view+":"+mode
    if grip_textures.has(key):return grip_textures[key]
    var path=HROOT+"hero_%d_%s_%s.png"%[id,view,mode]
    if not ResourceLoader.exists(path):return null
    var t:Texture2D=load(path)
    if t==null:return null
    grip_textures[key]=t
    return t
func angle_index(d:Vector2)->int:
    return posmod(roundi(d.angle()/TAU*64.),64)
func tip(k:int,hand:Vector2,d:Vector2)->Vector2:
    if k<0 or k>=DATA.TIP.size():return hand
    return hand.round()+Vector2(DATA.TIP[k][angle_index(d)])
func _depth(key:String,f:int,a:int)->bool:
    if not DATA.DEPTH.has(key):return false
    var words=DATA.DEPTH[key]
    if f<0 or f>=words.size():return false
    var encoded:Vector2i=words[f]
    return (((encoded.x if a<32 else encoded.y) >> (a%32)) & 1)!=0
func draw(k:int,pose:Dictionary,rig):
    if k<0 or k>=DATA.TIP.size() or pose.is_empty():return
    var hand=Vector2(pose.get("hand",Vector2.ZERO)).round()
    var d=Vector2(pose.get("weapon_dir",Vector2.RIGHT)).normalized()
    if d.length_squared()<.001:d=Vector2.RIGHT
    var a=angle_index(d)
    var body:Dictionary=rig.last_body
    var id=int(body.get("id",0))
    var sector=int(body.get("sector",pose.get("sector",2)))
    var view:String=rig.view_name(sector)
    var roll=int(pose.get("roll09_frame",-1))
    var mode="roll" if roll>=0 else "body"
    var f=roll if roll>=0 else int(body.get("frame",0))
    var key=str(id)+":"+view+":"+mode
    var weapon_tex=_weapon_atlas(k)
    if weapon_tex!=null:
        # The baked cell's exact anchor (32,32) is the original grip pixel,
        # not the texture top-left or approximate center of the hilt.
        n.draw_texture_rect_region(weapon_tex,Rect2(hand-Vector2(32,32),Vector2(64,64)),Rect2((a%8)*64,int(a/8)*64,64,64),Color.WHITE,false,true)
    else:
        artist.weapon_at(hand,d,k)
    var behind=bool(pose.get("behind",false)) or _depth(key,f,a)
    last_draw091={"weapon":k,"hero":id,"view":view,"mode":mode,"frame":f,"hand":hand,"angle":a,"behind":behind,"tip":tip(k,hand,d)}
    if behind:rig.redraw_last_body()
    # Overlay the exact actual hand pixels (not recolored fake glove). On the
    # near side fingers are now in front of the handle; on the far side the torso remains occluding.
    var tex=_patch_atlas(id,view,mode)
    if tex!=null:
        var cols=10 if mode=="roll" else 11
        var rect=Rect2((f%cols)*9,int(f/cols)*9,9,9)
        var col:Color=body.get("color",Color.WHITE)
        n.draw_texture_rect_region(tex,Rect2(hand-Vector2(4,4),Vector2(9,9)),rect,col,false,true)
