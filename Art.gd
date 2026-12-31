extends RefCounted
const Catalog129=preload("res://WeaponCatalog129.gd")
const FLOORS=[Color("#34454f"),Color("#322c40"),Color("#3b3033"),Color("#292835"),Color("#243e3e"),Color("#46372d"),Color("#303047"),Color("#283829"),Color("#3a3540"),Color("#251d34")]
const WALLS=[Color("#354750"),Color("#3f354f"),Color("#4a3835"),Color("#353244"),Color("#314c46"),Color("#534335"),Color("#3e3a58"),Color("#383c2a"),Color("#51404f"),Color("#34213e")]
const LIGHT=[Color("#55c4ca"),Color("#69d8ba"),Color("#ff973a"),Color("#dc62ad"),Color("#5fe0ab"),Color("#e47159"),Color("#aba6f4"),Color("#b7c86a"),Color("#bd89cc"),Color("#ef67b1")]
const SKIN=[Color("#d5a77e"),Color("#dfbfa1"),Color("#edcfbd"),Color("#bc885f"),Color("#d0a68d")]
const HAIR=[Color("#262832"),Color("#b1a695"),Color("#e2dfd4"),Color("#76503d"),Color("#161d29")]
const COAT=[Color("#445d73"),Color("#526444"),Color("#65517b"),Color("#9a6947"),Color("#354052")]
var n:Node2D
var light_tex:ImageTexture
var sprites={}
func _init(node:Node2D):
	n=node
	var im=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d=Vector2(x-31.5,y-31.5).length()/32.
			im.set_pixel(x,y,Color(1,1,1,pow(maxf(0.0,1.0-d*d),3.0)*.62))
	light_tex=ImageTexture.create_from_image(im)
func asset(name:String)->Texture2D:
	var key="asset:"+name
	if sprites.has(key):return sprites[key]
	var path="res://Artwork/"+name+".png"
	if name.begins_with("weapon_") and Catalog129.new_id(int(name.substr(7))):path="res://Artwork/WeaponIcons129/"+name+".png"
	if ResourceLoader.exists(path):
		var tex=load(path)
		sprites[key]=tex
		return tex
	return null
func material(b:int,k:int)->Texture2D:
	return asset("mat_%d_%d"%[b,k])
func surface(r:Rect2,b:int,k:int,tint:Color=Color.WHITE):
	var tex=material(b,k)
	if tex==null:
		n.draw_rect(r,WALLS[b]*tint)
		return
	# Texture coordinates stay on one consistent pixel grid. Small regions repeat every 64 pixels.
	var j=0
	while j<int(r.size.y):
		var hh=mini(16,int(r.size.y)-j)
		var i=0
		while i<int(r.size.x):
			var ww=mini(16,int(r.size.x)-i)
			n.draw_texture_rect_region(tex,Rect2(r.position+Vector2(i,j),Vector2(ww,hh)),Rect2(posmod(i,64),posmod(j,64),ww,hh),tint)
			i+=16
		j+=16
func patch_poly(points:PackedVector2Array,b:int,k:int,tint:Color):
	var tex=material(b,k)
	if tex==null:return
	var minp=points[0];var maxp=points[0]
	for p in points:
		minp=Vector2(minf(minp.x,p.x),minf(minp.y,p.y));maxp=Vector2(maxf(maxp.x,p.x),maxf(maxp.y,p.y))
	var uv=PackedVector2Array()
	for p in points:uv.append((p-minp)/(maxp-minp))
	n.draw_polygon(points,PackedColorArray([tint]),uv,tex)

func rect(x:float,y:float,w:float,h:float,c:Color):n.draw_rect(Rect2(floor(x),floor(y),w,h),c)
func block(p:Vector2,s:Vector2,c:Color):
	var x=int(p.x);var y=int(p.y);var w=int(s.x);var hh=int(s.y)
	rect(x,y,w,hh,c.darkened(.48))
	rect(x+1,y+1,w-2,hh-2,c)
	rect(x+2,y+1,w-3,1,c.lightened(.23))
	rect(x+1,y+2,1,hh-3,c.lightened(.10))
	rect(x+2,y+hh-2,w-3,1,c.darkened(.27))
	rect(x+w-2,y+2,1,hh-3,c.darkened(.18))
	if w>6 and hh>5:
		for i in range(3):
			var xx=x+2+int(h(x+i,y,13)*maxi(1,w-4));var yy=y+2+int(h(x,y+i,7)*maxi(1,hh-4))
			rect(xx,yy,1,1,c.lightened(.07) if i==0 else c.darkened(.09))
