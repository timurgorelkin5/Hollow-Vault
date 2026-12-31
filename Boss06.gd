extends RefCounted
## Native 1:1 integer-pixel, phase-specific articulated boss atlas renderer.
## Combat logic remains entirely in Rust. This visual observer only reads facts.
const STEPS=8
const ROOT="res://Artwork/BossCels06/"
var node:Node2D
var textures:Dictionary={}
var biome=-1
var phase=-1
var last_cool=-1.0
var strike_age=100.0
var transition_age=100.0
var was_active=false
var was_warning=false
var near_shots=0
var t=0.0
var frame_now=0
var action_now="idle"
var live_hazards=PackedFloat32Array()
func _init(n:Node2D):
	node=n
func reset():
	biome=-1;phase=-1;last_cool=-1.0;strike_age=100.0;transition_age=100.0;was_active=false;was_warning=false;near_shots=0;action_now="idle";frame_now=0
func supply(b:int,ph:int,texture:Texture2D):
	# Read-only injected atlas used by offline visual validation.
	textures[Vector2i(b,ph)]=texture
func _atlas(b:int,ph:int)->Texture2D:
	var key=Vector2i(b,ph)
	if textures.has(key):return textures[key]
	var path=ROOT+"boss_%d_phase%d.png"%[b,ph]
	if not ResourceLoader.exists(path):return null
	var tex:Texture2D=load(path)
	if tex==null or tex.get_width()%8!=0 or tex.get_height()%4!=0:return null
	textures[key]=tex
	return tex
func _related(b:int,k:int,p:Vector2,q:Vector2)->bool:
	if k==18:return q.distance_squared_to(p)<3000.0
	if k==17:return q.distance_squared_to(p)<2400.0
	if b<4:
		return k in [[4,5,6],[1,7,8],[2,9,10,11],[3,12,13,14]][b]
	return k>=25+(b-4)*3 and k<=(44 if b==9 else 27+(b-4)*3)
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
	var d=clampf(dt,0.0,.10);t+=d
	strike_age+=d;transition_age+=d
	live_hazards=hazards
	if s.size()<9:return
	var b=int(s[8]);var at=-1
	for i in range(0,a.size()-7,8):
		if a[i+5]>0:at=i;break
	if at<0:
		if biome>=0:reset()
		return
	var ph=2 if a[at+3]<=a[at+4]*.5 else 1
	var p=Vector2(a[at],a[at+1])
	var change=biome==b and phase>0 and phase!=ph
	if biome!=b:
		reset();biome=b;phase=ph
	elif change:
		phase=ph;transition_age=0.0;strike_age=100.0
	var warn=false;var active=false;var progress=0.0;var transition=change
	for i in range(0,hazards.size()-11,12):
		var k=int(hazards[i]);var q=Vector2(hazards[i+2],hazards[i+3]);var wl=hazards[i+8];var wt=hazards[i+9];var al=hazards[i+10]
		if not _related(b,k,p,q):continue
		if k==18:
			transition=transition or (wl>0.0 and transition_age>90.0)
			continue
		if wl>0.0:
			warn=true;progress=maxf(progress,clampf(1.0-wl/maxf(.01,wt),0,1))
		elif al>0.0:active=true
	# A projectile born next to the boss is another genuine attack signal,
	# particularly for volleys that leave no persistent hazard. Count only
	# hostile shots and do not infer a strike from projectiles elsewhere.
	var born_count=0
	for j in range(0,shots.size()-5,6):
		if shots[j+4]>0 and Vector2(shots[j],shots[j+1]).distance_squared_to(p)<1600.0:born_count+=1
	var new_shot=born_count>near_shots
	near_shots=born_count
	# Cooldown jumps are native attack completion even when the attack spawns
	# only bullets, whereas persistent damage zones do not continually restart strikes.
	var cool=a[at+7]
	var new_attack=(active and not was_active) or (last_cool>=0.0 and cool>last_cool+.14) or (new_shot and strike_age>.42)
	if was_warning and not warn and active:new_attack=true
	if new_attack and not change:strike_age=0.0
	if transition:transition_age=0.0
	last_cool=cool;was_active=active;was_warning=warn
	if transition_age<.58:
		action_now="transition";frame_now=28+clampi(int(transition_age/.58*4),0,3)
	elif strike_age<.25:
		action_now="strike";frame_now=20+clampi(int(strike_age/.25*4),0,3)
	elif warn:
		action_now="windup";frame_now=16+clampi(int(progress*4),0,3)
	elif strike_age<.62:
		action_now="recovery";frame_now=24+clampi(int((strike_age-.25)/.37*4),0,3)
	elif a[at+6]>.025:
		action_now="hit";frame_now=28+clampi(int((1.0-clampf(a[at+6]/.15,0,1))*4),0,3)
	else:
		action_now="idle";frame_now=posmod(int(t*7.5),STEPS)
func pose_for(b:int,rec:Dictionary)->int:
	if action_now!="idle":return clampi(frame_now,16,31)
	if bool(rec.get("moving",false)):
		return 8+posmod(int(floor(float(rec.get("phase",0.0)))),8)
	return posmod(frame_now,8)
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
	if i+7>=a.size() or a[i+5]<=0:return false
	var ph=2 if a[i+3]<=a[i+4]*.5 else 1
	var tex=_atlas(b,ph)
	if tex==null:return false
	var fw=int(tex.get_width()/8);var fh=int(tex.get_height()/4)
	var pad=19 if b>=4 else 12
	var w=fw-pad*2;var h=fh-pad*2
	if w<1 or h<1:return false
	var p=Vector2(roundf(a[i]),roundf(a[i+1]))
	var frame=pose_for(b,rec)
	# No float stretching or whole-sprite bob. Alpha is binary in the baked
	# sprite; all pose and animation artwork uses the exact game pixel grid.
	var x=roundf(p.x-w*.5)-pad
	var y=roundf(p.y-h*(.5 if b>=4 else .79))-pad
	if b>=4:y=clampf(y,40-pad,331.0-h-pad)
	var foot=roundf(p.y+4)
	var radius=23 if b>=4 else int(w*.29)
	for dy in range(-4,5):
		var rw=roundi(radius*sqrt(maxf(0.0,1.0-pow(dy/5.0,2))))
		node.draw_rect(Rect2(roundf(p.x)-rw,foot+dy,rw*2+1,1),Color(0,0,0,.24))
	var source=Rect2((frame%8)*fw,int(frame/8)*fh,fw,fh)
	var target=Rect2(x,y,fw,fh)
	var flash=clampf(a[i+6]/.15,0,1)
	var shade=Color(1.12,1.12,1.12).lerp(Color(1.52,1.43,1.37),flash*.8)
	node.draw_texture_rect_region(tex,target,source,shade,false,true)
	return true