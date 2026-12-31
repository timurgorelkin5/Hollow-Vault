extends RefCounted
# Exact authoritative native packets. Original offline composited 72x72 cels.
const ROOT113="res://Artwork/AzMusic113/"
const CELL=72
const FPS=12.0
const FRAMES=12
var n:Node2D
var packets=PackedFloat32Array()
var hazards=PackedFloat32Array()
var ensembles=PackedFloat32Array()
var time=0.
var tracks={}
var textures={}
var lookup={}
var last_draw={}
func _init(canvas:Node2D):n=canvas
func reset():
    packets=PackedFloat32Array();hazards=PackedFloat32Array();ensembles=PackedFloat32Array();tracks.clear();lookup.clear();last_draw.clear();time=0.
func set_native113(m:PackedFloat32Array,h:PackedFloat32Array,e:PackedFloat32Array):
    packets=m if m.size()%18==0 else PackedFloat32Array()
    hazards=h if h.size()%6==0 else PackedFloat32Array()
    ensembles=e if e.size()>=12 else PackedFloat32Array()
func preload113():
    for k in [1,2]:_atlas(k)
func supply113(k:int,tex:Texture2D):
    if tex!=null and tex.get_width()==CELL*12 and tex.get_height()==CELL*7:textures[k]=tex
func _atlas(k:int)->Texture2D:
    if textures.has(k):return textures[k]
    var name="flutist" if k==1 else "drummer"
    var p=ROOT113+name+"-atlas.png"
    if not ResourceLoader.exists(p):return null
    var tex=load(p) as Texture2D
    if tex==null or tex.get_width()!=CELL*12 or tex.get_height()!=CELL*7:return null
    textures[k]=tex;return tex
func update113(dt:float):
    time+=clampf(dt,0.,.10);lookup.clear()
    var live={}
    for i in range(0,packets.size()-17,18):
        var idx=int(packets[i]);var z=int(packets[i+1]);var role=int(packets[i+2]);var stage=clampi(int(packets[i+8]),0,5)
        if role not in [1,2]:continue
        var record:Dictionary=tracks.get(z,{})
        var hp=packets[i+6];var serial=int(packets[i+15])
        var hurt_begin:float=float(record.get("hurt_begin",-100.))
        if stage!=5 and not record.is_empty() and hp<float(record.get("hp",hp))-.001 and time-hurt_begin>=1.:
            hurt_begin=time
        var began:float=float(record.get("began",time))
        if record.is_empty() or serial!=int(record.get("serial",-1)) or stage!=int(record.get("stage",-1)):began=time
        tracks[z]={"hp":hp,"stage":stage,"serial":serial,"began":began,"hurt_begin":hurt_begin}
        live[z]=true
        if idx>=0:lookup[idx]=i
    for z in tracks.keys():
        if not live.has(z):tracks.erase(z)
func is_musician113(index:int)->bool:return lookup.has(index)
func draw_actor113(index:int)->bool:
    if not lookup.has(index):return false
    return _draw(int(lookup[index]))
func draw_retired113():
    for i in range(0,packets.size()-17,18):
        if int(packets[i])<0:_draw(i)
