extends "res://WeaponGrip091.gd"
const HURT_GROOT118="res://Artwork/HeroHurt118/"
func draw(k:int,pose:Dictionary,rig):
	if not pose.has("hurt118_sample"):
		super(k,pose,rig)
		return
	if k<0 or k>=DATA.TIP.size():return
	var hand=Vector2(pose.get("hand",Vector2.ZERO)).round()
	var d=Vector2(pose.get("weapon_dir",Vector2.RIGHT)).normalized()
	if d.length_squared()<.001:d=Vector2.RIGHT
	var a=angle_index(d)
	var body:Dictionary=rig.last_body
	var id=int(body.get("id",0))
	var view:String=rig.view_name(int(body.get("sector",2)))
	var f=int(pose["hurt118_sample"])
	var weapon_tex=_weapon_atlas(k)
	if weapon_tex!=null:
		n.draw_texture_rect_region(weapon_tex,Rect2(hand-Vector2(32,32),Vector2(64,64)),Rect2((a%8)*64,int(a/8)*64,64,64),Color.WHITE,false,true)
	else:
		artist.weapon_at(hand,d,k)
	var behind=bool(pose.get("behind",false))
	last_draw091={"weapon":k,"hero":id,"view":view,"mode":"hurt118","frame":f,"hand":hand,"angle":a,"behind":behind,"tip":tip(k,hand,d)}
	if behind:rig.redraw_last_body()
	var key="%d:%s:hurt118"%[id,view]
	if not grip_textures.has(key):
		var path=HURT_GROOT118+"hero_%d_%s_grip.png"%[id,view]
		if ResourceLoader.exists(path):grip_textures[key]=load(path)
	if grip_textures.has(key):
		var tex:Texture2D=grip_textures[key]
		var col:Color=body.get("color",Color.WHITE)
		n.draw_texture_rect_region(tex,Rect2(hand-Vector2(4,4),Vector2(9,9)),Rect2(f*9,0,9,9),col,false,true)
