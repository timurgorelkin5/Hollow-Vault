extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
## Per-weapon camera impulse amplitude (logical screen pixels), decay time,
## and authored hand/body recoil animation duration. No damage/cadence changes.
const PROFILES={
	1:Vector3(1.7,.12,.17), 2:Vector3(3.6,.18,.19), 3:Vector3(5.3,.22,.17),
	5:Vector3(2.0,.13,.17), 6:Vector3(4.5,.18,.20), 7:Vector3(11.0,.28,.26),
	8:Vector3(2.4,.15,.17), 9:Vector3(14.0,.32,.29), 10:Vector3(5.4,.21,.21),
	11:Vector3(3.0,.17,.18), 12:Vector3(6.7,.23,.22), 14:Vector3(3.8,.18,.19),
	15:Vector3(17.0,.36,.32), 17:Vector3(2.5,.15,.18), 19:Vector3(12.5,.30,.28),
	20:Vector3(3.8,.16,.18)
}
static func profile(weapon:int)->Vector3:return Catalog129.IMPULSE.get(weapon,PROFILES.get(weapon,Vector3.ZERO))
static func visual_age(weapon:int,age:float)->float:
	var p=profile(weapon)
	return age if p.z<=0. else age*.17/p.z
static func sample(pulse:Vector2,age:float,duration:float)->Vector2:
	if age<0. or age>=duration or duration<=0.:return Vector2.ZERO
	# Continuous zero at start AND end. Ease into the directional kick,
	# then spring back with a smaller decaying lateral oscillation.
	var rise=smoothstep(0.,minf(.027,duration*.3),age)
	var decay=pow(1.-age/duration,1.8)
	var phase=maxf(0.,age-.025)*46.
	return pulse*(rise*decay*cos(phase))+pulse.orthogonal()*(rise*decay*sin(phase*1.13)*.32)
