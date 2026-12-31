extends "res://Boss102.gd"
## Preserve the original articulated phase/eyes and each fixed pivot.
## A single uniform native-grid draw matches the new authoritative collision scale.
var size112=PackedFloat32Array()
var phrase112=PackedFloat32Array()
var used_scale112:float=1.
func set_native112(size_packet:PackedFloat32Array,phrase_packet:PackedFloat32Array):
	size112=size_packet
	phrase112=phrase_packet
func scale112(b:int,ph:int)->float:
	var m=spec10(b,ph)
	if m.is_empty() or b==9:return 1.
	# The core packet decides which individual bosses are resized. A missing
	# / stale packet NEVER shrinks a boss that wasn't selected by the player.
	if size112.size()>=8:
		var ratio:float=size112[0]
		if ratio>=.15 and ratio<=1.5 and absf(size112[1]-float(m[2])*ratio)<2. and absf(size112[2]-float(m[3])*ratio)<2.:
			return ratio
	return 1.
func _stage112()->int:
	if phrase112.size()<20:return 0
	var id=int(phrase112[0])
	if id<1120 or id>1139 or floori(float(id-1120)/2.)!=biome or int(phrase112[1])!=phase-1:return 0
	return clampi(int(phrase112[2]),0,3)
func _group10()->String:
	# Genuine per-frame native hurt/transformation retains priority. New timed
	# boss phrases are synchronized to actual action state, not inferred FX.
	if action_now in ["hit","transition"]:return super()
	match _stage112():
		1:return "phrase_windup112"
		2:return "phrase_active112"
		3:return "phrase_recover112"
	return super()
func _candidate10(group:String,slot:int)->int:
	if phrase112.size()>=20:
		var prog=clampf(1.-phrase112[3]/maxf(.001,phrase112[4]),0.,1.)
		match group:
			"phrase_windup112":return 16+clampi(floori(prog*4.),0,3)
			"phrase_active112":
				# Distinct gesture sampled from the 12Hz authored strike group;
				# every real multi-beat cast stays in motion until core recovery.
				var beat=clampi(int(phrase112[5]),0,maxi(0,int(phrase112[6])))
				return 20+posmod(slot+beat,4)
			"phrase_recover112":return 24+clampi(floori(prog*4.),0,3)
	return super(group,slot)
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
	var ratio=scale112(b,ph);used_scale112=ratio
	# Uniform aspect-preserving scale about original center, nearest native
	# pixel sample. No stretching, no independent mouth/eye transforms.
	var dst=Vector2(roundf(fw*ratio),roundf(fh*ratio))
	var at=(p-pivot*ratio).round()
	var target=Rect2(at,dst)
	var foot=roundf(p.y+h*ratio*.45)
	var radius=roundi(w*ratio*.27)
	for dy in range(-3,4):
		var rw=roundi(radius*sqrt(maxf(0.,1.-pow(float(dy)/4.,2))))
		node.draw_rect(Rect2(p.x-rw,foot+dy,rw*2+1,1),Color(0,0,0,.17 if b>=4 else .23))
	var source=Rect2((frame%8)*fw,int(frame/8)*fh,fw,fh)
	var flash=clampf(a[i+6]/.15,0,1)
	var tint=Color(1.09,1.09,1.09).lerp(Color(1.31,1.18,1.18),flash*.38)
	node.draw_texture_rect_region(tex,target,source,tint,false,true)
	rendered_facing101={"target":target101,"relative":relative101,"sector":used_sector101,
		"left":used_left101,"atlas":chosen_path101,"requested":requested_path101,"frame":visual_frame10,"visual_tick":visual_tick10,"visual_epoch":visual_epoch10}
	last_draw10={"biome":b,"phase":ph,"frame":frame,"action":"blink" if frame>=40 else ("movement" if frame>=8 and frame<16 else action_now),
		"center":p,"target":target,"source":source,"body_size":Vector2i(roundi(w*ratio),roundi(h*ratio)),"original_body_size":Vector2i(w,h),
		"eye_layer":false,"sample_group":visual_group10,"sample_tick":visual_tick10,"sample_epoch":visual_epoch10,
		"facing101":rendered_facing101.duplicate(),"direct_attack102":direct_kind102,"direct_fraction102":direct_fraction102,
		"render_scale112":ratio,"phrase_stage112":_stage112(),"phrase_packet112":phrase112.duplicate()}
	return true