func h(x:int,y:int,s:int)->float:
	var a=posmod((x+2317)*(y+701)*97+(x+13)*(x+7)*311+(y+5)*757+s*1193,104729)
	return float(a%997)/996.
func tile(x:int,y:int,b:int,s:int):
	var tex=material(b,0)
	if tex!=null:
		var tint=Color(.66,.70,.74) if b not in [3,6,9] else Color(.57,.60,.69)
		n.draw_texture_rect_region(tex,Rect2(x,y,16,16),Rect2(posmod(x,64),posmod(y,64),16,16),tint)
		return
	var c=FLOORS[b].darkened(h(x,y,s)*.20)
	rect(x,y,16,16,c.darkened(.44))
	var dx=1+int(h(x,y,s+4)>.65);var dy=1+int(h(x,y,s+5)>.74)
	rect(x+dx,y+dy,15-dx,15-dy,c)
	rect(x+dx+1,y+dy,13-dx,1,c.lightened(.12))
	rect(x+dx,y+dy+1,1,12-dy,c.lightened(.06))
	rect(x+dx+1,y+14,13-dx,1,c.darkened(.28))
	if h(x,y,s+1)>.75:
		var v=Vector2(x+int(h(x,y,s+2)*7)+2,y+2)
		n.draw_polyline(PackedVector2Array([v,v+Vector2(3,3),v+Vector2(2,6),v+Vector2(6,9)]),c.darkened(.35),1)
		rect(v.x+2,v.y+7,2,1,c.lightened(.14))
	for i in range(8):
		var xx=x+2+int(h(x+i,y,s)*11)
		var yy=y+2+int(h(x,y+i,s+3)*11)
		rect(xx,yy,1,1,c.lightened(.07) if i%2 else c.darkened(.13))
func wall(x:int,y:int,b:int,s:int):
	var tex=material(b,1)
	if tex!=null:
		n.draw_texture_rect_region(tex,Rect2(x,y,16,16),Rect2(posmod(x,64),posmod(y,64),16,16),Color(.97,.98,1.0))
		return
	var c=WALLS[b]
	rect(x,y,16,16,c.darkened(.35))
	for row in range(2):
		var off=4 if row==1 else 0
		for i in range(-1,2):
			var xl=x+i*8+off
			var xx=maxi(x,xl)
			var w=mini(x+16,xl+8)-xx
			if w>2:
				block(Vector2(xx,y+row*7+1),Vector2(w,7),c.darkened(h(xx,y,s)*.20))
	rect(x,y,16,2,c.lightened(.19))
	rect(x,y+15,16,1,c.darkened(.24))
func glow(p:Vector2,c:Color,a:float=1.0,r:float=26.0):
	n.draw_texture_rect(light_tex,Rect2(p-Vector2(r,r),Vector2(r*2,r*2)),false,Color(c.r,c.g,c.b,minf(a,.98)))
