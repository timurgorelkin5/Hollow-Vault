extends "res://BossVisual112.gd"
# True eight-direction body bearings aim toward player while locomotion remains independent.
const TURN_ROOT="res://Artwork/BossTurn113/"
const BODY_ROOT="res://Artwork/BossBody113/"
const DEATH_ROOT="res://Artwork/BossDeath113/"
const TRANSITION_ROOT="res://Artwork/BossTransition113/"
# New native source dimensions (no scaled runtime draw); metadata matches approved banks.
const PHASE_ROWS113={
    10:[132,132,104,104,14,66.,66.],
    11:[132,99,104,71,14,66.,49.5],
    14:[123,140,87,104,18,61.5,70.],
    15:[140,139,104,103,18,70.,69.5]
}
var body_packet113=PackedFloat32Array()
var ensemble113=PackedFloat32Array()
var body_dir113:int=4
var requested_dir113:int=4
var initial113=false
var turn_from113=-1
var turn_to113=-1
var turn_age113=0.
var clockwise113=true
var previous_room113=-1
var previous_biome113=-1
var previous_phase113=-1
var previous_kills113=0.
var previous_alive113=false
var previous_pos113=Vector2.ZERO
var phase_age113=99.
var death_age113=99.
var death_b113=-1
var death_phase113=1
var death_dir113=4
var death_pos113=Vector2.ZERO
var temp_cache113={}
var internal_update113=false
var trace113={}
func reset():
    super()
    if internal_update113:return
    body_packet113=PackedFloat32Array();ensemble113=PackedFloat32Array()
    body_dir113=4;requested_dir113=4;initial113=false
    turn_from113=-1;turn_to113=-1;turn_age113=0.
    previous_room113=-1;previous_biome113=-1;previous_phase113=-1;previous_kills113=0.;previous_alive113=false
    phase_age113=99.;death_age113=99.;death_b113=-1;temp_cache113.clear();trace113.clear()
func set_native113(f:PackedFloat32Array,e:PackedFloat32Array):
    body_packet113=f if f.size()>=8 else PackedFloat32Array()
    ensemble113=e if e.size()>=12 else PackedFloat32Array()
func spec10(b:int,ph:int)->Array:
    var key=b*2+ph-1
    return PHASE_ROWS113.get(key,super(b,ph))
func scale112(_b:int,_ph:int)->float:
    # All revised bodies are authored at actual logical native pixel size.
    return 1.
func asym101(_b:int,_ph:int)->bool:
    # Every vertical/diagonal orientation is an independently authored body.
    return false
func path101(b:int,ph:int,sector:int,_left:bool)->String:
    var alt=BODY_ROOT+"boss_%d_phase%d_body%d.png"%[b,ph,sector]
    if ResourceLoader.exists(alt):return alt
    return DIRECTION_ROOT101+"boss_%d_phase%d_gaze%d.png"%[b,ph,sector]
func _atlas(b:int,ph:int)->Texture2D:
    direction101=body_dir113;left101=body_dir113 in [3,4,5]
    return super(b,ph)
func _group10()->String:
    if action_now in ["hit","transition"]:return super()
    if biome==9 and ensemble113.size()>=12:
        var st=int(ensemble113[2])
        if st==1:return "ensemble_windup113"
        if st==2:return "ensemble_active113"
    return super()
func _candidate10(group:String,slot:int)->int:
    if group=="ensemble_windup113":return 16+posmod(slot,4)
    if group=="ensemble_active113":return 20+posmod(slot+int(ensemble113[5]),4)
    var base=super(group,slot)
    # Shub and Cthulhu banks are charge16..23 and strike/recover24..31,
    # whereas legacy body atlas uses shorter 4-cell groups.
    if biome in [4,7]:
        if group in ["windup","phrase_windup112"]:
            return 16+clampi((base-16)*2+posmod(slot,2),0,7)
        if group in ["strike","linked_strike102","phrase_active112"]:
            return 24+clampi(base-20,0,3)
        if group in ["recovery","phrase_recover112"]:
            return 28+clampi(base-24,0,3)
    return base
