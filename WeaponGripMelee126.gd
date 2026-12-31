extends "res://WeaponGrip126.gd"
## Active six-class melee: independent body + native 12×64 action weapon,
## exact primary / optional support hand patches from same cel.
const MELEE_GRIP_ROOT126="res://Artwork/HeroMeleeCels126/"
func _special_action_tex126(k:int)->Texture2D:
	return _attack_texture126(k)
func draw(k:int,pose:Dictionary,rig):
	if not pose.has("melee126_frame") or k<21 or k>26 or int(pose.get("melee126_weapon",-1))!=k:
		super(k,pose,rig)
		return
	var f=clampi(int(pose["melee126_frame"]),0,11)
	var hand=Vector2(pose.get("hand",Vector2.ZERO)).round()
	var d=Vector2(pose.get("weapon_dir",Vector2.RIGHT)).normalized()
	if d.length_squared()<.001:d=Vector2.RIGHT
	var a=angle_index(d)
	var body:Dictionary=rig.last_body
	var id=int(body.get("id",0))
	var view:String=rig.view_name(int(body.get("sector",2)))
	var weapon_tex=_special_action_tex126(k)
	if weapon_tex!=null:
		n.draw_texture_rect_region(weapon_tex,Rect2(hand-Vector2(32,32),Vector2(64,64)),_attack_rect126(f,a),Color.WHITE,false,true)
	else:
		weapon_tex=_weapon_atlas(k)
		if weapon_tex!=null:
			n.draw_texture_rect_region(weapon_tex,Rect2(hand-Vector2(32,32),Vector2(64,64)),Rect2((a%8)*64,int(a/8)*64,64,64),Color.WHITE,false,true)
		else:
			artist.weapon_at(hand,d,k)
	var behind=bool(pose.get("behind",false))
	last_draw091={"weapon":k,"hero":id,"view":view,"mode":"melee126","frame":f,"hand":hand,"angle":a,"behind":behind,"tip":tip(k,hand,d),"action_art":_special_action_tex126(k)!=null}
	if behind:rig.redraw_last_body()
	var key="%d:%s:%d:melee126"%[id,view,k]
	if not grip_textures.has(key):
		var path=MELEE_GRIP_ROOT126+"hero_%d_%s_%d_grip.png"%[id,view,k]
		if ResourceLoader.exists(path):grip_textures[key]=load(path)
	if grip_textures.has(key):
		var tex:Texture2D=grip_textures[key]
		var col:Color=body.get("color",Color.WHITE)
		n.draw_texture_rect_region(tex,Rect2(hand-Vector2(4,4),Vector2(9,9)),Rect2(f*9,0,9,9),col,false,true)
		if bool(pose.get("melee126_twohand",false)):
			var support=Vector2(pose.get("support_hand126",hand)).round()
			n.draw_texture_rect_region(tex,Rect2(support-Vector2(4,4),Vector2(9,9)),Rect2(f*9,9,9,9),col,false,true)
			last_draw091["support"]=support