func torch(p:Vector2,b:int,t:float):
	var c=LIGHT[b] if b!=0 else Color("#ffb85b")
	var env_torch1212=asset("Environment1212/torch_%d"%b)
	if env_torch1212!=null and env_torch1212.get_size()==Vector2(240,30):
		glow(p,c,.55+sin(t*9+p.x)*.10,29)
		var f1212=posmod(floori(t*12.+p.x*.05+p.y*.03),12)
		n.draw_texture_rect_region(env_torch1212,Rect2(p.round()-Vector2(10,18),Vector2(20,30)),Rect2(f1212*20,0,20,30),Color.WHITE,false,true)
		return
	var native_torch=asset("WorldSurface110/surface_%d_torch"%b)
	if native_torch!=null and native_torch.get_size()==Vector2(160,30):
		# Relief shader provides true local dynamic reflected light; this reduced emission halo only softens the flame.
		glow(p,c,.55+sin(t*9+p.x)*.10,29)
		var f=posmod(int(t*8.+p.x*.05+p.y*.03),8)
		n.draw_texture_rect_region(native_torch,Rect2(p.round()-Vector2(10,18),Vector2(20,30)),Rect2(f*20,0,20,30),Color.WHITE,false,true)
		return
	glow(p,c,.94+sin(t*9+p.x)*.14,40)
	rect(p.x-2,p.y-2,4,10,Color("#423039"))
	rect(p.x-3,p.y+3,6,2,Color("#99806b"))
	rect(p.x-2,p.y-7,4,8,c.darkened(.3))
	rect(p.x-1,p.y-9-int(sin(t*11+p.x)),2,8,c)
	rect(p.x,p.y-4,2,4,Color("#fff4d1"))
func prop(p:Vector2,b:int,k:int,t:float):
	var tex=asset("prop_%d_%d"%[b,clampi(k,0,3)])
	if tex!=null:
		var maxsize=[43.,27.,21.,20.][clampi(k,0,3)]
		var sz=tex.get_size()*maxsize/maxf(tex.get_width(),tex.get_height())
		var q=p+Vector2(0,4)
		n.draw_texture_rect(tex,Rect2(q-Vector2(sz.x/2,sz.y),sz),false)
		if b!=0 and k==1:glow(q-Vector2(0,sz.y*.5),LIGHT[b],.40,19)
		return
	var c=WALLS[b]; var l=LIGHT[b]
	if k==0:
		rect(p.x-11,p.y+5,22,6,Color("#10151d"))
		block(p-Vector2(10,4),Vector2(20,12),c.darkened(.2))
		block(p-Vector2(7,24),Vector2(14,29),c)
		for j in range(3):rect(p.x-5+j*4,p.y-19,1,21,c.darkened(.3))
		block(p-Vector2(10,28),Vector2(20,8),c.lightened(.1))
	elif k==1:
		if b==1:
			rect(p.x-2,p.y-3,4,14,Color("#877c9f"))
			rect(p.x-8,p.y-9,16,7,l.darkened(.6));rect(p.x-5,p.y-12,10,5,l.darkened(.3));rect(p.x-3,p.y-10,2,2,l.lightened(.5));rect(p.x+3,p.y-6,2,2,l)
			glow(p,l,.7,18)
		elif b==2:
			block(p-Vector2(10,10),Vector2(20,20),c)
			for j in range(4):rect(p.x-7+j*4,p.y-7,2,14,Color("#db6132").lightened(.1*sin(t*4+j)))
			glow(p,l,.8,20)
		elif b==3:
			for j in range(3):
				n.draw_line(p+Vector2(-8+j*4,4),p+Vector2(j*4-4,-6),l.darkened(.15),1)
			glow(p,l,.6,18)
		else:
			block(p-Vector2(12,9),Vector2(24,18),c.lightened(.12))
			block(p-Vector2(8,7),Vector2(16,12),c.darkened(.14))
			rect(p.x-4,p.y-4,8,2,Color("#81908d"))
	else:
		var och=Color("#685249")
		rect(p.x-5,p.y-3,10,10,och.darkened(.6));rect(p.x-4,p.y-5,8,9,och);rect(p.x-3,p.y-6,6,3,och.lightened(.35));rect(p.x-2,p.y-3,2,6,och.lightened(.14))
# Original hand-shaped pixel sprites. Palette and silhouettes differ by class.
func polygon(points:Array,c:Color):
	n.draw_colored_polygon(PackedVector2Array(points),c)
func pixel_sprite(rows:Array,palette:Dictionary,key:String)->ImageTexture:
	if sprites.has(key):return sprites[key]
	var w=0
	for row in rows:w=maxi(w,row.length())
	var im=Image.create(w,rows.size(),false,Image.FORMAT_RGBA8)
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var ch=rows[y][x]
			if palette.has(ch):im.set_pixel(x,y,palette[ch])
	var tex=ImageTexture.create_from_image(im);sprites[key]=tex
	return tex
