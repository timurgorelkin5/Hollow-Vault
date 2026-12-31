extends RefCounted

const HALL=preload("res://Threshold/Portal.png")
const CHOICES=preload("res://Threshold/Choices.png")
var game
var selected:=0
var age:=0.
var pulse:=0.
var fade:=0.
var leaving:=false
var exiting:=false

func _init(host):
	game=host
	prepare_dust()
	game.hub_backdrop05.hide()
	game.camera110.sync_context()
	game.input03.suppress_until_release()

func focus(index:int):
	if index==selected:return
	selected=index
	pulse=.24
	game.score113.sound.emit("select",-3.,4)

func handle(e):
	if leaving or exiting:return
	if game.ui03.settings_open:
		game.ui03.handle_input(e)
		return
	var cmd=game.input03.event_command(e)
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		for i in 3:
			if Rect2(68,183+i*39,204,33).has_point(e.position):
				focus(i)
				if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:activate()
				return
		return
	match cmd:
		"up":focus(posmod(selected-1,3))
		"down":focus(posmod(selected+1,3))
		"confirm":activate()
		"settings","pause":focus(1);activate()
		"fullscreen":game.ui03.change_setting(2)
		"mute":game.ui03.change_setting(1)

func activate():
	game.score113.sound.emit(["accept","press","back"][selected],-1.,4)
	game.input03.suppress_until_release()
	match selected:
		0:leaving=true
		1:game.ui03.open_settings()
		2:exiting=true

func tick(dt):
	age+=dt
	pulse=maxf(0.,pulse-dt)
	if leaving or exiting:
		fade=minf(1.,fade+dt/(.22 if exiting else .78))
		if fade>=1.:
			if exiting:game.get_tree().quit()
			else:
				game.hub_backdrop05.show()
				game.input03.suppress_until_release()
				game.title_reveal1219=.45
				game.title1219=null
	game.queue_redraw()

func draw():
	var f=int(age*12.)%48
	game.draw_texture_rect_region(HALL,Rect2(312,0,328,360),Rect2(f%8*344,floori(f/8.)*360,328,360))
	game.draw_texture_rect_region(CHOICES,Rect2(0,0,312,360),Rect2(0,selected*360,312,360))
	var waves=.5+.5*sin(age*3.)
	for d in [-1,1]:
		var y=199+selected*39
		var p=Vector2(170+d*115,y)
		game.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),Color(.74,1.,.9,.26+.5*waves))
		game.draw_rect(Rect2(170+d*(137+roundi(3*waves)),y,2,1),Color(1.,.86,.55,.3+.6*waves))
	if pulse>0.:game.draw_rect(Rect2(76,188+selected*39,188,23),Color(.66,1.,.9,pulse*.55))
	draw_dust()
	if game.input03.pad_connected1225():
		var controls=game.input03
		game.ui03._text(controls.hint("navigate")+"  ·  "+controls.hint("confirm")+" — выбор",170,337,9,Color("#d4c3a9"),270,true)
	if game.ui03.settings_open:game.ui03.draw_settings()
	var shade=maxf(1.-age*2.7,smoothstep(0.,1.,fade))
	if shade>0.:game.draw_rect(Rect2(0,0,640,360),Color(.022,.016,.042,shade))


# One shared radial sprite. Local RNG never consumes campaign randomness.
var glow1219:Texture2D
var dust1219:Array[Mote]=[]
class Mote:
	var base:Vector2
	var speed:float
	var drift:float
	var phase:float
	var flicker:float
	var radius:int
	var hue:Color
	var floating:bool
	var distant:bool

func prepare_dust():
	var bitmap=Image.create(15,15,false,Image.FORMAT_RGBA8)
	for y in 15:
		for x in 15:
			var r=Vector2(x-7,y-7).length()
			var opacity=1. if r==0. else .52*pow(maxf(0.,1.-r/7.),2.5)
			bitmap.set_pixel(x,y,Color(1.,1.,1.,opacity))
	glow1219=ImageTexture.create_from_image(bitmap)
	var rng=RandomNumberGenerator.new()
	rng.seed=122106
	for i in 650:
		var m=Mote.new()
		m.floating=i%5==0
		m.distant=i>=420
		m.base=Vector2(rng.randf_range(384.,554.),rng.randf_range(58.,201.)) if m.distant else Vector2(rng.randf_range(0.,640.),rng.randf_range(0.,360.))
		if m.distant and m.floating:
			var bearing=(m.base-Vector2(469.,139.)).angle()
			m.base=Vector2(469.,139.)+Vector2.from_angle(bearing)*52.
		m.phase=rng.randf_range(0.,TAU)
		m.speed=rng.randf_range(5.,15.) if m.distant else rng.randf_range(9.,34.)
		m.drift=rng.randf_range(2.,9.)
		m.flicker=rng.randf_range(.62,2.25)
		m.radius=rng.randi_range(1,2) if m.distant else (rng.randi_range(4,7) if i%3==0 else rng.randi_range(2,3))
		m.hue=Color("#b0fff4") if m.distant else (Color("#ffb965") if rng.randf()<.28 else Color("#81eceb"))
		dust1219.append(m)

func mote_position(m:Mote,seconds:float)->Vector2:
	var pos=m.base
	var wave=seconds*(.36+m.speed*.021)+m.phase
	pos.x+=m.drift*(sin(wave)+.38*sin(wave*1.72))
	if m.floating:
		pos.y+=m.drift*sin(wave*.79+m.phase)
	elif m.distant:
		pos.y=58.+fposmod(pos.y-58.+seconds*m.speed,143.)
	else:
		pos.y=fposmod(pos.y+seconds*m.speed,360.)
	return pos

func mote_light(m:Mote,p:Vector2,seconds:float)->float:
	var phase=seconds*m.flicker+m.phase
	var a=smoothstep(.03,.93,.5+.5*sin(phase))*(.82+.18*cos(phase*2.35))
	if m.distant:
		var d=p.distance_to(Vector2(469.,139.))
		return a*.86*smoothstep(32.,43.,d)*(1.-smoothstep(74.,89.,d))*smoothstep(0.,12.,201.-p.y)*smoothstep(0.,12.,p.y-58.)
	a*=smoothstep(0.,15.,minf(p.y,360.-p.y))
	# Keep the glyphs legible and soften the crossing into the button row.
	var title_edge=maxf(absf(p.x-170.)-134.,absf(p.y-100.)-52.)
	var buttons_edge=maxf(absf(p.x-170.)-103.,absf(p.y-238.)-57.)
	a*=lerpf(.08,1.,smoothstep(-2.,8.,minf(title_edge,buttons_edge)))
	return a*(.78 if m.radius>3 else .56)

func draw_dust():
	for m in dust1219:
		var p=mote_position(m,age)
		var a=mote_light(m,p,age)
		if a<.008:continue
		var tint=m.hue
		tint.a=a
		var size=2*m.radius+1
		game.draw_texture_rect(glow1219,Rect2(p.round()-Vector2.ONE*m.radius,Vector2(size,size)),false,tint)

