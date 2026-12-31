extends "res://RushHub09.gd"
# Resting NPC poses are independent from the controllable avatar. Combat and
# menu input are unchanged; current right-click still uses real sprite bounds.
const Rest10=preload("res://RefugeNPC10.gd")
const Portal10=preload("res://RefugePortal010.gd")
var resting10:RefCounted
func _init(host,painter,controls,background):
	super(host,painter,controls,background)
	resting10=Rest10.new(host)
func _station_sort_y(id:int)->float:
	if resting10==null or not resting10.has_pose(id):return super._station_sort_y(id)
	return resting10.pose_rect(id).position.y+(36.0 if id==0 else 39.0)
func _station(id:int,t:float):
	if resting10==null or not resting10.has_pose(id):
		super._station(id,t);return
	var p:Vector2=Backdrop.STATIONS[id]
	resting10.draw_pose(id,t)
	# Keep names and selection below the furniture; a large glowing ring would
	# obscure the bed, tools and subtle hand motions in the new refuge.
	var label_y=p.y+43 if id==3 else p.y+27
	_txt(game.NAMES[id],p.x,label_y,11,GOLD if game.hero==id else INK,96,true)
	_txt(game.ROLES[id]+(" · ВЫБРАН" if game.hero==id else ""),p.x,label_y+11,8,JADE if game.hero==id else FAINT,117,true)
func select_hero_at09(local_pos:Vector2)->bool:
	if loading or card>=0 or game.ui03.settings_open or game.ui03.records_open:return false
	var id=resting10.hit_test(local_pos) if resting10!=null else -1
	if id<0:return super.select_hero_at09(local_pos)
	game.hero=id
	_open_card(id)
	input.suppress_until_release()
	return true

# The approved refuge already contains both carved gates. Draw only the
# animated apertures on the room artwork, never the older geometric arch.
func _portal(t:float):
	Portal10.draw_main(game,art,t,near_portal)
	Portal10.draw_rush(game,art,t,near_rush09)
	_txt("ВРАТА В ГЛУБИНЫ",320,106,10,GOLD,165,true)
	_txt("БИТВЫ С БОССАМИ",407,120,9,RUSH_GOLD09,116,true)