func hero_tex(id:int,step:int)->Texture2D:
	var generated=asset("hero_%d_%d"%[id,step])
	if generated!=null:return generated
	var hair=HAIR[id];var skin=SKIN[id];var coat=COAT[id]
	var pal={ "o":Color("#121722"),"h":hair,"H":hair.lightened(.17),"s":skin,"S":skin.lightened(.16),"d":skin.darkened(.25),"e":Color("#1c222b"),"w":Color("#c1cdd0"),"c":coat,"C":coat.lightened(.20),"D":coat.darkened(.32),"m":Color("#727b83"),"M":Color("#9da8ae"),"b":Color("#42342e"),"B":Color("#a07b51"),"l":Color("#586777"),"L":Color("#788997"),"a":Color("#c3a78a")}
	var rows=[
		".......oooooo.......",
		".....oohHHHHhoo.....",
		"....ohHHhhhhHHho....",
		"...ohhhhhhhhhhhho...",
		"...ohhssssssshhho...",
		"...ohsSSSSSSShhho...",
		"...odsSSSSSSSsdo...",
		"...odsweSSewsdo...",
		"....osseeSeeSso....",
		"....osSSSsSSsso....",
		".....odssddsoo.....",
		"....ooDDCCDDoo.....",
		"...oCCcCLLCcCoo....",
		"..oDCCccllccCco....",
		"..oDdoCmmCCoddo....",
		"..oDsoCmMCCosdo....",
		"...odoCcbCCodo.....",
		"...oDCCbBBbCDoo....",
		"...ooDCDDDDCDoo....",
		"...oDooDDDDooDo....",
		".....olloll o.......".replace(" ","."),
		".....oLlolLo.......",
		".....oBBooBBo......",
		".....ooooooo......."]
	if id==1:
		rows[1]=".....ooHHHHHHoo.....";rows[2]="....oHHHHhHHHHHo....";rows[3]="...oHHHhhhhHHHHHo...";rows[4]="...ohhssssssshhho...";rows[5]="...oaassssssaahho...";rows[9]="...ohhSSSsSSshho...";rows[10]="...ohhdssddshhoo...";rows[12]="...oCCcBCCCcCoo....";rows[13]="..oDCCcBCCCcCco...."
	elif id==2:
		rows[1]=".....ooHHHHHHoo.....";rows[2]="....oHHHHHHHHHHo....";rows[3]="...oHHhhhhhhHHHHo...";rows[4]="..oHhsssssssshHHo...";rows[5]="..oHhsSSSSSSshHHo...";rows[6]="..oHhsSSSSSSshHHo...";rows[8]="..oHhsseeSeeshHHo...";rows[9]="..oHhsSSSsSSshHHo...";rows[10]="..oHhodssddsohHHo...";rows[11]="..oHhDDCCDDDhHoo...";rows[17]="...oCCcBMBcCCoo....";rows[18]="..oDDDCCCCC DDDoo...".replace(" ","");rows[19]="..oDDDDCDCDDDDDoo...";rows[20]="..oDDCDDDDDCDDDoo..."
	elif id==3:
		rows[1]=".......oooooo.......";rows[2]=".....ooddsssdoo.....";rows[3]="....odssssssssdo....";rows[4]="...odssSSSSsssdo....";rows[5]="...odssssssssssdo...";rows[9]="....ohhssshhhho....";rows[10]=".....ohhhhhhhoo....";rows[12]="...oddcCCCCddoo....";rows[13]="..odddcCCCCddd o...".replace(" ","");rows[14]="..osdocmmccodso....";rows[15]="..osdocMMccodso...."
	elif id==4:
		rows[0]="......oo..oo........";rows[1]="....oohHooHhoo......";rows[2]="...ohhHHHHhhHHoo....";rows[3]="..ohhhhhhhhhhhhho...";rows[4]="...ohhsshhssshhho...";rows[5]="...ohsSShhSSShhho...";rows[10]=".....odssddsoo.....";rows[11]="...oooLLCLLLoo.....";rows[12]="..oLLLcLLLCCoo.....";rows[13]=".oLLDCCCCCcCco....."
	if step==1:
		rows[20]="....olllolLo........";rows[21]="....oLLloBlo........";rows[22]="....oBBooBBo........";rows[23]="....ooooooo........."
	elif step==2:
		rows[20]=".....oLlollloo......";rows[21]=".....oBLoLLLo.......";rows[22]=".....oBooBBBo.......";rows[23]=".....oooooooo......."
	return pixel_sprite(rows,pal,"hero"+str(id)+":"+str(step))
