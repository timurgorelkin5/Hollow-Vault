extends RefCounted
# Death110: once per authentic native terminal attempt. Core state remains
# exactly the fatal state; only the 12fps body artwork + cinematic camera run.
const Frames=preload("res://HeroLife1212Frames.gd")
const VIEWS=["right","front_right","front","front_left","left","back_left","back","back_right"]
const FPS:float=12.0
const FALL_FRAMES:int=12
const DURATION:float=1.62
const CELL=Vector2(64,64)
const PIVOT=Vector2(32,40)
const SCREEN=Vector2(640,360)
const SHADER_CODE="""
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 focus_uv=vec2(0.5);
uniform float zoom=1.0;
uniform float edge_dim=0.0;
uniform float ending=0.0;
void fragment() {
	vec2 native_size=vec2(640.0,360.0);
	vec2 visible_size=native_size/max(1.0,zoom);
	vec2 crop=clamp(focus_uv*native_size-visible_size*0.5,vec2(0.0),native_size-visible_size);
	// A nearest-native-pixel crop; no fractional source interpolation,
	// no stretched player art, no sampled black edge beyond the viewport.
	vec2 pixel=floor(crop+SCREEN_UV*visible_size)+vec2(0.5);
	pixel=clamp(pixel,vec2(0.5),native_size-vec2(0.5));
	vec3 col=texture(screen_tex,pixel/native_size).rgb;
	vec2 screen_p=(SCREEN_UV-vec2(0.5))*vec2(1.25,1.0);
	float vignette=smoothstep(0.20,0.72,length(screen_p))*edge_dim;
	col=mix(col,col*vec3(0.53,0.46,0.60),vignette);
	col=mix(col,vec3(0.043,0.045,0.063),ending);
	COLOR=vec4(col,1.0);
}
"""
var game:Node2D
var overlay:CanvasLayer
var screen_rect:ColorRect
var mat:ShaderMaterial
var textures:Dictionary={}
var prepared_hero:int=-1
var started:bool=false
var active:bool=false
var completed:bool=false
var age:float=0.0
var frame:int=0
var hero:int=0
var sector:int=0
var weapon:int=-1
var p=Vector2.ZERO
var aim=Vector2.RIGHT
var fatal_serial:int=-1
var start_count:int=0
var zoom:float=1.0
var focus=Vector2(.5,.5)
var last_draw:Dictionary={}

func _init(host:Node2D):
	game=host
	overlay=CanvasLayer.new()
	overlay.layer=20
	game.add_child(overlay)
	screen_rect=ColorRect.new()
	screen_rect.name="DeathCinematic110"
	screen_rect.position=Vector2.ZERO
	screen_rect.size=SCREEN
	screen_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen_rect.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var sh=Shader.new()
	sh.code=SHADER_CODE
	mat=ShaderMaterial.new()
	mat.shader=sh
	screen_rect.material=mat
	overlay.add_child(screen_rect)
	screen_rect.hide()

func prepare_hero(id:int):
	id=clampi(id,0,4)
	if prepared_hero==id:return
	textures.clear()
	prepared_hero=id
	for view in VIEWS:
		var path="res://Artwork/HeroLife1212/hero_%d_%s_death.png"%[id,view]
		if not ResourceLoader.exists(path):continue
		var tex=load(path) as Texture2D
		if tex!=null and tex.get_size()==Vector2(768,64):textures[view]=tex

func reset():
	started=false;active=false;completed=false;age=0.0;frame=0
	fatal_serial=-1;start_count=0;last_draw.clear()
	zoom=1.0;focus=Vector2(.5,.5)
	if is_instance_valid(screen_rect):screen_rect.hide()

func begin(s:PackedFloat32Array):
	if started or s.size()<40 or s[20]<=0.0 or game.menu:return
	started=true;active=true;completed=false
	start_count+=1;age=0.0;frame=0
	p=Vector2(s[0],s[1]).round()
	hero=clampi(int(s[24]),0,4)
	prepare_hero(hero)
	weapon=int(s[14+clampi(int(s[16]),0,1)])
	aim=game.direction.normalized()
	if aim.length_squared()<.001:aim=Vector2.RIGHT
	sector=posmod(roundi(aim.angle()/(PI*.25)),8)
	# Freeze the last actual character projection, not a random new view.
	if game.fx!=null and game.fx.hero07!=null:sector=posmod(game.fx.hero07.facing_sector,8)
	fatal_serial=int(s[39])
	if game.camera110!=null:
		game.camera110.set_world_zoom122(1.)
		game.camera110.reset_motion()
	if game.input03!=null:game.input03.suppress_until_release()
	_install_view()

