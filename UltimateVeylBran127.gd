extends RefCounted
## Original native pixel cels for only Veyl radial stasis (k20) and Bran
## radial barrier/impact (k21). Does not touch floor art or directional
## bullet-cut traces. Native stride8 life, area radius & origin authoritative.
const ROOT127="res://Artwork/UltimateCombat127/"
const FPS127=12.
const SPECS127={
	30:["veyl_charge_30",89,4],
	47:["veyl_pulse_47",123,8],
	76:["veyl_pulse_76",181,8],
	94:["veyl_pulse_94",217,8],
	108:["veyl_pulse_108",245,8],
	114:["veyl_pulse_114",257,8],
	43:["bran_charge_43",115,6],
	102:["bran_shockwave_102",233,8]
}
var n:Node2D
var textures127:Dictionary={}
var last_draw127:Dictionary={}
func _init(canvas:Node2D):
	n=canvas
func _key127(k:int,p:Vector2,q:Vector2,amount:float)->int:
	if p.distance_squared_to(q)>.2:return -1
	var radius=roundi(amount)
	if absf(amount-float(radius))>.25:return -1
	if k==20 and radius in [30,47,76,94,108,114]:return radius
	if k==21 and radius in [43,102]:return radius
	return -1
func _atlas127(radius:int)->Texture2D:
	if not SPECS127.has(radius):return null
	if textures127.has(radius):return textures127[radius]
	var spec=SPECS127[radius]
	var path=ROOT127+str(spec[0])+".png"
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	var cell=int(spec[1]);var count=int(spec[2])
	if tex==null or tex.get_size()!=Vector2(cell*4,cell*ceili(float(count)/4.)):return null
	textures127[radius]=tex
	return tex
func prepare():
	for radius in SPECS127.keys():_atlas127(radius)
func frame_for127(radius:int,life:float,total:float)->int:
	if not SPECS127.has(radius) or life<=0. or total<=0.:return -1
	var elapsed=clampf(total-life,0.,total)
	return clampi(floori(elapsed*FPS127+.00001),0,int(SPECS127[radius][2])-1)
func draw_packet(k:int,p:Vector2,q:Vector2,life:float,total:float,amount:float)->bool:
	var radius=_key127(k,p,q,amount)
	if radius<0 or life<=0. or total<=0. or not p.is_finite():return false
	var tex=_atlas127(radius)
	if tex==null:return false
	var f=frame_for127(radius,life,total)
	if f<0:return false
	var cell=int(SPECS127[radius][1])
	var pivot=(cell-1)/2.
	var source=Rect2((f%4)*cell,floori(float(f)/4.)*cell,cell,cell)
	var target=Rect2(p.round()-Vector2(pivot,pivot),Vector2(cell,cell))
	# Exact pixel grid: source and destination sizes identical. Each native
	# radius has its own original raster bank; no scaling/rotation/tweened art.
	n.draw_texture_rect_region(tex,target,source,Color.WHITE,false,true)
	last_draw127={"type":k,"radius":radius,"frame":f,"elapsed":total-life,"source":source,"target":target,"origin":p.round(),"bank":SPECS127[radius][0]}
	return true
