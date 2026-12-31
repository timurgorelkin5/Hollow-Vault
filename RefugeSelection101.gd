extends RefCounted
# Per-hub-visit election: focus/inspection never controls an avatar.
const WAITING=0
const INSPECT_IN=1
const INSPECT=2
const INSPECT_OUT=3
const PREPARE=4
const CLOSEUP=5
const RETURNING=6
const ACTIVE=7
const IN_SECONDS=.46
const OUT_SECONDS=.42
const STAND_SECONDS=2.0
const HOLD_SECONDS=.35
const RETURN_SECONDS=.62
const ANCHORS=[Vector2(102,87),Vector2(103,231),Vector2(320,262),Vector2(537,130),Vector2(537,231)]
const EXITS=[Vector2(145,117),Vector2(145,231),Vector2(320,293),Vector2(495,130),Vector2(495,231)]
var phase:int=WAITING
var chosen:int=-1
var focus:int=-1
var inspected:int=-1
var inspect_self:bool=false
var from_active:bool=false
var elapsed:float=0.0
var out_from:float=1.0
var out_duration:float=OUT_SECONDS
var exit_pos:Vector2=Vector2.ZERO
var prep_start:int=0
var prep_dir:int=1
var prep_steps:int=0
func reset():
	phase=WAITING;chosen=-1;focus=-1;inspected=-1
	inspect_self=false;from_active=false;elapsed=0.0;exit_pos=Vector2.ZERO
func locked()->bool:return phase!=WAITING and phase!=ACTIVE
func cinematic()->bool:return phase>=PREPARE and phase<=RETURNING
func inspecting()->bool:return phase>=INSPECT_IN and phase<=INSPECT_OUT
func avatar_visible()->bool:
	return chosen>=0 and (phase==ACTIVE or phase==RETURNING or (inspecting() and from_active))
func can_control()->bool:return phase==ACTIVE
func resting_visible(id:int)->bool:return id!=chosen or chosen<0
func inspect(id:int,self_view:bool=false)->bool:
	if locked() or id<0 or id>=5:return false
	if self_view and (phase!=ACTIVE or id!=chosen):return false
	if not self_view and id==chosen:return false
	from_active=(phase==ACTIVE);inspected=id;focus=id;inspect_self=self_view
	elapsed=0.0;phase=INSPECT_IN
	return true
func begin_back()->bool:
	if phase!=INSPECT_IN and phase!=INSPECT:return false
	out_from=camera_mix();out_duration=maxf(.12,OUT_SECONDS*out_from)
	elapsed=0.0;phase=INSPECT_OUT
	return true
func confirm(p:Vector2,current_frame:int)->bool:
	if phase!=INSPECT or inspect_self or inspected<0:return false
	chosen=inspected;focus=chosen;exit_pos=p
	prep_start=posmod(current_frame,16)
	# If midway through a curl/stroke/page, finish naturally towards the
	# resting frame0 (at most eight authored cels) before the stand-up oneshot.
	prep_dir=-1 if prep_start<=8 else 1
	prep_steps=prep_start if prep_dir<0 else 16-prep_start
	elapsed=0.0;phase=PREPARE if prep_steps>0 else CLOSEUP
	return true
func prep_frame()->int:
	return posmod(prep_start+prep_dir*mini(prep_steps,floori(elapsed*12.0)),16)
func camera_mix()->float:
	match phase:
		INSPECT_IN:return smoothstep(0.0,IN_SECONDS,elapsed)
		INSPECT,PREPARE,CLOSEUP:return 1.0
		INSPECT_OUT:return out_from*(1.0-smoothstep(0.0,out_duration,elapsed))
		RETURNING:return 1.0-smoothstep(0.0,RETURN_SECONDS,elapsed)
	return 0.0
func inspect_alpha()->float:
	if phase==INSPECT:return 1.0
	if phase==INSPECT_IN:return smoothstep(.34,1.0,camera_mix())
	if phase==INSPECT_OUT:return smoothstep(.32,1.0,camera_mix())
	if phase==PREPARE or phase==CLOSEUP:return maxf(0.0,1.0-elapsed/.14) if phase==PREPARE else 0.0
	return 0.0
func progress()->float:return clampf(elapsed/STAND_SECONDS,0.0,1.0)
func return_progress()->float:return smoothstep(0.0,RETURN_SECONDS,elapsed)
func tick(dt:float)->int:
	# Bounded art clock means a slow PC holds frames instead of skipping them.
	var delta=clampf(dt,0.0,1.0/12.0)
	match phase:
		INSPECT_IN:
			elapsed+=delta
			if elapsed>=IN_SECONDS:phase=INSPECT;elapsed=0.0;return INSPECT
		INSPECT_OUT:
			elapsed+=delta
			if elapsed>=out_duration:
				phase=ACTIVE if from_active else WAITING
				focus=chosen if from_active else inspected
				inspected=-1;inspect_self=false;elapsed=0.0
				return phase
		PREPARE:
			elapsed+=delta
			# One final hold at exact frame0 before the stand-up atlas.
			if elapsed>=(float(prep_steps)+1.0)/12.0:phase=CLOSEUP;elapsed=0.0;return CLOSEUP
		CLOSEUP:
			elapsed+=delta
			if elapsed>=STAND_SECONDS+HOLD_SECONDS:phase=RETURNING;elapsed=0.;return RETURNING
		RETURNING:
			elapsed+=delta
			if elapsed>=RETURN_SECONDS:phase=ACTIVE;inspected=-1;elapsed=0.;return ACTIVE
	return -1
func move_focus(cmd:String):
	var d=Vector2.ZERO
	match cmd:
		"left":d=Vector2.LEFT
		"right":d=Vector2.RIGHT
		"up":d=Vector2.UP
		"down":d=Vector2.DOWN
	if d==Vector2.ZERO:return
	if focus<0:
		match cmd:
			"left","up":focus=0
			"right":focus=3
			"down":focus=2
		return
	var current=focus
	var best:float=INF
	for i in range(5):
		if i==current:continue
		var delta:Vector2=ANCHORS[i]-ANCHORS[current]
		var dot=delta.normalized().dot(d)
		if dot<=.16:continue
		var score=delta.length()*(1.0+2.35*(1.0-dot))
		if score<best:best=score;focus=i
	if focus==current:focus=posmod(current+(1 if cmd in ["right","down"] else -1),5)
