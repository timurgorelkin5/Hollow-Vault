extends RefCounted
# Hollow Vault's original native pixel-art UI. Small raster corners, patina
# and grain are authored at 1 logical pixel and copied, never stretched.
# This script draws artwork only; all gameplay/menu input stays with host.
const INK=Color("#eee3cd")
const MUTED=Color("#b9ab97")
const GOLD=Color("#dbb879")
const LINE=Color("#846749")
const JADE=Color("#c1d5b3") # semantic success / current position, not button fill
const DANGER=Color("#e79b91")
const TILE=32
const Bars122=preload("res://Bars122.gd")
const ATLAS=[
	preload("res://Artwork/UI101/stone.png"),
	preload("res://Artwork/UI101/inset.png"),
	preload("res://Artwork/UI101/button.png"),
	preload("res://Artwork/UI101/active.png"),
	preload("res://Artwork/UI101/disabled.png"),
	preload("res://Artwork/UI101/hud.png"),
	preload("res://Artwork/UI101/flat.png"),
	preload("res://Artwork/UI101/opaque.png")
]
const CORNER=[10,5,6,6,6,4,0,5]
static var _images:Dictionary={}
static var _textures:Dictionary={}
static var _dark_textures122:Dictionary={}

static func _copy_repeat(dst:Image,src:Image,area:Rect2i,target:Rect2i):
	if target.size.x<=0 or target.size.y<=0:return
	var y:int=0
	while y<target.size.y:
		var h:int=mini(area.size.y,target.size.y-y)
		var x:int=0
		while x<target.size.x:
			var w:int=mini(area.size.x,target.size.x-x)
			dst.blit_rect(src,Rect2i(area.position,Vector2i(w,h)),target.position+Vector2i(x,y))
			x+=w
		y+=h

static func _texture(w:int,h:int,style:int)->Texture2D:
	var key=Vector3i(w,h,style)
	if _textures.has(key):return _textures[key]
	if not _images.has(style):
		var im:Image=ATLAS[style].get_image()
		im.convert(Image.FORMAT_RGBA8)
		_images[style]=im
	var src:Image=_images[style]
	var c:int=CORNER[style]
	var dst:Image=Image.create(w,h,false,Image.FORMAT_RGBA8)
	dst.fill(Color.TRANSPARENT)
	if c==0:
		_copy_repeat(dst,src,Rect2i(0,0,TILE,TILE),Rect2i(0,0,w,h))
	else:
		var n:int=c+TILE
		_copy_repeat(dst,src,Rect2i(c,c,TILE,TILE),Rect2i(c,c,w-2*c,h-2*c))
		_copy_repeat(dst,src,Rect2i(c,0,TILE,c),Rect2i(c,0,w-2*c,c))
		_copy_repeat(dst,src,Rect2i(c,n,TILE,c),Rect2i(c,h-c,w-2*c,c))
		_copy_repeat(dst,src,Rect2i(0,c,c,TILE),Rect2i(0,c,c,h-2*c))
		_copy_repeat(dst,src,Rect2i(n,c,c,TILE),Rect2i(w-c,c,c,h-2*c))
		dst.blit_rect(src,Rect2i(0,0,c,c),Vector2i.ZERO)
		dst.blit_rect(src,Rect2i(n,0,c,c),Vector2i(w-c,0))
		dst.blit_rect(src,Rect2i(0,n,c,c),Vector2i(0,h-c))
		dst.blit_rect(src,Rect2i(n,n,c,c),Vector2i(w-c,h-c))
	var tex:Texture2D=ImageTexture.create_from_image(dst)
	# Width/height are normally stable; limit cache in case text changes size.
	if _textures.size()>=256:_textures.clear()
	_textures[key]=tex
	return tex