func _begin_turn113():
    if body_dir113==requested_dir113:return
    var plus=posmod(requested_dir113-body_dir113,8)
    clockwise113=plus<=4
    turn_from113=body_dir113
    turn_to113=posmod(body_dir113+(1 if clockwise113 else -1),8)
    turn_age113=0.
func update(dt:float,s:PackedFloat32Array,a:PackedFloat32Array,hazards:PackedFloat32Array,shots:PackedFloat32Array=PackedFloat32Array()):
    var d=clampf(dt,0.,.10)
    phase_age113+=d;death_age113+=d
    internal_update113=true
    super(dt,s,a,hazards,shots)
    internal_update113=false
    if s.size()<25:return
    var room=int(s[9]);var b=int(s[8])
    if room!=previous_room113 or b!=previous_biome113:
        previous_alive113=false;previous_phase113=-1;initial113=false;turn_from113=-1;turn_to113=-1;death_age113=99.;phase_age113=99.;temp_cache113.clear()
        previous_room113=room;previous_biome113=b
    var at=-1
    for i in range(0,a.size()-7,8):
        if a[i+5]>0 and a[i+3]>0.:at=i;break
    if at<0:
        if previous_alive113 and int(s[10])==4 and s[20]<=0. and (s[22]>previous_kills113 or s[13]>0.):
            death_age113=0.;death_b113=b;death_phase113=maxi(1,previous_phase113);death_dir113=body_dir113;death_pos113=previous_pos113
        previous_alive113=false;previous_kills113=s[22]
        return
    var ph=2 if a[at+3]<=a[at+4]*.5 else 1
    if previous_alive113 and previous_phase113==1 and ph==2:phase_age113=0.;turn_from113=-1;turn_to113=-1
    var valid=body_packet113.size()>=8 and int(body_packet113[0])==floori(at/8.)
    if valid:requested_dir113=posmod(int(body_packet113[2]),8)
    else:
        # Compatible fallback for first spawn frame or missing native packet.
        var toward=Vector2(s[0]-a[at],s[1]-a[at+1])
        requested_dir113=classify101(toward,requested_dir113,not initial113)
    if not initial113:
        body_dir113=requested_dir113;initial113=true
    # Authored adjacent turns are kept during locomotion, but a large
    # player side change never leaves the boss facing backward for 1+ sec.
    # Committed attack / damage / phase cels use the target-facing bank.
    var can_turn=_group10() in ["idle","movement","blink"] and phase_age113>=1.
    var gap=posmod(requested_dir113-body_dir113,8)
    if not can_turn or (gap>1 and gap<7):
        body_dir113=requested_dir113;turn_from113=-1;turn_to113=-1;turn_age113=0.
    elif turn_from113>=0 and turn_to113!=requested_dir113:
        turn_from113=-1;turn_to113=-1;turn_age113=0.
        _begin_turn113()
    elif turn_from113<0:
        _begin_turn113()
    elif turn_age113+d>=4./12.-.00001:
        body_dir113=turn_to113;turn_from113=-1;turn_to113=-1
        _begin_turn113()
    else:turn_age113+=d
    direction101=body_dir113;left101=body_dir113 in [3,4,5]
    previous_alive113=true;previous_phase113=ph;previous_pos113=Vector2(a[at],a[at+1]);previous_kills113=s[22]
func _cached113(path:String,expected:Vector2i)->Texture2D:
    if temp_cache113.has(path):
        var cached:Texture2D=temp_cache113[path]
        return cached if cached!=null and cached.get_width()==expected.x and cached.get_height()==expected.y else null
    if not ResourceLoader.exists(path):return null
    var tex=load(path) as Texture2D
    if tex==null or tex.get_width()!=expected.x or tex.get_height()!=expected.y:return null
    temp_cache113[path]=tex;return tex