func weapon_at(p:Vector2,a:Vector2,w:int):
	if Catalog129.new_id(w):
		var bank=asset("WeaponCels091/weapon_%d"%w)
		if bank!=null and bank.get_size()==Vector2(512,512):
			var angle=posmod(roundi(a.angle()/TAU*64.),64)
			n.draw_texture_rect_region(bank,Rect2(p.round()-Vector2(32,32),Vector2(64,64)),Rect2((angle%8)*64,floori(float(angle)/8.)*64,64,64),Color.WHITE,false,true)
			return
		# No misleading old pistol silhouette for missing art.
		return
	var tex=asset("weapon_%d"%w)
	if tex!=null:
		var d=a.normalized()
		var v=Vector2(-d.y,d.x)
		var widths:Array[float]=[21.,18.,21.,25.,16.,25.,19.,23.,24.,25.,28.,24.,25.,27.,26.,28.,23.,26.,28.,24.,26.,37.,33.,32.,32.,27.,36.]
		var size=tex.get_size()*(widths[clampi(w,0,widths.size()-1)]/tex.get_width())
		var start=p-d*2-v*size.y/2
		var ps=PackedVector2Array([start,start+d*size.x,start+d*size.x+v*size.y,start+v*size.y])
		n.draw_polygon(ps,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),tex)
		return
	var d=a.normalized();var v=Vector2(-d.y,d.x)
	var ink=Color("#151b23")
	if w in [0,4,16]:
		var l=18. if w==0 else 11.
		polygon([p-v*2,p+d*l-v*2,p+d*(l+4),p+d*l+v*2,p+v*2],ink)
		polygon([p+d*2-v,p+d*l-v,p+d*(l+3),p+d*l+v,p+d*2+v],Color("#a7c7cf"))
		n.draw_line(p+d*4-v,p+d*l-v,Color("#dcebec"),1)
		n.draw_line(p-v*4,p+v*4,Color("#b28a55"),2)
	elif w==3:
		n.draw_line(p-d*4,p+d*17,ink,5);n.draw_line(p,p+d*16,Color("#876447"),3)
		polygon([p+d*12-v*7,p+d*22-v*7,p+d*22+v*7,p+d*12+v*7],ink)
		polygon([p+d*13-v*6,p+d*21-v*6,p+d*21+v*5,p+d*13+v*5],Color("#687e89"))
		n.draw_line(p+d*14-v*5,p+d*20-v*5,Color("#a6bac0"),2)
	elif w==5 or w==8:
		n.draw_line(p-d*5,p+d*18,ink,4);n.draw_line(p-d*4,p+d*17,Color("#796151"),2)
		var c=Color("#a28ee5") if w==5 else Color("#a7e8f3")
		glow(p+d*19,c,.8,12);polygon([p+d*14,p+d*19-v*5,p+d*25,p+d*19+v*5],c);n.draw_line(p+d*17,p+d*23,Color("#e2f6ff"),1)
	elif w==2:
		n.draw_line(p-d*3,p+d*16,ink,5);n.draw_line(p-d*2,p+d*16,Color("#977d5b"),3)
		n.draw_line(p+d*12-v*9,p+d*6,Color("#a8b7b6"),2);n.draw_line(p+d*6,p+d*12+v*9,Color("#a8b7b6"),2)
		n.draw_line(p+d*12-v*9,p+d*12+v*9,Color("#a0a9a1"),1)
		n.draw_line(p+d*9,p+d*20,Color("#e4d7b4"),1)
	else:
		n.draw_line(p-d*2,p+d*17,ink,6);n.draw_line(p-d*1,p+d*14,Color("#71838d"),4);n.draw_line(p+d*3-v,p+d*17-v,Color("#b4c7cc"),1)
		n.draw_line(p,p-v*6,Color("#88664b"),3)
