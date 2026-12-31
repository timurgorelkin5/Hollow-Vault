extends RefCounted
## Pixel-native bar sprites at 12 FPS. Every cel is 24×8 and has its own raster.
## Numerical clipping never depends on art frame; no stretch, no shader flicker.
const ATLAS=[
	preload("res://Artwork/Bars122/hp.png"),
	preload("res://Artwork/Bars122/armor.png"),
	preload("res://Artwork/Bars122/mana.png"),
	preload("res://Artwork/Bars122/dash.png"),
	preload("res://Artwork/Bars122/skill.png"),
	preload("res://Artwork/Bars122/ult0.png"),
	preload("res://Artwork/Bars122/ult1.png"),
	preload("res://Artwork/Bars122/ult2.png"),
	preload("res://Artwork/Bars122/ult3.png"),
	preload("res://Artwork/Bars122/ult4.png"),
	preload("res://Artwork/Bars122/boss.png"),
	preload("res://Artwork/Bars122/enemy.png"),
	preload("res://Artwork/Bars122/context.png"),
	preload("res://Artwork/Bars122/context_jade.png"),
	preload("res://Artwork/Bars122/charge.png"),
	preload("res://Artwork/Bars122/trail.png")
]
const HP:int=0
const ARMOR:int=1
const MANA:int=2
const DASH:int=3
const SKILL:int=4
const ULTIMATE:int=5
const BOSS:int=10
const ENEMY:int=11
const CONTEXT:int=12
const JADE:int=13
const CHARGE:int=14
const TRAIL:int=15
const WIDTH:int=24
const HEIGHT:int=8
const FPS:float=12.
const CEL_COUNT:int=12
const RIM=Color("#55474b")
const DARK=Color("#10131b")
const EDGE=Color("#292630")

static func frame_index122(seconds:float)->int:
	return posmod(floori(maxf(0.,seconds)*FPS),CEL_COUNT)

static func fill_pixels122(w:int,ratio:float)->int:
	# Round only once, on the shared logical pixel grid.
	if not is_finite(ratio):return 0
	return clampi(roundi(maxi(0,w)*clampf(ratio,0.,1.)),0,maxi(0,w))

static func tick_positions122(w:int,segments:int)->Array[int]:
	var out:Array[int]=[]
	var n:int=mini(maxi(0,segments),maxi(0,w))
	if n<=1:return out
	for j in range(1,n):
		var x:int=roundi(float(w)*float(j)/float(n))
		if x>0 and x<w and not out.has(x):out.append(x)
	return out

static func context_kind122(c:Color)->int:
	return JADE if c.g>c.r*1.04 and c.g>c.b*1.04 else CONTEXT

static func _cel122(kind:int,frame:int)->Rect2i:
	return Rect2i(Vector2i(posmod(frame,4)*WIDTH,floori(posmod(frame,CEL_COUNT)/4.)*HEIGHT),Vector2i(WIDTH,HEIGHT))

static func _strip122(host,p:Vector2,w:int,h:int,kind:int,frame:int,opacity:float):
	if w<=0 or h<=0 or opacity<=0.:return
	var id:int=clampi(kind,0,ATLAS.size()-1)
	var tex:Texture2D=ATLAS[id]
	var cel:Rect2i=_cel122(id,frame)
	var vy:int=0
	while vy<h:
		var sh:int=mini(HEIGHT,h-vy)
		var sy:int=clampi(floori(float(HEIGHT-sh)*.5),0,HEIGHT-sh)
		var x:int=0
		while x<w:
			var sw:int=mini(WIDTH,w-x)
			var source:=Rect2(Vector2(cel.position.x,cel.position.y+sy),Vector2(sw,sh))
			var target:=Rect2(p+Vector2(x,vy),Vector2(sw,sh))
			host.draw_texture_rect_region(tex,target,source,Color(1.,1.,1.,opacity),false,true)
			x+=sw
		vy+=sh

static func strip(host,p:Vector2,w:int,h:int,ratio:float,kind:int,opacity:float=1.,frame:int=-1):
	var f:int=frame_index122(Time.get_ticks_msec()/1000.) if frame<0 else posmod(frame,CEL_COUNT)
	_strip122(host,p.round(),fill_pixels122(w,ratio),h,kind,f,clampf(opacity,0.,1.))