func observe(s:PackedFloat32Array):
	if s.size()>=40 and s[20]>0.0 and not started:begin(s)

func _install_view():
	var zoom_progress=smoothstep(0.0,.76,age)
	zoom=lerpf(1.0,2.25,zoom_progress)
	# The source crop is clamped by the shader: no border when dying right
	# beside a wall. Center target interpolates so the first frame is exact.
	focus=Vector2(.5,.5).lerp(p/SCREEN,zoom_progress)
	mat.set_shader_parameter("zoom",zoom)
	mat.set_shader_parameter("focus_uv",focus)
	mat.set_shader_parameter("edge_dim",.66*smoothstep(.12,1.12,age))
	mat.set_shader_parameter("ending",.56*smoothstep(1.30,DURATION,age))
	screen_rect.show()

func tick(dt:float)->bool:
	if game.menu:
		if started:reset()
		return false
	if not started and game.state.size()>=40 and game.state[20]>0.0:begin(game.state)
	if not active:return false
	var d=clampf(dt,0.0,.10)
	age=minf(DURATION,age+d)
	frame=clampi(floori(age*FPS+.00001),0,FALL_FRAMES-1)
	# Previously emitted particles settle. No physics step, no HP, no action
	# timers or enemy AI; the existing terminal record stays once-per-attempt.
	if game.fx!=null:game.fx._update_particles(d)
	if age+0.00001>=DURATION:
		active=false;completed=true;frame=FALL_FRAMES-1
		screen_rect.hide()
		if game.input03!=null:game.input03.suppress_until_release()
		return false
	_install_view()
	return true

func draw_body()->bool:
	if not started or game.state.size()<40 or game.state[20]<=0.0:return false
	var view=VIEWS[sector]
	var tex:Texture2D=textures.get(view)
	if tex==null:return false
	var f=frame if active else FALL_FRAMES-1
	var stretch=smoothstep(3.0,10.0,float(f))
	var length=lerpf(7.0,16.0,stretch)
	var height=lerpf(2.0,4.0,stretch)
	# Ground shadow expands as independent body parts reach the floor.
	for yy in range(-4,5):
		if absf(float(yy))>height:continue
		var r=roundf(length*sqrt(maxf(0.0,1.0-pow(float(yy)/maxf(1.0,height),2.0))))
		game.draw_rect(Rect2(p.x-r,p.y+5+yy,r*2+1,1),Color(0,0,0,.24))
	# Keep the already-authored equipped weapon at its exact hand pivot
	# until the hand opens. It then drops beside the hero for presentation,
	# not as a new pickup nor an altered combat/inventory object.
	var hands:Array=Frames.HAND[str(hero)+":"+view+":death"]
	var grip=p+Vector2(hands[f])
	var release=smoothstep(2.0,8.0,float(f))
	var away=Vector2.from_angle(float(sector)*PI*.25)
	if away.length_squared()<.001:away=Vector2.RIGHT
	var dropped=(p+away*16.0+Vector2(0,7)).clamp(Vector2(37,69),Vector2(603,316))
	var weapon_p=grip.lerp(dropped,release).round()
	var wd=Vector2.from_angle(lerp_angle(aim.angle(),0.1 if away.x>=0.0 else PI-.1,release))
	if weapon>=0 and weapon<game.WEAPONS.size():
		var wt:Texture2D=game.fx.weapon_grip091._weapon_atlas(weapon) if game.fx!=null else null
		if wt!=null:
			var a=posmod(roundi(wd.angle()/TAU*64.0),64)
			game.draw_texture_rect_region(wt,Rect2(weapon_p-Vector2(32,32),CELL),Rect2((a%8)*64,floori(float(a)/8.0)*64,64,64),Color.WHITE,false,true)
		else:game.art.weapon_at(weapon_p,wd,weapon)
	var src=Rect2(f*64,0,64,64)
	var dst=Rect2(p-PIVOT,CELL)
	game.draw_texture_rect_region(tex,dst,src,Color(1.05,1.05,1.05),false,true)
	last_draw={"hero":hero,"view":view,"frame":f,"source":src,"target":dst,"anchor":p,
		"weapon_grip":weapon_p,"weapon_released":f>=8,"zoom":zoom,"fatal_serial":fatal_serial}
	return true

