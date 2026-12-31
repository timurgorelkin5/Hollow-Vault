extends RefCounted
# Upright 0.12.2 rasterized door architecture. Each biome atlas has all
# four native doorway projections in DIR order north/east/south/west.
# Columns 0..12 are physically translated shutters, open -> sealed.
# Native geometry and actual lock/seal decisions stay solely in core/FX.
const CELL=Vector2(96,96)
const COUNT=13
const COLS=13
const PIVOT=Vector2(48,48)
const ATLAS_SIZE=Vector2(1248,384)
const ROOT="res://Artwork/Threshold122/"
var host:Node2D
var atlases:Dictionary={}
func _init(canvas:Node2D):
	host=canvas
func _atlas(biome:int)->Texture2D:
	if biome<0 or biome>=10:return null
	if atlases.has(biome):return atlases[biome]
	var path=ROOT+"gate_%d.png"%biome
	var tex:Texture2D=load(path) if ResourceLoader.exists(path) else null
	if tex==null or tex.get_size()!=ATLAS_SIZE:return null
	atlases[biome]=tex
	return tex
func has_biome(biome:int)->bool:
	return _atlas(biome)!=null
func frame_index(closed_amount:float)->int:
	return clampi(roundi(clampf(closed_amount,0.0,1.0)*float(COUNT-1)),0,COUNT-1)
func frame_rect(dir:int,closed_amount:float)->Rect2:
	var f=frame_index(closed_amount)
	return Rect2(float(f)*CELL.x,float(clampi(dir,0,3))*CELL.y,CELL.x,CELL.y)
func draw_gate(biome:int,dir:int,center:Vector2,closed_amount:float,_sealed:bool,_time:float)->bool:
	if dir<0 or dir>=4:return false
	var tex=_atlas(biome)
	if tex==null:return false
	# All cardinal projections already authored in their own native cells,
	# no runtime rotation, scaling, arrow overlay, or shader deformation.
	host.draw_texture_rect_region(tex,Rect2(center.round()-PIVOT,CELL),frame_rect(dir,closed_amount),Color.WHITE,false,true)
	return true