# Kind 0 = slate frame / inset selected by size; 1 = active amber selection;
# 2 = ordinary timber button; 3 = muted disabled; 4 = unobtrusive HUD plaque;
# 5 = unframed dark inset; 6 = opaque compact replacement (only over old text).
# Legacy tint's alpha remains meaningful; its old green RGB intentionally does not.
static func panel(host,r:Rect2,tint:Color=Color.WHITE,kind:int=0,opacity:float=1.0):
	var p:Vector2=r.position.round()
	var w:int=maxi(1,roundi(r.size.x));var h:int=maxi(1,roundi(r.size.y))
	var rr:Rect2=Rect2(p,Vector2(w,h))
	var alpha:float=clampf(tint.a*opacity,0.0,1.0)
	if alpha<=0.0:return
	if kind==4:
		dark_panel122(host,rr,0,alpha)
		return
	var style:int=0 if w>=110 and h>=85 else 1
	match kind:
		1:style=3
		2:style=2
		3:style=4
		4:style=5
		5:style=6
		6:style=7
	if mini(w,h)<2*CORNER[style]+2:style=5
	if mini(w,h)<2*CORNER[style]+2:
		host.draw_rect(rr,Color(.11,.085,.067,.83*alpha))
		host.draw_rect(rr,Color(LINE,.86*alpha),false,1)
		return
	host.draw_texture_rect(_texture(w,h,style),rr,false,Color(1.0,1.0,1.0,alpha))
	# Embossed gold tabs show actual keyboard/gamepad focus, not a second
	# translucent rectangle over the text. Compact corners are native pixels.
	if kind==1 and h>=17 and w>=45:
		var y:float=p.y+floorf(h*.5)
		for x in [p.x+4,p.x+w-5]:
			host.draw_rect(Rect2(x-1,y,3,1),Color(GOLD,.96*alpha))
			host.draw_rect(Rect2(x,y-1,1,3),Color(GOLD,.96*alpha))

static func shade(host,opacity:float=.50):
	host.draw_rect(Rect2(0,0,640,360),Color(.022,.016,.013,clampf(opacity,0.0,.76)))

static func focus(host,r:Rect2,accent:Color=GOLD):
	# A carved four-corner selection marker. Keep it aligned to the actual rect.
	var p:Vector2=r.position.round();var q:Vector2=(r.end-Vector2.ONE).round()
	var n:float=minf(5.0,minf(r.size.x,r.size.y)*.25)
	for k in [Vector2(p.x,p.y),Vector2(q.x,p.y),Vector2(p.x,q.y),Vector2(q.x,q.y)]:
		var sx:float=1.0 if k.x==p.x else -1.0
		var sy:float=1.0 if k.y==p.y else -1.0
		host.draw_line(k,k+Vector2(n*sx,0),accent,1)
		host.draw_line(k,k+Vector2(0,n*sy),accent,1)
		host.draw_rect(Rect2(k+Vector2(sx,sy),Vector2.ONE),Color(accent,.70))

static func rule(host,p0:Vector2,p1:Vector2,accent:Color=GOLD):
	var a:Vector2=p0.round();var b:Vector2=p1.round()
	host.draw_line(a+Vector2(0,1),b+Vector2(0,1),Color(.06,.04,.027,.88),1)
	host.draw_line(a,b,Color(accent,.45),1)
	for p in [a,b]:
		host.draw_rect(Rect2(p-Vector2(1,0),Vector2(3,1)),Color(accent,.80))
		host.draw_rect(Rect2(p-Vector2(0,1),Vector2(1,3)),Color(accent,.80))

static func title_rule(host,x:float,y:float,span:float=38):
	var d:float=maxf(8.0,span)
	rule(host,Vector2(x-d-5,y),Vector2(x-7,y),GOLD)
	rule(host,Vector2(x+7,y),Vector2(x+d+5,y),GOLD)
	host.draw_rect(Rect2(x-2,y,5,1),GOLD)
	host.draw_rect(Rect2(x-1,y-1,3,3),GOLD)
	host.draw_rect(Rect2(x,y,1,1),Color("#715134"))

static func bar(host,p:Vector2,w:float,h:float,ratio:float,c:Color):
	Bars122.draw(host,p,w,h,ratio,Bars122.context_kind122(c),0,-1.,c.a)

static func map_tile(host,r:Rect2,kind_color:Color,known:bool,is_current:bool,selected:bool):
	# The caller already darkens unexplored rooms. Preserve that semantic contrast.
	var col:Color=kind_color.darkened(.12) if known else kind_color.lightened(.11)
	host.draw_rect(r,Color(col,.88))
	host.draw_rect(r,Color("#211b15"),false,1)
	host.draw_rect(r.grow(-1),Color(kind_color.lightened(.25),.80 if known else .62),false,1)
	# Small worn beveled edge; map semantic colors remain legible.
	host.draw_line(r.position+Vector2(3,2),r.position+Vector2(r.size.x-4,2),Color(kind_color.lightened(.26),.74 if known else .50),1)
	if is_current:focus(host,r.grow(-2),JADE)
	if selected:focus(host,r.grow(2),GOLD)