func supply113(path:String,tex:Texture2D):temp_cache113[path]=tex
func _one113(tex:Texture2D,p:Vector2,fw:int,fh:int,pivot:Vector2,frame:int,cols:int,body:Array,shadow:bool=true):
    if shadow:
        var foot=roundf(p.y+float(body[3])*.45);var radius=roundi(float(body[2])*.27)
        for dy in range(-3,4):
            var rw=roundi(radius*sqrt(maxf(0.,1.-pow(float(dy)/4.,2))))
            node.draw_rect(Rect2(p.x-rw,foot+dy,rw*2+1,1),Color(0,0,0,.19))
    var dst=Rect2((p-pivot).round(),Vector2(fw,fh));var src=Rect2((frame%cols)*fw,floori(float(frame)/cols)*fh,fw,fh)
    node.draw_texture_rect_region(tex,dst,src,Color(1.09,1.09,1.09),false,true)
    trace113={"frame":frame,"source":src,"position":p,"direction":body_dir113,"to":turn_to113,"scale":1.}
func draw_actor(a:PackedFloat32Array,i:int,b:int,rec:Dictionary)->bool:
    if i+7>=a.size() or a[i+5]<=0:return false
    var ph=2 if a[i+3]<=a[i+4]*.5 else 1
    var m=spec10(b,ph);var fw=int(m[0]);var fh=int(m[1]);var pivot=Vector2(m[5],m[6]);var p=Vector2(a[i],a[i+1]).round()
    if ph==2 and phase_age113<1.:
        var frame=clampi(floori(phase_age113*12.+.000001),0,11)
        var path="res://Artwork/Shub113/shub_phase_transition_dir%d.png"%body_dir113 if b==7 else TRANSITION_ROOT+"boss_%d_dir%d.png"%[b,body_dir113]
        var tw=140 if b==7 else (132 if b==5 else fw);var th=140 if b==7 else (132 if b==5 else fh)
        var tex=_cached113(path,Vector2i(6*tw,2*th))
        if tex!=null:
            _one113(tex,p,tw,th,Vector2(tw*.5,th*.5),frame,6,m);trace113["action"]="phase_transition";return true
    if turn_from113>=0 and _group10() in ["idle","movement","blink"]:
        var path=TURN_ROOT+"boss_%d_phase%d_from%d_%s.png"%[b,ph,turn_from113,"cw" if clockwise113 else "ccw"]
        var tex=_cached113(path,Vector2i(fw*4,fh))
        if tex!=null:
            var f=clampi(floori(turn_age113*12.+.00001),0,3)
            _one113(tex,p,fw,fh,pivot,f,4,m);trace113["action"]="turn";return true
    var ok=super(a,i,b,rec)
    if ok:trace113={"action":_group10(),"direction":body_dir113,"frame":visual_frame10,"scale":1.}
    return ok
func draw_death113():
    if death_age113>=1. or death_b113<0:return
    var m=spec10(death_b113,death_phase113);var fw=int(m[0]);var fh=int(m[1]);var pivot=Vector2(m[5],m[6])
    var frame=clampi(floori(death_age113*12.),0,11)
    var path="res://Artwork/Shub113/shub_death_phase%d_dir%d.png"%[death_phase113,death_dir113] if death_b113==7 else DEATH_ROOT+"boss_%d_phase%d_dir%d.png"%[death_b113,death_phase113,death_dir113]
    var tex=_cached113(path,Vector2i(fw*6,fh*2));var cols=6
    if tex==null:
        tex=_cached113(path,Vector2i(fw*12,fh));cols=12
    if tex==null:
        # Approved Yog's shared phase2 orbit-collapse bank (12 genuine native cels).
        var legacy=DEATH_ROOT+"boss_%d_death.png"%death_b113
        var mm=spec10(death_b113,2);fw=int(mm[0]);fh=int(mm[1]);pivot=Vector2(mm[5],mm[6]);cols=12
        tex=_cached113(legacy,Vector2i(fw*12,fh))
    if tex!=null:_one113(tex,death_pos113,fw,fh,pivot,frame,cols,m,false);trace113["action"]="death"