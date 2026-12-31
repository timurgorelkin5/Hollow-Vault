extends Node2D
## Native 2.5D per-pixel light response, no texture pulsing/stretching.
## Height-derived surface normals preserve dark seams and light raised stone edges.
const ROOT="res://Artwork/WorldSurface110/"
const CODE="""
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float time_value=0.0;
uniform vec3 light_tint=vec3(1.0,0.64,0.29);
uniform bool gate_n=false;
uniform bool gate_e=false;
uniform bool gate_s=false;
uniform bool gate_w=false;
float emit(vec2 px,vec3 norm,vec2 center,float phase){
 vec2 d=center-px;
 float r=length(d);
 float fall=pow(max(0.0,1.0-r/70.0),1.65);
 vec3 ld=normalize(vec3(d,15.0));
 float nd=max(dot(norm,ld),0.0);
 float rim=clamp(1.0-norm.z,0.0,1.0);
 float f=0.86+sin(time_value*7.7+phase)*0.16+sin(time_value*13.9+phase*0.41)*0.09;
 float response=fall*f*(0.085+0.29*pow(nd,1.7)+0.75*pow(max(0.0,nd-0.18),1.65)*rim);
 return response;
}
void fragment(){
 vec2 px=floor(UV*vec2(640.0,360.0))+vec2(0.5);
 vec4 nm=texture(TEXTURE,(px)/vec2(640.0,360.0));
 vec3 norm=normalize(nm.rgb*2.0-1.0);
 bool hole=(gate_n&&px.x>=288.0&&px.x<352.0&&px.y<64.0)||(gate_s&&px.x>=288.0&&px.x<352.0&&px.y>=320.0)||(gate_w&&px.x<48.0&&px.y>=160.0&&px.y<224.0)||(gate_e&&px.x>=592.0&&px.y>=160.0&&px.y<224.0);
 float a=emit(px,norm,vec2(88.0,61.0),0.0)+emit(px,norm,vec2(239.0,61.0),2.71)+emit(px,norm,vec2(401.0,61.0),5.41)+emit(px,norm,vec2(552.0,61.0),8.12)+emit(px,norm,vec2(65.0,298.0),10.80)+emit(px,norm,vec2(575.0,298.0),13.5);
 a=clamp(a*nm.a*0.96,0.0,0.66);
 COLOR=vec4(light_tint, hole ? 0.0 : a);
}
"""
const COLORS=[Color("#ffb85b"),Color("#69d8ba"),Color("#ff973a"),Color("#dc62ad"),Color("#5fe0ab"),Color("#e47159"),Color("#aba6f4"),Color("#b7c86a"),Color("#bd89cc"),Color("#ef67b1")]
var sprite:Sprite2D
var sm:ShaderMaterial
var time_value:float=0.
var active:bool=false
func _ready():
	sprite=Sprite2D.new();sprite.centered=false;sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;add_child(sprite)
	var sh=Shader.new();sh.code=CODE;sm=ShaderMaterial.new();sm.shader=sh;sprite.material=sm
	set_process(false);visible=false
func change(b:int,seed:int,links:int,on:bool=true):
	if not on or b<0 or b>=COLORS.size():
		active=false;visible=false;set_process(false);return
	var variant=0 if posmod(seed*37+17*127+seed*17*11,9973)%2==0 else 1
	var path=ROOT+"surface_%d_normal%d.png"%[b,variant]
	if not ResourceLoader.exists(path):active=false;visible=false;set_process(false);return
	var tex:Texture2D=load(path)
	if tex==null or tex.get_size()!=Vector2(640,360):active=false;visible=false;set_process(false);return
	sprite.texture=tex;active=true;visible=true;set_process(true)
	var c:Color=COLORS[b];sm.set_shader_parameter("light_tint",Vector3(c.r,c.g,c.b));sm.set_shader_parameter("gate_n",bool(links&1));sm.set_shader_parameter("gate_e",bool(links&2));sm.set_shader_parameter("gate_s",bool(links&4));sm.set_shader_parameter("gate_w",bool(links&8));sm.set_shader_parameter("time_value",time_value)
func _process(d:float):
	if not active:return
	time_value+=minf(d,.1);sm.set_shader_parameter("time_value",time_value)