func _draw(i:int)->bool:
    var role=int(packets[i+2]);var z=int(packets[i+1])
    var tex=_atlas(role)
    if tex==null:return false
    var stage=clampi(int(packets[i+8]),0,5)
    var track:Dictionary=tracks.get(z,{})
    var frame=0;var row=stage
    # Native stage timers, cast serial and accepted HP deltas; no fake pose based on cursor.
    if stage==0:frame=posmod(floori((time-float(track.get("began",time)))*FPS),FRAMES)
    else:
        var elapsed=maxf(0.,packets[i+10]-packets[i+9])
        frame=clampi(floori(elapsed*FPS+.00001),0,11)
        # Native stage 0.65s arrival uses 8 authored emergence poses; 0.5s
        # dismissal uses 6 authored disappearance poses, both exactly 12Hz.
        if stage==1:frame=[0,2,3,5,7,8,10,11][mini(frame,7)]
        if stage==5:frame=[0,2,4,7,9,11][mini(frame,5)]
    var hurt=time-float(track.get("hurt_begin",-100.))
    if stage not in [1,5] and hurt>=0. and hurt<1.:
        row=6;frame=clampi(floori(hurt*FPS),0,11)
    var p=Vector2(packets[i+4],packets[i+5]).round()
    # Sprites already have actual native pixel art; single draw, no body stretching.
    var dst=Rect2(p-Vector2(36,36),Vector2(72,72));var src=Rect2(frame*CELL,row*CELL,CELL,CELL)
    if stage!=5:
        for dy in range(-2,3):
            var rw=roundi(10.*sqrt(maxf(0.,1.-float(dy*dy)/9.)))
            n.draw_rect(Rect2(p.x-rw,p.y+18+dy,rw*2+1,1),Color(0,0,0,.16))
    n.draw_texture_rect_region(tex,dst,src,Color.WHITE,false,true)
    last_draw[z]={"row":row,"frame":frame,"stage":stage,"source":src,"position":p}
    return true
func _hazard_record(idx:int)->int:
    for j in range(0,hazards.size()-5,6):
        if int(hazards[j])==idx:return j
    return -1
func draw_hazard113(data:PackedFloat32Array,i:int)->bool:
    if i+11>=data.size():return false
    var kind=int(data[i])
    if kind<65 or kind>68:return false
    # Consume all new IDs once; no preattack overlays or old clamped-ID art.
    if data[i+8]>0. or data[i+10]<=0.:return true
    var h=_hazard_record(floori(i/12.))
    if h<0:return true
    var p=Vector2(data[i+2],data[i+3]);var q=Vector2(data[i+4],data[i+5])
    var r=maxf(.1,data[i+6]);var w=maxf(.1,data[i+7])
    var elapsed=maxf(0.,data[i+11]-data[i+10])
    var phase=floori(elapsed*12.)
    if kind in [65,66]:
        var v=q-p
        if v.length_squared()<.01:return true
        var normal=Vector2(-v.y,v.x).normalized()
        var c=Color("#b076ee") if kind==65 else Color("#bc98ff")
        # layered capsule follows the exact collision endpoints/width.
        n.draw_line(p.round(),q.round(),Color(c,.20),2.*r+2.)
        n.draw_circle(p,r,Color(c,.25));n.draw_circle(q,r,Color(c,.25))
        n.draw_line(p.round(),q.round(),Color(c,.74),maxf(1.,r*1.35))
        n.draw_line(p.round(),q.round(),Color("#f5d9ff"),maxf(1.,r*.52))
        for j in range(0,maxi(1,floori(v.length()/7.))):
            var u=(float(j)+float(posmod(phase,4))*.25)/maxf(1.,v.length()/7.)
            if u>=1.:continue
            var point=p+v*u+normal*sin(float(j)*1.8+float(phase)*.7)*r*.58
            n.draw_rect(Rect2(point.round(),Vector2(2,2)),Color("#ead3ff"))
    else:
        var direction=Vector2(hazards[h+3],hazards[h+4]);var gap=clampf(hazards[h+5],0.,PI)
        var a=direction.angle()+gap;var z=direction.angle()+TAU-gap
        var color=Color("#fa6e69") if kind==67 else Color("#f29555")
        var count=clampi(ceili(r*(z-a)/4.),18,260)
        var last=Vector2.ZERO
        for j in range(count+1):
            var point=(p+Vector2.from_angle(lerpf(a,z,float(j)/count))*r).round()
            if j>0:
                n.draw_line(last,point,Color(color,.24),2.*w+2.)
                n.draw_line(last,point,Color(color,.80),maxf(1.,w*1.2))
                n.draw_line(last,point,Color("#fff0b0"),maxf(1.,w*.38))
            if posmod(j+phase,5)==0:
                var mote=point+Vector2.from_angle(lerpf(a,z,float(j)/count))*w*.5
                n.draw_rect(Rect2(mote.round(),Vector2(2,2)),Color("#fff0b0"))
            last=point
    return true