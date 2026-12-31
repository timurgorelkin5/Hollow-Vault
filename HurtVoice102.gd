extends RefCounted
# Licensed CC0 and CC BY 3.0 recordings; see VOICE_CREDITS.txt in the release.
var player:AudioStreamPlayer
var bank:Array[AudioStream]=[]
var cursor:Array[int]=[0,0,0,0,0]
var cooldown:float=0.0
var muted:bool=false
var played_count:int=0
var last_hero:int=-1
var last_variant:int=-1
func _init(host:Node):
	player=AudioStreamPlayer.new()
	player.name="HurtVoice102"
	player.bus="Master"
	player.volume_db=-6.0
	host.add_child(player)
	for h in range(5):
		for v in range(2):
			var source_hero=4 if h==3 else (3 if h==4 else h)
			var source_variant=0 if h==2 else v
			var filename="res://Artwork/HurtVoices102/hurt_%d_%d.wav"%[source_hero,source_variant]
			var stream=load(filename) as AudioStream
			bank.append(stream)
func reset()->void:
	cooldown=0.0
	player.stop()
func tick(dt:float,silent:bool)->void:
	muted=silent
	cooldown=maxf(0.0,cooldown-dt)
	if silent and player.playing:player.stop()
func play(hero:int)->bool:
	if muted or cooldown>0.0 or hero<0 or hero>=5:return false
	var variant=0 if hero==2 else cursor[hero]
	var sample:AudioStream=bank[hero*2+variant]
	if sample==null:return false
	cursor[hero]=0 if hero==2 else 1-variant
	player.stop()
	player.stream=sample
	player.play()
	cooldown=maxf(.36,sample.get_length()+.025)
	played_count+=1
	last_hero=hero
	last_variant=variant
	return true
