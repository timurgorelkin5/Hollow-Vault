extends "res://Boss06.gd"
## 0.9: same articulated attack timing, twice the native body resolution, plus an independent eight-cell hurt reaction.
const ROOT09="res://Artwork/BossCels09/"
var textures09:Dictionary={}
var hurt_age09:float=100.
var hp09:float=-1.
var flash09:float=0.
# One full native 8-cell reaction at the shared 12fps clock. Do not fast-forward
# alternate cels or let sustained damage continually reset the first pose.
const HURT_STEP09=1.0/12.0
const HURT_DURATION09=8.0*HURT_STEP09
# Six injury-specific cels at native 12Hz. A respite exposes the current
# attack telegraph even under rapid-fire sustained damage. No native timing
# is changed; only the sprite selection is temporarily interrupted.
const HURT_DURATION1211=6.0*HURT_STEP09
const HURT_REPEAT1211=.94
var hurt_pending09:bool=false
var hurt_pending_age09:float=100.
var hurt_pending_transition09:bool=false
var hurt_serial09:int=0
var hurt_event_serial09:int=0
var inherited_action09:String="idle"
var inherited_frame09:int=0
func _init(n:Node2D):
    super(n)
func reset():
    super()
    hurt_age09=100.;hp09=-1.;flash09=0.
    hurt_pending09=false;hurt_pending_age09=100.;hurt_pending_transition09=false
    hurt_serial09=0;hurt_event_serial09=0
    inherited_action09="idle";inherited_frame09=0
func supply(b:int,ph:int,texture:Texture2D):
    textures09[Vector2i(b,ph)]=texture
func _atlas(b:int,ph:int)->Texture2D:
    var key=Vector2i(b,ph)
    if textures09.has(key):return textures09[key]
    var path=ROOT09+"boss_%d_phase%d.png"%[b,ph]
    if not ResourceLoader.exists(path):return null
    var tex:Texture2D=load(path)
    if tex==null or tex.get_width()%8!=0 or tex.get_height()%5!=0:return null
    textures09[key]=tex
    return tex
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
    var d=clampf(dt,0.,.10)
    hurt_age09+=d
    hurt_pending_age09+=d
    var prior_b=biome
    var prior_phase=phase
    var prior_hp=hp09
    var prior_flash=flash09
    # Always advance the real attack/phase observer. Its strike timers,
    # cooldowns, hazard associations and actor position remain authoritative.
    super(dt,s,a,hazards,shots)
    inherited_action09=action_now
    inherited_frame09=frame_now
    if s.size()<9:return
    var at=-1
    for i in range(0,a.size()-7,8):
        if a[i+5]>0:at=i;break
    if at<0:return
    var hp=a[at+3]
    var flash=a[at+6]
    if int(s[8])==prior_b and prior_hp>=0.:
        # HP loss is primary. A rising native flash is an independently
        # accepted hit report. One packet counts once even if both changed.
        var actual_loss=hp<prior_hp-.001
        var legacy_flash=(int(s[8])<4 or int(s[8])>9) and flash>.025 and flash>prior_flash+.025
        if actual_loss or legacy_flash:
            hurt_event_serial09+=1
            hurt_pending09=true
            hurt_pending_age09=0.
            hurt_pending_transition09=inherited_action09=="transition"
    hp09=hp;flash09=flash
    # Never carry a previous phase's partially displayed hurt sequence into
    # its transition. A real hit on the crossing is queued for the new form.
    # An unhit phase change doesn't fabricate a reaction.
    if prior_b==biome and prior_phase>0 and prior_phase!=phase:
        hurt_age09=100.
    if inherited_action09=="transition":
        return
    # Ignore stale events during a long uninterrupted animation. Continuous
    # accepted hits refresh this pending token, but no hit resets cels 32вЂ“39
    # mid-clip. Retain one native base cel before a possible repeat.
    if hurt_pending09 and hurt_pending_age09>(1.0 if hurt_pending_transition09 else .24):hurt_pending09=false
    var mythos=biome>=4 and biome<=9
    var duration=HURT_DURATION1211 if mythos else HURT_DURATION09
    var repeat_gap=HURT_REPEAT1211 if mythos else HURT_DURATION09+HURT_STEP09
    if hurt_pending09 and hurt_age09>=repeat_gap-.000001:
        hurt_pending09=false;hurt_pending_transition09=false
        hurt_age09=0.
        hurt_serial09+=1
    if hurt_age09<duration-.000001:
        action_now="hit"
        frame_now=32+clampi(floori((hurt_age09+.000001)/HURT_STEP09),0,5 if mythos else 7)
    elif inherited_action09=="hit":
        # Boss06's old flash-only fallback selected transition cels 28вЂ“31.
        # It must not bypass the complete accepted-hit animation contract.
        action_now="idle"
        frame_now=posmod(int(t*5.5),8)
func pose_for(b:int,rec:Dictionary)->int:
    if action_now=="hit" and frame_now>=32:return clampi(frame_now,32,39)
    if action_now=="idle":
        if bool(rec.get("moving",false)):return 8+posmod(int(floor(float(rec.get("phase",0.))*.55)),8)
        return posmod(int(t*5.5),8)
    return super(b,rec)
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
    if i+7>=a.size() or a[i+5]<=0:return false
    var ph=2 if a[i+3]<=a[i+4]*.5 else 1
    var tex=_atlas(b,ph)
    if tex==null:return false
    var fw=int(tex.get_width()/8);var fh=int(tex.get_height()/5)
    var pad=26 if b>=4 else 18
    var w=fw-pad*2;var h=fh-pad*2
    if w<1 or h<1:return false
    var p=Vector2(roundf(a[i]),roundf(a[i+1]))
    var frame=pose_for(b,rec)
    # Exact center always equals the authoritative Rust actor and attack origin.
    # Core keeps the enlarged body within room bounds for both phase dimensions.
    var x=roundf(p.x-w*.5)-pad
    var y=roundf(p.y-h*.5)-pad
    var foot=roundf(p.y+h*.46)
    var radius=roundi(w*.30)
    for dy in range(-4,5):
        var rw=roundi(radius*sqrt(maxf(0.,1.-pow(float(dy)/5.,2))))
        node.draw_rect(Rect2(p.x-rw,foot+dy,rw*2+1,1),Color(0,0,0,.24))
    var source=Rect2((frame%8)*fw,int(frame/8)*fh,fw,fh)
    var target=Rect2(x,y,fw,fh)
    var flash=clampf(a[i+6]/.15,0,1)
    var shade=Color(1.12,1.12,1.12).lerp(Color(1.40,1.24,1.24),flash*.62)
    node.draw_texture_rect_region(tex,target,source,shade,false,true)
    return true