static func draw(host,p:Vector2,w:float,h:float,ratio:float,kind:int=CONTEXT,segments:int=0,trail:float=-1.,opacity:float=1.,frame:int=-1):
	var origin:Vector2=p.round()
	var ww:int=maxi(1,roundi(w))
	var hh:int=maxi(1,roundi(h))
	var a:float=clampf(opacity,0.,1.)
	if a<=0.:return
	var f:int=frame_index122(Time.get_ticks_msec()/1000.) if frame<0 else posmod(frame,CEL_COUNT)
	if hh<=2:
		host.draw_rect(Rect2(origin,Vector2(ww,hh)),Color(DARK,.85*a))
		_strip122(host,origin,fill_pixels122(ww,ratio),hh,kind,f,a)
		return
	var inset:int=2 if hh>=9 else 1
	var inner_w:int=maxi(1,ww-inset*2)
	var inner_h:int=maxi(1,hh-inset*2)
	var inner:Vector2=origin+Vector2(inset,inset)
	var rim:Color=RIM if kind in [HP,BOSS,ENEMY] else Color("#4c4a52")
	# Stepped 1px contour, no rectangular backing behind the surrounding UI.
	if ww>=7 and hh>=6:
		host.draw_rect(Rect2(origin+Vector2(1,0),Vector2(ww-2,hh)),Color(DARK,.9*a))
		host.draw_rect(Rect2(origin+Vector2(0,1),Vector2(ww,hh-2)),Color(DARK,.9*a))
		host.draw_rect(Rect2(origin+Vector2(1,0),Vector2(ww-2,1)),Color(rim,.88*a))
		host.draw_rect(Rect2(origin+Vector2(1,hh-1),Vector2(ww-2,1)),Color(EDGE,.92*a))
		host.draw_rect(Rect2(origin+Vector2(0,1),Vector2(1,hh-2)),Color(rim,.84*a))
		host.draw_rect(Rect2(origin+Vector2(ww-1,1),Vector2(1,hh-2)),Color(rim.darkened(.18),.84*a))
	else:
		host.draw_rect(Rect2(origin,Vector2(ww,hh)),Color(DARK,.90*a))
		host.draw_rect(Rect2(origin,Vector2(ww,hh)),Color(rim,.82*a),false,1.)
	if inset==2:
		host.draw_rect(Rect2(origin+Vector2(1,1),Vector2(ww-2,1)),Color("#28232a",.8*a))
		host.draw_rect(Rect2(origin+Vector2(1,hh-2),Vector2(ww-2,1)),Color("#1c1821",.9*a))
	host.draw_rect(Rect2(inner,Vector2(inner_w,inner_h)),Color("#211d28",.88*a))
	var actual:int=fill_pixels122(inner_w,ratio)
	var delayed:int=fill_pixels122(inner_w,maxf(ratio,trail))
	if delayed>actual:_strip122(host,inner+Vector2(actual,0),delayed-actual,inner_h,TRAIL,f,.85*a)
	_strip122(host,inner,actual,inner_h,kind,f,a)
	# Exact fractional ticks never animate or move with the fill artwork.
	var ticks:Array[int]=tick_positions122(inner_w,segments)
	for j in range(ticks.size()):
		var x:int=ticks[j]
		if kind in [HP,ARMOR] or (kind==BOSS and segments%2==0 and j+1==segments/2):
			host.draw_rect(Rect2(inner+Vector2(x,0),Vector2(1,inner_h)),Color("#15141d",.93*a))
		else:
			host.draw_rect(Rect2(inner+Vector2(x,0),Vector2(1,1)),Color("#211924",.90*a))
			if inner_h>2:host.draw_rect(Rect2(inner+Vector2(x,inner_h-1),Vector2(1,1)),Color("#211924",.90*a))
	# Short worn notches at both ends stay within the bar itself.
	if inset==2 and ww>=24:
		var cap:=Color("#8d745e") if kind in [HP,BOSS] else Color("#65717a")
		for x in [origin.x+1.,origin.x+ww-2.]:
			host.draw_rect(Rect2(x,origin.y+2.,1.,hh-4.),Color(cap,.68*a))
