extends RefCounted
## Inline gamepad pictograms. Native hand-authored pixel atlas, no imported assets.
## Start at U+E100, 32 codepoints reserved per controller family.
const FAMILIES = ["xbox","ps4","ps5","generic"]
const KEYS = ["a","b","x","y","lb","rb","lt","rt","l3","r3","start","back","dpad_up","dpad_down","dpad_left","dpad_right","ls","rs","dpad","touchpad","guide"]
const CODEPOINT = 0xE100
const PALETTE = {".":"00000000","o":"130e15","s":"2d2634","b":"49414a","h":"86776d","l":"b4a58c","w":"fff2d6","g":"80e66d","r":"ff6e6c","c":"72d1ff","y":"ffe278","p":"f5a9ee","n":"d2dbe7","v":"536471","a":"d3ad69","t":"9bd3cf","i":"eef4ff","z":"807c8c","k":"17262d","d":"313e51","e":"bfebef"}
const PIXELS = [
	["..ooooo..",".olhhhho.","olssgssbo","obsgsgsbo","obsgggsbo","obsgsgsbo","obsgsgsbo",".obbbbbo.","..ooooo.."], # xbox a
	["..ooooo..",".olhhhho.","olsrrssbo","obsrsrsbo","obsrrssbo","obsrsrsbo","obsrrssbo",".obbbbbo.","..ooooo.."], # xbox b
	["..ooooo..",".olhhhho.","olscscsbo","obscscsbo","obsscssbo","obscscsbo","obscscsbo",".obbbbbo.","..ooooo.."], # xbox x
	["..ooooo..",".olhhhho.","olsysysbo","obsysysbo","obssyssbo","obssyssbo","obssyssbo",".obbbbbo.","..ooooo.."], # xbox y
	["...........",".ooooooooo.","ohwhhhwwhho","oswssswswso","oswssswwsso","oswssswswso","obwwwbwwbbo",".ooooooooo.","..........."], # xbox lb
	["...........",".ooooooooo.","ohwwhhwwhho","oswswswswso","oswwsswwsso","oswswswswso","obwbwbwwbbo",".ooooooooo.","..........."], # xbox rb
	[".oooo......","ohhhhooooo.","ohwhhhwwwho","oswsssswsso","oswsssswsso","oswsssswsso","obwwwbbwbbo",".ooooooooo.","..........."], # xbox lt
	[".oooo......","ohhhhooooo.","ohwwhhwwwho","oswswsswsso","oswwssswsso","oswswsswsso","obwbwbbwbbo",".ooooooooo.","..........."], # xbox rt
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # xbox l3
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # xbox r3
	["...........",".ooooooooo.","ohhnnnnnhho","ossssssssso","ossnnnnnsso","ossssssssso","obbnnnnnbbo",".ooooooooo.","..........."], # xbox start
	["...........",".ooooooooo.","ohhnnnhhhho","ossnsnsssso","ossnnnnnsso","ossssnsnsso","obbbbnnnbbo",".ooooooooo.","..........."], # xbox back
	["...ooo...","...oao...","...owo...","oooohoooo","ohbbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # xbox dpad_up
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbbho","ooobobooo","...owo...","...oao...","...ooo..."], # xbox dpad_down
	["...ooo...","...olo...","...obo...","oooohoooo","oawbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # xbox dpad_left
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbwao","ooobobooo","...obo...","...obo...","...ooo..."], # xbox dpad_right
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","obsnnnsbo",".obbbbbo.","..obobo..","..ooooo.."], # xbox ls
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","obsnsnsbo",".obbbbbo.","..obobo..","..ooooo.."], # xbox rs
	["...ooo...","...ono...","...owo...","oooohoooo","onwbbbwno","ooobobooo","...owo...","...ono...","...ooo..."], # xbox dpad
	["...........","..ooooooo..",".ohhhhhhhho","ohsssssssbo","ohsbsbsbsbo","obsbsbsbsbo",".obbbbbbbo.","..ooooooo..","..........."], # xbox touchpad
	["..ooooo..",".olhhhho.","olgsssgbo","obsgsgsbo","obssgssbo","obsgsgsbo","obgsssgbo",".obbbbbo.","..ooooo.."], # xbox guide
	["..ooooo..",".olhhhho.","olcssscbo","obscscsbo","obsscssbo","obscscsbo","obcssscbo",".obbbbbo.","..ooooo.."], # ps4 a
	["..ooooo..",".olhhhho.","olsrrrsbo","obrsssrbo","obrsssrbo","obrsssrbo","obsrrrsbo",".obbbbbo.","..ooooo.."], # ps4 b
	["..ooooo..",".olhhhho.","olpppppbo","obpssspbo","obpssspbo","obpssspbo","obpppppbo",".obbbbbo.","..ooooo.."], # ps4 x
	["..ooooo..",".olhhhho.","olssgssbo","obsgsgsbo","obsgsgsbo","obgsssgbo","obgggggbo",".obbbbbo.","..ooooo.."], # ps4 y
	["...........",".ooooooooo.","ohnhhhhnhho","osnsssnnsso","osnssssnsso","osnssssnsso","obnnnbnnnbo",".ooooooooo.","..........."], # ps4 lb
	["...........",".ooooooooo.","ohnnhhhnhho","osnsnsnnsso","osnnsssnsso","osnsnssnsso","obnbnbnnnbo",".ooooooooo.","..........."], # ps4 rb
	[".oooo......","ohhhhooooo.","ohnhhhnnhho","osnsssssnso","osnssssnsso","osnsssnssso","obnnnbnnnbo",".ooooooooo.","..........."], # ps4 lt
	[".oooo......","ohhhhooooo.","ohnnhhnnhho","osnsnsssnso","osnnsssnsso","osnsnsnssso","obnbnbnnnbo",".ooooooooo.","..........."], # ps4 rt
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # ps4 l3
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # ps4 r3
	[".............","..ooooooooo..","ohhhnhhnnhhho","ossnsnsnsnsso","ossnsnsnnssso","ossnsnsnsssso","obbbnbbnbbbbo",".ooooooooooo.","............."], # ps4 start
	[".............","..ooooooooo..","ohhnnnhnhnhho","ossnsssnsnsso","ossnnnsnnnsso","ossssnsnsnsso","obbnnnbnbnbbo",".ooooooooooo.","............."], # ps4 back
	["...ooo...","...oao...","...owo...","oooohoooo","ohbbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # ps4 dpad_up
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbbho","ooobobooo","...owo...","...oao...","...ooo..."], # ps4 dpad_down
	["...ooo...","...olo...","...obo...","oooohoooo","oawbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # ps4 dpad_left
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbwao","ooobobooo","...obo...","...obo...","...ooo..."], # ps4 dpad_right
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","obsnnnsbo",".obbbbbo.","..obobo..","..ooooo.."], # ps4 ls
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","obsnsnsbo",".obbbbbo.","..obobo..","..ooooo.."], # ps4 rs
	["...ooo...","...ono...","...owo...","oooohoooo","onwbbbwno","ooobobooo","...owo...","...ono...","...ooo..."], # ps4 dpad
	["...........",".ooooooooo.","ohhhhhhhhho","osszssszsso","ossszszssso","osszssszsso","obbbbbbbbbo",".ooooooooo.","..........."], # ps4 touchpad
	["..ooooo..",".olhhhho.","olnnsssbo","obnsnssbo","obnnsnnbo","obnsssnbo","obssnnsbo",".obbbbbo.","..ooooo.."], # ps4 guide
	["..ooooo..",".oznnnzo.","onisssibo","ozsisisbo","ozssissbo","ozsisisbo","ozisssibo",".odddddo.","..ooooo.."], # ps5 a
	["..ooooo..",".oznnnzo.","onsiiisbo","ozisssibo","ozisssibo","ozisssibo","ozsiiisbo",".odddddo.","..ooooo.."], # ps5 b
	["..ooooo..",".oznnnzo.","oniiiiibo","ozisssibo","ozisssibo","ozisssibo","oziiiiibo",".odddddo.","..ooooo.."], # ps5 x
	["..ooooo..",".oznnnzo.","onssissbo","ozsisisbo","ozsisisbo","ozisssibo","oziiiiibo",".odddddo.","..ooooo.."], # ps5 y
	["...........",".ooooooooo.","ohnhhhhnhho","osnsssnnsso","osnssssnsso","osnssssnsso","obnnnbnnnbo",".ooooooooo.","..........."], # ps5 lb
	["...........",".ooooooooo.","ohnnhhhnhho","osnsnsnnsso","osnnsssnsso","osnsnssnsso","obnbnbnnnbo",".ooooooooo.","..........."], # ps5 rb
	[".oooo......","ohhhhooooo.","ohnhhhnnhho","osnsssssnso","osnssssnsso","osnsssnssso","obnnnbnnnbo",".ooooooooo.","..........."], # ps5 lt
	[".oooo......","ohhhhooooo.","ohnnhhnnhho","osnsnsssnso","osnnsssnsso","osnsnsnssso","obnbnbnnnbo",".ooooooooo.","..........."], # ps5 rt
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # ps5 l3
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # ps5 r3
	["...........",".ooooooooo.","ohhnnnnnhho","ossssssssso","ossnnnnnsso","ossssssssso","obbnnnnnbbo",".ooooooooo.","..........."], # ps5 start
	["...........",".ooooooooo.","ohhhhnhhhho","ossnsnsnsso","osssnsnssso","ossssssssso","obbbbnbbbbo",".ooooooooo.","..........."], # ps5 back
	["...ooo...","...oao...","...owo...","oooohoooo","ohbbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # ps5 dpad_up
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbbho","ooobobooo","...owo...","...oao...","...ooo..."], # ps5 dpad_down
	["...ooo...","...olo...","...obo...","oooohoooo","oawbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # ps5 dpad_left
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbwao","ooobobooo","...obo...","...obo...","...ooo..."], # ps5 dpad_right
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","obsnnnsbo",".obbbbbo.","..obobo..","..ooooo.."], # ps5 ls
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","obsnsnsbo",".obbbbbo.","..obobo..","..ooooo.."], # ps5 rs
	["...ooo...","...ono...","...owo...","oooohoooo","onwbbbwno","ooobobooo","...owo...","...ono...","...ooo..."], # ps5 dpad
	["...........","..ooooooo..",".olnnnnnlo.","onssssssszo","ohsbsbsbsbo","obsbsbsbsbo",".obbbbbbbo.","..ooooooo..","..........."], # ps5 touchpad
	["..ooooo..",".olhhhho.","olnnsssbo","obnsnssbo","obnnsnnbo","obnsssnbo","obssnnsbo",".obbbbbo.","..ooooo.."], # ps5 guide
	["..ooooo..",".olhhhho.","olsswssbo","obswswsbo","obswwwsbo","obswswsbo","obswswsbo",".obbbbbo.","..ooooo.."], # generic a
	["..ooooo..",".olhhhho.","olswwssbo","obswswsbo","obswwssbo","obswswsbo","obswwssbo",".obbbbbo.","..ooooo.."], # generic b
	["..ooooo..",".olhhhho.","olswswsbo","obswswsbo","obsswssbo","obswswsbo","obswswsbo",".obbbbbo.","..ooooo.."], # generic x
	["..ooooo..",".olhhhho.","olswswsbo","obswswsbo","obsswssbo","obsswssbo","obsswssbo",".obbbbbo.","..ooooo.."], # generic y
	["...........",".ooooooooo.","ohwhhhwwhho","oswssswswso","oswssswwsso","oswssswswso","obwwwbwwbbo",".ooooooooo.","..........."], # generic lb
	["...........",".ooooooooo.","ohwwhhwwhho","oswswswswso","oswwsswwsso","oswswswswso","obwbwbwwbbo",".ooooooooo.","..........."], # generic rb
	[".oooo......","ohhhhooooo.","ohwhhhwwwho","oswsssswsso","oswsssswsso","oswsssswsso","obwwwbbwbbo",".ooooooooo.","..........."], # generic lt
	[".oooo......","ohhhhooooo.","ohwwhhwwwho","oswswsswsso","oswwssswsso","oswswsswsso","obwbwbbwbbo",".ooooooooo.","..........."], # generic rt
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # generic l3
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","ooaaaaabo",".oawwwao.","..oawao..","..ooaoo.."], # generic r3
	["...........",".ooooooooo.","ohhnnnnnhho","ossssssssso","ossnnnnnsso","ossssssssso","obbnnnnnbbo",".ooooooooo.","..........."], # generic start
	["...........",".ooooooooo.","ohhnnnhhhho","ossnsnsssso","ossnnnnnsso","ossssnsnsso","obbbbnnnbbo",".ooooooooo.","..........."], # generic back
	["...ooo...","...oao...","...owo...","oooohoooo","ohbbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # generic dpad_up
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbbho","ooobobooo","...owo...","...oao...","...ooo..."], # generic dpad_down
	["...ooo...","...olo...","...obo...","oooohoooo","oawbbbbho","ooobobooo","...obo...","...obo...","...ooo..."], # generic dpad_left
	["...ooo...","...olo...","...obo...","oooohoooo","ohbbbbwao","ooobobooo","...obo...","...obo...","...ooo..."], # generic dpad_right
	["..ooooo..",".olnhhho.","olsnsssbo","obsnsssbo","obsnsssbo","obsnnnsbo",".obbbbbo.","..obobo..","..ooooo.."], # generic ls
	["..ooooo..",".olnnhho.","olsnsnsbo","obsnnssbo","obsnsnsbo","obsnsnsbo",".obbbbbo.","..obobo..","..ooooo.."], # generic rs
	["...ooo...","...ono...","...owo...","oooohoooo","onwbbbwno","ooobobooo","...owo...","...ono...","...ooo..."], # generic dpad
	["...........","..ooooooo..",".ohhhhhhhho","ohsssssssbo","ohsbsbsbsbo","obsbsbsbsbo",".obbbbbbbo.","..ooooooo..","..........."], # generic touchpad
	["..ooooo..",".olhhhho.","olssnssbo","obsnnnsbo","obnnnnnbo","obsnsnsbo","obsnnnsbo",".obbbbbo.","..ooooo.."], # generic guide
]
static var _symbol_font: FontFile

static func token(family: String, key: String) -> String:
	var f := family.to_lower()
	match f:
		"dualshock", "dualshock4", "ds4", "playstation4": f = "ps4"
		"dualsense", "ds5", "playstation5": f = "ps5"
		"xinput", "xboxone", "xbox360": f = "xbox"
	var k := key.to_lower()
	match k:
		"l1": k = "lb"
		"r1": k = "rb"
		"l2": k = "lt"
		"r2": k = "rt"
		"cross": k = "a"
		"circle": k = "b"
		"square": k = "x"
		"triangle": k = "y"
		"options", "menu": k = "start"
		"view", "share", "create", "select": k = "back"
		"left_stick": k = "ls"
		"right_stick": k = "rs"
		"up": k = "dpad_up"
		"down": k = "dpad_down"
		"left": k = "dpad_left"
		"right": k = "dpad_right"
	if not k in KEYS:
		return key.to_upper()
	var f_idx: int = FAMILIES.find(f)
	if f_idx < 0:
		f_idx = FAMILIES.size() - 1
	return String.chr(CODEPOINT + f_idx * 32 + KEYS.find(k))

static func symbols() -> FontFile:
	if _symbol_font != null:
		return _symbol_font
	var ff := FontFile.new()
	ff.font_name = "Hollow Vault controller symbols"
	ff.style_name = "Pixel"
	ff.allow_system_fallback = false
	ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	ff.oversampling = 1.0
	ff.fixed_size = 10
	ff.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_DISABLE
	ff.set_cache_ascent(0, 10, 8.0)
	ff.set_cache_descent(0, 10, 2.0)
	var atlas := Image.create_empty(16 * 14, 6 * 10, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var colors: Dictionary = {}
	for p in PALETTE:
		colors[p] = Color.html(PALETTE[p])
	var cache_size := Vector2i(10, 0)
	for i in range(PIXELS.size()):
		var grid: Array = PIXELS[i]
		var w: int = grid[0].length()
		var pos := Vector2i((i % 16) * 14, (i / 16) * 10)
		var code: int = CODEPOINT + (i / KEYS.size()) * 32 + i % KEYS.size()
		for y in range(grid.size()):
			var row: String = grid[y]
			for x in range(w):
				atlas.set_pixelv(pos + Vector2i(x, y), colors[row[x]])
		ff.set_glyph_uv_rect(0, cache_size, code, Rect2(pos, Vector2(w, 9)))
		ff.set_glyph_texture_idx(0, cache_size, code, 0)
		ff.set_glyph_offset(0, cache_size, code, Vector2(0, -8))
		ff.set_glyph_size(0, cache_size, code, Vector2(w, 9))
		ff.set_glyph_advance(0, 10, code, Vector2(w + 1, 0))
	ff.set_texture_image(0, cache_size, 0, atlas)
	_symbol_font = ff
	return ff

static func decorate(base: Font) -> Font:
	if base == null:
		base = ThemeDB.fallback_font
	var varfont := FontVariation.new()
	varfont.base_font = base
	varfont.fallbacks = [symbols()]
	return varfont
