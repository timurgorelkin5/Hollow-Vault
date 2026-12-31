extends Node2D
# Hollow Vault 0.10 — original ImageGen artwork, identical native collision map.
# Only the backdrop and cosmetic fireplace are replaced. All five stations,
# furniture floor footprints and gate coordinates remain authoritative.
const Art=preload("res://Art.gd")
const BACK010=preload("res://Artwork/Refuge010/RefugeBack010.png")
const STATIONS=[Vector2(103,117),Vector2(103,231),Vector2(320,262),Vector2(537,117),Vector2(537,231)]
const ACCENTS=[Color("#85b6c4"),Color("#c4b87b"),Color("#bc9bd9"),Color("#dca26d"),Color("#99a6bc")]
const PORTAL=Vector2(320,78)
const REST_COLLIDERS=[Rect2(70,73,64,28),Rect2(506,73,64,28),Rect2(70,184,64,27),Rect2(506,184,64,27),Rect2(283,213,74,31),Rect2(195,156,55,26),Rect2(417,207,54,24),Rect2(195,269,52,22),Rect2(427,270,54,22)]
const BED_KAIN010=Vector2(102,87)
const MAIN_VFX010=Vector2(320,62)
const RUSH_VFX010=Vector2(407,64)
var fire:Node2D
class HearthFlame010 extends Node2D:
    var painter
    var clock=0.0
    var frame=-1
    func _ready():
        texture_filter=TEXTURE_FILTER_NEAREST
        painter=load("res://Art.gd").new(self)
    func _process(dt):
        if not is_visible_in_tree():return
        clock+=minf(dt,.10)
        var f=int(clock*16.)
        if f!=frame:frame=f;queue_redraw()
    func oval_height(x:float,y:float,t:float,j:int)->float:
        var base=-11.5+j*7.6
        var h=13.+3.9*sin(t*3.1+float(j)*1.84)+2.4*sin(t*5.2+float(j)*2.1)
        if j==1 or j==2:h+=5.
        var progress=clampf(y/maxf(h,1.),0.,1.)
        var c=base+sin(t*3.5+float(j)*1.3+progress*2.7)*progress*3.4
        var w=lerpf(9.2,2.1,progress)
        return 1.-pow((x-c)/w,2.)-progress*progress
    func _draw():
        if painter==null:return
        var t=float(frame)/16.
        var p=Vector2(320,233)
        # The approved bitmap has a dark opening and painted coals. Only the
        # physically rooted flames and sparks below animate; no doubled fire.
        painter.glow(p-Vector2(0,3),Color("#e77b33"),.25+.045*sin(t*3.2),56)
        painter.glow(p,Color("#f6b15a"),.13+.035*sin(t*4.9),36)
        for y in range(0,27):
            for x in range(-19,20):
                var f=-1.0
                for j in range(4):f=maxf(f,oval_height(float(x),float(y),t,j))
                if f<=0.0:continue
                # Contiguous pixel clusters and a slow inner convection band;
                # no random blinking pattern across whole texture.
                var heat=(1.-float(y)/27.)*.50+f*.42+.11*sin(float(y)*.46+float(x)*.25-t*5.)
                var c=Color("#9b3b22")
                if f>.14:c=Color("#d8662a")
                if heat>.42:c=Color("#f09835")
                if heat>.57:c=Color("#ffc05a")
                if heat>.73:c=Color("#ffe7a0")
                if f<.11 and y>9:c=Color("#b64f24")
                draw_rect(Rect2(p+Vector2(x,-y),Vector2.ONE),c)
        for i in range(14):
            var age=fposmod(t*(.42+.035*(i%4))+float(i)*.143,1.)
            var x=roundf(p.x-15.+float(i%8)*4.+sin(float(i)+age*6.)*age*4.)
            var y=roundf(p.y-3.-age*(20.+float(i%5)*3.))
            if y<201. or x<294. or x>346.:continue
            var c=Color("#ffc16c") if i%3==0 else Color("#d77637")
            c.a=(1.-age)*.86
            draw_rect(Rect2(x,y,1 if i%5 else 2,1),c)
        # Glowing coal pixels stay seeded at their actual ember bed.
        for i in range(22):
            var x=p.x-16+float(i%11)*3.
            var y=p.y+float(i/11)
            var pulse=.5+.5*sin(t*(3.+i%3)+float(i)*1.71)
            if pulse>.43:draw_rect(Rect2(Vector2(x,y).round(),Vector2.ONE),Color(1.,.33+pulse*.26,.08,.3+pulse*.38))
func _ready():
    texture_filter=TEXTURE_FILTER_NEAREST
    fire=HearthFlame010.new()
    add_child(fire)
    queue_redraw()
func _draw():
    draw_texture(BACK010,Vector2.ZERO)