func hero(p:Vector2,id:int,t:float,moving:bool,face:float=1.0,armed:bool=true):
	var bob=int(sin(t*13)) if moving else 0
	var step=1+int(posmod(int(t*9),2)) if moving else 0
	var tex=hero_tex(id,step)
	var sz=tex.get_size()*30./tex.get_height()
	n.draw_circle(p+Vector2(0,4),8,Color(0,0,0,.26))
	var r=Rect2(Vector2(floor(p.x-sz.x/2),floor(p.y-sz.y+7+bob)),sz)
	if face<0:r=Rect2(r.position+Vector2(sz.x,0),Vector2(-sz.x,sz.y))
	n.draw_texture_rect(tex,r,false,Color(1.13,1.13,1.13))
	if armed:weapon_at(p+Vector2(5,-3),Vector2(.86,-.5),[16,2,5,3,4][id])
func enemy_tex(b:int,k:int)->Texture2D:
	var generated=asset("enemy_%d_%d"%[b,k])
	if generated!=null:return generated
	var c=WALLS[b].lightened(.28);var a=LIGHT[b]
	var pal={"o":Color("#10141d"),"c":c,"C":c.lightened(.27),"D":c.darkened(.35),"a":a,"A":a.lightened(.5),"x":Color("#2b2636"),"s":Color("#c3c4b0"),"S":Color("#e0e0cb"),"d":Color("#8b8b7b"),"w":Color("#859d9e"),"r":Color("#8a6450")}
	var rows=[]
	if b==0 and k==2:
		rows=[".....oooooo.....","....oAaaaAAo....","...oAAaaaaaAo...","..oAAaaaaaaaAo..","..oAxoaaoxaaAo..","..oAooaa ooaAo..".replace(" ",""),"..oAaaaoxaaaAo..","..oaaaaaaaAaoo..","..oAaaaaaaaado..","...oaaAaaaadoo..","...oaadaadao....","..oaaoodooo.....","..ooaoodoo......","...ooo.........."]
	elif b==0 and k==0:
		rows=["....oooooo......","...oSSsssso.....","..oSSSSsssso....","..oSSooSooSo....","..oSoooSooodo...","...oSSSooSdo....","....oddSddo.....",".....oSoo.......","...ooSSSoo......","..oSosdSoSo.....",".oSooSSSoooSo...",".oS.ooSSoo.oSo..","....oSddSo......","....oSo dSo.....".replace(" ",""),"...oSo..oSo.....","...ooo..ooo....."]
	elif b==0:
		rows=["....oooooo......","...oCCCCCCo.....","..oCCCCccCCo....","..oCCoCCoCCo....","..oCDaCCaDCo....","...oCDDDDCo.....","....omccoo......".replace("m","w"),"...oCCCCCoo.....","..oCwCCwCCoo....",".oCCcDCcDCCo....",".oDowCCCwoDo....","..ooDCCCDo o....".replace(" ","."),"....owDwo.......","....oCDoCoo.....","...oCDoCCDo.....","...ooooooo......"]
	elif b==1 and k==0:
		rows=[".....oooooo.....","...ooaaaaAaoo...","..oaAaaaaaaaao..",".oaAaaaAAaaaaao.","oaaaaaaa aaaaaao".replace(" ","a"),"oaaAaoaaaaAaaao.","..ooaooaoooaoo..","....occCCco.....","...oCaaCaCoo....","..oDCcCCcCDo....",".oCCoCCCooCCo...","..ooCCDDCooo....","....oCooCo......","...oDCoDCo......","...ooooooo......"]
	elif b==1 and k==1:
		rows=["................","...oo......oo...","..oCCo....oCCo..",".oCooCo..oCo oCo".replace(" ",""),"oCo...oooo...oCo","oCo..oCCCCo..oCo",".oo.oCCaCCo.oo..","...oCCaaCCCo....",".ooCCaaAaCCoo...","oCo.oCDDDCo.oCo.","oCo..ooooo..oCo.",".oCo......oCo...","..oo......oo...."]
	elif b==1:
		rows=[".....ooooo......","...ooCaaaCoo....","..oCaaAAAaaCo...","..oCCaaaaCCCo...","...oCCooCCCo....","....oAaaAo......","...oCCaaCCo.....","..oCCaaCCCDoo...","..oCDoDooDCo....","..oC oDo oCo....".replace(" ","."),"..oo.ooo.ooo...."]
	elif b==2 and k==0:
		rows=[".....oooooo.....","...ooCCaCCoo....","..oCCCaCCaCCo...","..oCooaCCooCo...","..oCCaCCaCCCo...","...oCCaaCCCo....","..ooCDDDCCoo....",".oCCCaCCaCCCo...","oCCaCCaaCCaCCo..","oCCoCCCaCCoCCo..",".oo.DCCaCD.oo...","....oCCoCo......","...oCCOoCCo.....".replace("O","o"),"...ooooooo......"]
	elif b==2 and k==1:
		rows=["......oo........",".....oaao.......","....oaAAao......","...oaAAaAAo.....","..oaAAAaaAAo....","..oaaoxxoaao....","..oaaAxxAaao....","...oaaaAaao.....","..oaaAaaAao.....","...oaaAaaao.....","....oaaooa......","...oao..oo......","....oo.........."]
	elif b==2:
		rows=[".....ooooo......","....oCCCCCoo....","...oCCaaCCo.....","..oCCxCCxCCo....","..oCaoCCoaCo....","...oCCaaCCo.....","....ooCCoo......","...oDDCCCDoo....","..oDDCaaCDDDoo..",".oDDooCCooDDDo..","..oDDCaaCDDDoo..","....oDDDDDo.....","...oDDooDDDo....","...ooooooo......"]
	elif b==3 and k==2:
		rows=["................","......oo........","....ooaaoo......","..ooaAAAaaoo....",".oaAAaaaaAAao...","oAAaaoxxoaaAAo..","oAaaaoxxoaaaAo..",".oaAAaaaaAAao...","..ooaAAAaaoo....","....ooaaoo......","......oo........"]
	elif b==3 and k==1:
		rows=["......oo........",".....oAAo.......","....oAaaAo......","...oAaccaAo.....","..oAaccCcaAo....",".oAacCaaCcaAo...","oAacCaAAaCcaAo..",".oAacCaaCcaAo...","..oAaccCcaAo....","...oAaccaAo.....","....oAaaAo......",".....oAAo.......","......oo........"]
	else:
		rows=[".....oooooo.....","....oDDCCDDoo...","...oDDCCCDDDDo..","...oDDaaDDDDDo..","..oDDaooaoDDDo..","..oDDDDDDDDDDo..","...oDDDCCDDDo...","..oDDcCCCDDDo...","..oDDCaaCDDDDo..",".oDDDDDDDDDDDDo.","..oDDDDDDDDDo...","...ooDDDDoo.....","....oDooDo......","...ooooooo......"]
	return pixel_sprite(rows,pal,"enemy"+str(b)+":"+str(k))
func enemy(p:Vector2,b:int,k:int,t:float,boss:bool,flash:bool,phase:int=1):
	var c=LIGHT[b]
	var q=p+Vector2(0,int(sin(t*7+p.x)*1.5))
	var tex=asset("boss_%d_phase%d"%[b,phase]) if boss else enemy_tex(b,k)
	if tex==null:tex=enemy_tex(b,k)
	var mul=84./maxf(tex.get_width(),tex.get_height()) if boss else 29./maxf(tex.get_width(),tex.get_height())
	var sz=tex.get_size()*mul
	n.draw_circle(q+Vector2(0,5),10*mul,Color(0,0,0,.27))
	n.draw_texture_rect(tex,Rect2(q-Vector2(sz.x/2,sz.y*.79),sz),false,Color(1.18,1.18,1.18) if not flash else Color(1.7,1.7,1.7))
	if boss:glow(q-Vector2(0,10),c,.3,39)
