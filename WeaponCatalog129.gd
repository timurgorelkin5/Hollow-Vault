extends RefCounted
## ID catalog only. Native packet remains authoritative for actual stats,
## offered rarity, magazine/reserve, charge strength and accepted attacks.
const FIRST=27
const COUNT=51
const MAX_ID=50
const RANKS=["Обычное","Необычное","Редкое","Легендарное"]
const NAMES=["Охотничий лук","Длинный лук","Скорострельный арбалет","Рунный арбалет","Обрез","Помповый дробовик","Двустволка","Метательные ножи","Мушкет","Алхимический гранатомёт","Бумеранг","Цепной серп","Гримуар","Зеркальный жезл","Посох Бездны","Игломёт","Некротический фонарь","Кристаллический луч","Обсидиановый посох","Рунная баллиста","Посох звёздного разлома","Рунная снайперская винтовка","Рейлган с перегрузкой","Штормовая пушка"]
const SHORT=[
 "Охотничьи стрелы","Длинный лук · дальний выстрел","Повторные болты","Рунные болты","Рассеянный залп вблизи","Помповая перезарядка","Двойной залп","Бросок клинков","Мощный одиночный выстрел","Алхимический снаряд",
 "Возвращающийся снаряд","Атака цепным серпом","Магическая книга","Зеркальная магия","Магия Бездны","Иглы · скорострельное оружие","Некротическая магия","Кристаллический луч","Заряжаемая обсидиановая магия","Заряжаемый рунный болт","Заряжаемый звёздный разлом","Заряжаемый дальний выстрел","Заряжаемый рейлган","Заряжаемый штормовой выстрел"]
const LONG=[
 "Охотничий лук для быстрых прицельных атак.","Длинный лук для дальних прицельных атак.","Арбалет для серии последовательных болтов.","Арбалет с рунными боеприпасами.","Короткоствольное оружие для мощного залпа вблизи.","Помповый дробовик с перезарядкой между сериями.","Двуствольный дробовик для мощных залпов.","Метательные ножи для дистанционных атак.","Мушкет с мощным одиночным выстрелом.","Стреляет алхимическими снарядами.",
 "Бумеранг с траекторией возвращения.","Цепной серп для атак на расстоянии.","Гримуар с магическими атаками.","Жезл с зеркальной магией.","Магический посох Бездны.","Скорострельное оружие, выпускающее иглы.","Фонарь, высвобождающий некротическую магию.","Оружие, выпускающее кристаллический луч.","Накапливает обсидиановый магический заряд перед выстрелом.","Накапливает мощность рунного болта перед выстрелом.","Накапливает звёздную энергию перед атакой.","Накапливает силу дальнего рунного выстрела.","Заряжается перед мощным выстрелом рейлгана.","Накапливает штормовую энергию перед выстрелом."]
const COLORS=[Color("#d9b880"),Color("#e8c89a"),Color("#b9d1c0"),Color("#7fcbdd"),Color("#eeb37c"),Color("#fac788"),Color("#ffd6a0"),Color("#b9d6d3"),Color("#f4cb92"),Color("#c8d77e"),Color("#e6d5aa"),Color("#91adb4"),Color("#c69be4"),Color("#a4ddeb"),Color("#a68ddf"),Color("#bfdfca"),Color("#89cfa1"),Color("#8fe0f0"),Color("#c38fe1"),Color("#e2cb8e"),Color("#d0a5ed"),Color("#80dbe2"),Color("#8edbff"),Color("#a8c9fa")]
const SFX=["tide","tide","gun","glyph","scatter","scatter","scatter","dagger","gun","ooze","tide","sword","magic","time","stellar","gun","ooze","rail","magic","rail","stellar","rail","rail","stellar"]
const CHARGED=[15,28,45,46,47,48,49,50]
# Fallback class only when no native ammo-mode metadata is available on offers.
# Runtime actual held/ground snapshots always override this with mode/sentinel.
const MAGIC_NEW=[30,37,39,40,41,43,44,45,47,48,50]
const HEAVY_NEW=[31,32,33,35,36,46,48,49,50]
const NO_MUZZLE=[27,28,29,30,34,37,38,46]
# Camera impulse and reaction length; separate authored grip recoil duration.
const IMPULSE={27:Vector3(4.8,.16,.18),28:Vector3(6.9,.20,.21),29:Vector3(5.1,.16,.18),30:Vector3(9.,.22,.22),31:Vector3(13.,.25,.25),32:Vector3(18.,.30,.26),33:Vector3(21.,.32,.29),34:Vector3(2.6,.13,.16),35:Vector3(15.,.28,.25),36:Vector3(16.,.30,.27),37:Vector3(4.5,.18,.20),39:Vector3(7.5,.21,.21),40:Vector3(6.,.19,.20),41:Vector3(11.,.25,.24),42:Vector3(4.3,.145,.16),43:Vector3(8.5,.21,.22),44:Vector3(10.4,.24,.23),45:Vector3(16.,.31,.27),46:Vector3(20.,.33,.30),47:Vector3(24.,.36,.32),48:Vector3(26.,.36,.30),49:Vector3(28.,.38,.32),50:Vector3(29.,.40,.33)}
static func valid(id:int)->bool:return id>=0 and id<COUNT
static func new_id(id:int)->bool:return id>=FIRST and id<COUNT
static func charged(id:int)->bool:return id in CHARGED
static func magic_mag(id:int)->bool:return id in [5,8,10,11,12,14,17] or id in MAGIC_NEW
static func magic_projectile(id:int)->bool:return id in [5,8,9,10,11,12,14,15,17,30,36,37,39,40,41,43,44,45,47,48,49,50]
static func name_new(id:int)->String:return NAMES[id-FIRST] if new_id(id) else ""
static func short_new(id:int)->String:return SHORT[id-FIRST] if new_id(id) else ""
static func long_new(id:int)->String:return LONG[id-FIRST] if new_id(id) else ""
static func sound_new(id:int)->String:return SFX[id-FIRST] if new_id(id) else "gun"
