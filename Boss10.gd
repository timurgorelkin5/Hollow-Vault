extends "res://Boss09.gd"
## 0.10 living phase renderer. Every visible body, eye blink, motion, wind-up,
## strike and injury is an independent authored native raster cel (8 columns x 6 rows).
## Exact native geometry is read from the final phase manifest, never scaled or clamped.
const M10=preload("Boss10Manifest.gd")
const ROOT10="res://Artwork/BossCels10/"
const CEL_PERIOD10=1.0/12.0
const BLINK_DURATION10=8.0*CEL_PERIOD10
var textures10:Dictionary={}
var eyes10:Dictionary={}
var blink_age10=100.
var next_blink10=0.
var blink_serial10=0
var actor_prev10=Vector2.ZERO
var actor_observed10=false
var native_moving10=false
var last_draw10:Dictionary={}
var visual_group10=""
var visual_epoch10=0.0
var visual_tick10=0
var visual_frame10=0
func _init(canvas:Node2D):
    super(canvas)
func reset():
    super()
    blink_age10=100.;next_blink10=t+2.35;blink_serial10=0
    actor_observed10=false;native_moving10=false;last_draw10.clear()
    visual_group10="";visual_epoch10=t;visual_tick10=0;visual_frame10=0
func spec10(b:int,ph:int)->Array:
    var key=b*2+ph-1
    return M10.PHASES[key] if key>=0 and key<M10.PHASES.size() else []
func supply(b:int,ph:int,texture:Texture2D):
    textures10[Vector2i(b,ph)]=texture
func supply_eyes(b:int,ph:int,texture:Texture2D):
    eyes10[Vector2i(b,ph)]=texture
func _shape_valid10(tex:Texture2D,b:int,ph:int)->bool:
    var m=spec10(b,ph)
    return tex!=null and not m.is_empty() and tex.get_width()==int(m[0])*8 and tex.get_height()==int(m[1])*6
func _atlas(b:int,ph:int)->Texture2D:
    var key=Vector2i(b,ph)
    if textures10.has(key):
        var cached:Texture2D=textures10[key]
        return cached if _shape_valid10(cached,b,ph) else null
    var path=ROOT10+"boss_%d_phase%d.png"%[b,ph]
    if not ResourceLoader.exists(path):return null
    var tex:Texture2D=load(path)
    if not _shape_valid10(tex,b,ph):return null
    textures10[key]=tex
    return tex
func _eye_atlas10(b:int,ph:int)->Texture2D:
    var key=Vector2i(b,ph)
    if eyes10.has(key):return eyes10[key]
    var path=ROOT10+"boss_%d_phase%d_eyes.png"%[b,ph]
    # Optional independent eye mask cels use the SAME phase-sized 8x6 grid.
    # No generic pupil is placed over incompatible moving anatomy. If eyes
    # are baked in the artist body cells, this optional resource is absent.
    if not ResourceLoader.exists(path):
        eyes10[key]=null;return null
    var tex:Texture2D=load(path)
    if not _shape_valid10(tex,b,ph):
        eyes10[key]=null;return null
    eyes10[key]=tex
    return tex
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
    var d=clampf(dt,0.,.10)
    var prev_b=biome
    var prev_p=phase
    blink_age10+=d
    super(dt,s,a,hazards,shots)
    if s.size()<9:return
    var at=-1
    for i in range(0,a.size()-7,8):
        if a[i+5]>0:at=i;break
    if at<0:return
    var p=Vector2(a[at],a[at+1])
    var changed=biome!=prev_b or phase!=prev_p
    native_moving10=actor_observed10 and not changed and p.distance_squared_to(actor_prev10)>.00025
    actor_prev10=p;actor_observed10=true
    if changed:
        blink_age10=100.
        blink_serial10=0
        next_blink10=t+1.6+float(posmod(biome*13+phase*7,11))*.11
    # A blink is its own complete set of raster cels. Actual hits/windups take
    # priority and carry their own per-frame baked eyelid/pupil animation.
    if action_now!="idle" or native_moving10:
        blink_age10=100.
    elif blink_age10>=BLINK_DURATION10 and t>=next_blink10:
        blink_age10=0.
        blink_serial10+=1
        next_blink10=t+2.3+float(posmod(blink_serial10*17+biome*5+phase*3,13))*.13
    _sample_visual10()

# Every composed body/eye/mouth cel is sampled on the same local 12 Hz epoch.
# Core movement/damage/hazard timers still update at their true simulation rate.
# A real state transition starts a new epoch immediately, then each continuous
# action can change raster only once every 1/12 s. Short attacks select actual
# authored progress at the sample instant rather than extending the danger window.
func _group10()->String:
    if action_now!="idle":return action_now
    if native_moving10:return "movement"
    if blink_age10<BLINK_DURATION10:return "blink"
    return "idle"
func _candidate10(group:String,slot:int)->int:
    match group:
        "idle":return posmod(slot,8)
        "movement":return 8+posmod(slot,8)
        "blink":return 40+clampi(slot,0,7)
        _:return clampi(frame_now,0,39)
func _sample_visual10():
    var group=_group10()
    if group!=visual_group10:
        visual_group10=group;visual_epoch10=t;visual_tick10=0
        visual_frame10=_candidate10(group,0)
        return
    var slot=maxi(0,int(floor((t-visual_epoch10+0.000001)/CEL_PERIOD10)))
    if slot==visual_tick10:return
    visual_tick10=slot
    visual_frame10=_candidate10(group,slot)
func pose_for(_b:int,_rec:Dictionary)->int:
    return visual_frame10
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
    if i+7>=a.size() or a[i+5]<=0:return false
    var ph=2 if a[i+3]<=a[i+4]*.5 else 1
    var tex=_atlas(b,ph)
    if tex==null:return false
    var m=spec10(b,ph)
    var fw=int(m[0]);var fh=int(m[1]);var w=int(m[2]);var h=int(m[3])
    var pivot=Vector2(float(m[5]),float(m[6]))
    var p=Vector2(roundf(a[i]),roundf(a[i+1]))
    var frame=pose_for(b,rec)
    var target=Rect2((p-pivot).round(),Vector2(fw,fh))
    # Transparent texture contains no floor/pasted halo. Small separate grounded
    # shadow is attached to the actor's actual support point, never part of its sprite.
    var foot=roundf(p.y+h*.45)
    var radius=roundi(w*.27)
    for dy in range(-3,4):
        var rw=roundi(radius*sqrt(maxf(0.,1.-pow(float(dy)/4.,2))))
        node.draw_rect(Rect2(p.x-rw,foot+dy,rw*2+1,1),Color(0,0,0,.17 if b>=4 else .23))
    var source=Rect2((frame%8)*fw,int(frame/8)*fh,fw,fh)
    # Damage is actual HP/flash and separate articulated hurt art; no always-on
    # weakpoint ring or artificial aura obscures the creature's own anatomy.
    var flash=clampf(a[i+6]/.15,0,1)
    var shade=Color(1.09,1.09,1.09).lerp(Color(1.31,1.18,1.18),flash*.38)
    node.draw_texture_rect_region(tex,target,source,shade,false,true)
    # All artists baked independently animated eyes into each main raster cel; never redraw a second eye layer.
    last_draw10={"biome":b,"phase":ph,"frame":frame,"action":"blink" if frame>=40 else ("movement" if frame>=8 and frame<16 else action_now),
                "center":p,"target":target,"source":source,"body_size":Vector2i(w,h),"eye_layer":false,"sample_group":visual_group10,"sample_tick":visual_tick10,"sample_epoch":visual_epoch10}
    return true