# Quiet native pixel-art iron/charcoal surfaces. The field intentionally remains
# transparent so dungeon stone and warm lamps are visible behind the UI.
# 0 = HUD plate, 1 = selected, 2 = disabled, 3 = pause shell, 4 = button,
# 5 = exit action (muted wine rather than a bright warning rectangle).
static func _dark_texture122(w:int,h:int,style:int)->Texture2D:
	var key:=Vector3i(w,h,style)
	if _dark_textures122.has(key):return _dark_textures122[key]
	var im:=Image.create(w,h,false,Image.FORMAT_RGBA8)
	im.fill(Color.TRANSPARENT)
	var fill:=Color("#11151d")
	var rim:=Color("#44434b")
	var top:=Color("#68606a")
	var low:=Color("#0c0d13")
	var alpha:float=.77
	match style:
		1:fill=Color("#202026");rim=Color("#756653");top=Color("#9b8060");alpha=.82
		2:fill=Color("#13151a");rim=Color("#35383e");top=Color("#4d4e54");alpha=.66
		3:fill=Color("#141318");rim=Color("#4e4648");top=Color("#65574f");alpha=.88
		4:fill=Color("#19191e");rim=Color("#514b4c");top=Color("#625751");alpha=.77
		5:fill=Color("#241b20");rim=Color("#68494a");top=Color("#865a56");alpha=.80
	var cut:int=3 if style==3 else 2
	for y in range(h):
		for x in range(w):
			var ex:int=mini(x,w-1-x)
			var ey:int=mini(y,h-1-y)
			if ex+ey<cut:continue
			var distance:int=mini(ex,ey)
			var color:Color=fill
			var grain:int=posmod(x*19+y*13+(x*y)%17,31)
			if distance==0:
				color=top if y==0 or x==0 else rim.darkened(.28)
				color.a=.86
			elif distance==1:
				color=rim if y<=1 or x<=1 else low
				color.a=.84
			elif distance==2:
				color=fill.lightened(.025) if y==2 else fill.darkened(.17)
				color.a=alpha
			else:
				var patina:float=.045 if grain==0 else (-.065 if grain==1 else 0.)
				color=fill.lightened(patina) if patina>0. else fill.darkened(-patina)
				color.a=alpha
			im.set_pixel(x,y,color)
	# Tiny aged metal pins remain confined to the corners, not the content.
	if w>=30 and h>=16:
		for p in [Vector2i(3,3),Vector2i(w-4,3),Vector2i(3,h-4),Vector2i(w-4,h-4)]:
			im.set_pixelv(p,Color(top,.62))
	var tex:=ImageTexture.create_from_image(im)
	if _dark_textures122.size()>=128:_dark_textures122.clear()
	_dark_textures122[key]=tex
	return tex

static func dark_panel122(host,r:Rect2,style:int=0,opacity:float=1.):
	var p:Vector2=r.position.round()
	var w:int=maxi(1,roundi(r.size.x))
	var h:int=maxi(1,roundi(r.size.y))
	var rr:=Rect2(p,Vector2(w,h))
	var alpha:float=clampf(opacity,0.,1.)
	if mini(w,h)<7:
		host.draw_rect(rr,Color(.07,.08,.105,.76*alpha))
		return
	host.draw_texture_rect(_dark_texture122(w,h,style),rr,false,Color(1.,1.,1.,alpha))
	if style==1:
		# Dim, engraved amber ticks indicate focus without recoloring the plaque.
		var c:=Color("#b39770")
		var mid:float=p.y+floorf(h*.5)
		for x in [p.x+4.,p.x+w-5.]:
			host.draw_rect(Rect2(x,mid-3.,1.,7.),Color(c,.85*alpha))
			host.draw_rect(Rect2(x-1.,mid,3.,1.),Color(c,.85*alpha))

static func pause_shade122(host,opacity:float=.38):
	host.draw_rect(Rect2(0,0,640,360),Color(.014,.019,.027,clampf(opacity,0.,.70)))
