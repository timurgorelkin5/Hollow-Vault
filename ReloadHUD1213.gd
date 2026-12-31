extends RefCounted
## Pure HUD observer. Native state[31] is remaining accepted reload time;
## weapon_stats110()[5] is the exact current relic-modified native duration.
const ATLAS=preload("res://Artwork/ReloadHUD1213/reload_strip.png")
const CELL=Vector2(66,2)
const FRAMES=12
var slot:int=-1
var weapon:int=-1
var rank:int=-1
var total:float=0.
var previous_left:float=0.
var trace:Dictionary={}
func reset():
	slot=-1;weapon=-1;rank=-1;total=0.;previous_left=0.;trace.clear()
func sample(s:PackedFloat32Array,core,ammo:PackedInt32Array,cd:PackedFloat32Array)->Dictionary:
	# Zero remaining, charge-up only, empty slot, and invalid native packet
	# never create a decorative or fictitious reload bar.
	if core==null or s.size()<32 or not is_finite(s[31]) or s[31]<=0. or ammo.size()<10 or cd.size()<2:
		reset();return {}
	var sl=int(s[16])
	if sl<0 or sl>1 or int(ammo[sl*5+4]) not in [2,3,4] or int(ammo[sl*5+1])<=0:
		reset();return {}
	var id=int(s[14+sl]);var grade=int(cd[sl]);var left=float(s[31])
	if id<0:
		reset();return {}
	# Cache the actual initial duration across the current native reload so
	# a newly acquired modifier cannot jump progress mid-operation. A new
	# reload or native slot/weapon identity change refreshes the denominator.
	if total<=0. or sl!=slot or id!=weapon or grade!=rank or left>previous_left+.0001:
		var stats:PackedFloat32Array=core.weapon_stats110(id,grade)
		if stats.size()<6 or not is_finite(stats[5]) or stats[5]<=0.:
			reset();return {}
		total=maxf(maxf(.16,stats[5]),left)
		slot=sl;weapon=id;rank=grade
	previous_left=left
	var ratio=clampf(1.-left/maxf(.16,total),0.,1.)
	return {"slot":slot,"weapon":weapon,"duration":total,"remaining":left,"ratio":ratio,"frame":clampi(floori(ratio*float(FRAMES)),0,FRAMES-1)}
func draw(host,at:Vector2,packet:Dictionary):
	trace.clear()
	if packet.is_empty():return
	var f=clampi(int(packet.get("frame",0)),0,FRAMES-1)
	var src=Rect2(f*CELL.x,0,CELL.x,CELL.y)
	var dst=Rect2(at.round(),CELL)
	host.draw_texture_rect_region(ATLAS,dst,src,Color.WHITE,false,true)
	trace=packet.duplicate()
	trace["source"]=src;trace["target"]=dst
