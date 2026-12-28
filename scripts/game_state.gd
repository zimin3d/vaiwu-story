extends Node

const APP_VERSION := "0.5.1"

const HERO_DB := {
	"rin":     {"slug": "rin",     "name": "Рин",     "role": "Огонь • Маг AoE",     "weapon": "Посох Пламени",   "foot_y": 194.0, "atb_rate": 0.27, "atk_dur": 0.64, "idle_fps": 7.4, "spd": "Средн.", "atk": 38, "hp": 220, "color": Color(1.00, 0.42, 0.30), "ult": "БАГРОВЫЙ ВЗРЫВ!",      "unlock_hint": "Стартовая героиня"},
	"mila":    {"slug": "mila",    "name": "Мила",    "role": "Ветер • Поддержка",   "weapon": "Поднос Таверны",  "foot_y": 183.0, "atb_rate": 0.34, "atk_dur": 0.56, "idle_fps": 8.0, "spd": "Быстр.", "atk": 30, "hp": 215, "color": Color(0.45, 0.92, 0.62), "ult": "ФИРМЕННЫЙ ОБЕД!",      "unlock_hint": "Квест ранга F (Опушка)"},
	"tara":    {"slug": "tara",    "name": "Тара",    "role": "Огонь • Кузнец",      "weapon": "Молот Кузни",     "foot_y": 183.0, "atb_rate": 0.22, "atk_dur": 0.72, "idle_fps": 6.8, "spd": "Тяжёл.", "atk": 44, "hp": 245, "color": Color(1.00, 0.50, 0.24), "ult": "УДАР НАКОВАЛЬНИ!",     "unlock_hint": "Квест ранга F (Гоблины)"},
	"clover":  {"slug": "clover",  "name": "Клевер",  "role": "Природа • Травница",  "weapon": "Посох Трав",      "foot_y": 183.0, "atb_rate": 0.26, "atk_dur": 0.64, "idle_fps": 7.2, "spd": "Средн.", "atk": 29, "hp": 235, "color": Color(0.44, 0.88, 0.54), "ult": "ЦВЕТЕНИЕ ЛУГА!",       "unlock_hint": "Квест ранга E (Овраг)"},
	"rika":    {"slug": "rika",    "name": "Рика",    "role": "Ветер • Следопыт",    "weapon": "Охотничий Лук",   "foot_y": 183.0, "atb_rate": 0.38, "atk_dur": 0.50, "idle_fps": 8.4, "spd": "Быстр.", "atk": 37, "hp": 210, "color": Color(0.38, 0.84, 0.52), "ult": "ЗАЛП СТРЕЛ!",          "unlock_hint": "Квест ранга E (Дуэль)"},
	"akane":   {"slug": "akane",   "name": "Аканэ",   "role": "Огонь • Когти",       "weapon": "Лисьи Клинки",    "foot_y": 189.0, "atb_rate": 0.36, "atk_dur": 0.52, "idle_fps": 8.6, "spd": "Быстр.", "atk": 34, "hp": 210, "color": Color(1.00, 0.56, 0.22), "ult": "ПЫЛАЮЩИЙ КЛЫК!",       "unlock_hint": "Старый мост (Ранг F)"},
	"hina":    {"slug": "hina",    "name": "Хина",    "role": "Ветер • Боец",      "weapon": "Перчатки Шторма", "foot_y": 191.0, "atb_rate": 0.42, "atk_dur": 0.46, "idle_fps": 9.2, "spd": "Быстр.", "atk": 31, "hp": 205, "color": Color(0.42, 0.92, 0.58), "ult": "ВИХРЬ ЛАДОНЕЙ!",     "unlock_hint": "Старый мост (Глава 1)"},
	"vesper":  {"slug": "vesper",  "name": "Веспер",  "role": "Тьма • Проклятия",  "weapon": "Гримуар Бездны",  "foot_y": 187.0, "atb_rate": 0.20, "atk_dur": 0.74, "idle_fps": 6.4, "spd": "Тяжёл.", "atk": 46, "hp": 230, "color": Color(0.72, 0.36, 1.00), "ult": "ЗАТМЕНИЕ БЕЗДНЫ!",   "unlock_hint": "Заброшенные руины"},
	"yuki":    {"slug": "yuki",    "name": "Юки",     "role": "Сакура • Лекарь",   "weapon": "Веер Сакуры",     "foot_y": 191.0, "atb_rate": 0.23, "atk_dur": 0.68, "idle_fps": 6.8, "spd": "Средн.", "atk": 28, "hp": 240, "color": Color(0.84, 0.62, 1.00), "ult": "БЛАГОСЛОВЕНИЕ САКУРЫ!", "unlock_hint": "Арена Оукхейвена"},
	"aoi":     {"slug": "aoi",     "name": "Аой",     "role": "Вода • Маг",        "weapon": "Жезл Прилива",    "foot_y": 191.0, "atb_rate": 0.25, "atk_dur": 0.66, "idle_fps": 7.0, "spd": "Средн.", "atk": 40, "hp": 215, "color": Color(0.30, 0.76, 1.00), "ult": "ШТОРМ ПРИЛИВА!",     "unlock_hint": "Логово Стража (Босс)"},
	"unicorn":   {"slug": "unicorn",   "name": "Юникорн",  "role": "Свет • Поддержка",  "weapon": "Рог Звёзд",        "foot_y": 194.0, "atb_rate": 0.29, "atk_dur": 0.60, "idle_fps": 7.8, "spd": "Средн.", "atk": 32, "hp": 235, "color": Color(1.00, 0.90, 0.44), "ult": "ЗВЁЗДНОЕ СИЯНИЕ!",     "unlock_hint": "Логово Стража (Босс)"},
	"kolobok":   {"slug": "kolobok",   "name": "Колобок",  "role": "Земля • Танк",      "weapon": "Золотая Корочка",  "foot_y": 134.0, "atb_rate": 0.18, "atk_dur": 0.78, "idle_fps": 6.0, "spd": "Тяжёл.", "atk": 36, "hp": 320, "color": Color(0.96, 0.74, 0.26), "ult": "ЗОЛОТОЙ ТАРАН!",       "unlock_hint": "Секретный приз Арены"},
	"kaira":     {"slug": "kaira",     "name": "Кайра",    "role": "Молния • Пиратка",  "weapon": "Грозовая Пушка",   "foot_y": 183.0, "atb_rate": 0.30, "atk_dur": 0.60, "idle_fps": 7.8, "spd": "Средн.", "atk": 45, "hp": 225, "color": Color(1.00, 0.38, 0.26), "ult": "БОРТОВОЙ ЗАЛП ГРОЗЫ!", "unlock_hint": "Логово Стража (Ранг B)"},
	"freya":     {"slug": "freya",     "name": "Фрейя",    "role": "Свет • Рыцарь",     "weapon": "Золотая Эгида",    "foot_y": 183.0, "atb_rate": 0.24, "atk_dur": 0.68, "idle_fps": 7.0, "spd": "Тяжёл.", "atk": 41, "hp": 295, "color": Color(1.00, 0.78, 0.26), "ult": "НЕСОКРУШИМАЯ ЭГИДА!",  "unlock_hint": "Логово Стража (Ранг B)"},
	"mora":      {"slug": "mora",      "name": "Мора",     "role": "Яд • Алхимичка",    "weapon": "Посох Тумана",     "foot_y": 183.0, "atb_rate": 0.27, "atk_dur": 0.64, "idle_fps": 7.2, "spd": "Средн.", "atk": 43, "hp": 230, "color": Color(0.32, 0.90, 0.56), "ult": "КОТЁЛ ТУМАНА!",        "unlock_hint": "Болото Туманов (Ранг C)"},
	"nyx":       {"slug": "nyx",       "name": "Никс",     "role": "Тьма • Ассасин",    "weapon": "Клинки Теней",     "foot_y": 183.0, "atb_rate": 0.44, "atk_dur": 0.44, "idle_fps": 9.4, "spd": "Быстр.", "atk": 48, "hp": 215, "color": Color(0.68, 0.34, 1.00), "ult": "ТАНЕЦ ДЕВЯТИ ТЕНЕЙ!",  "unlock_hint": "Столица Соларис (Ранг A)"},
	"seraphina": {"slug": "seraphina", "name": "Серафина", "role": "Свет • Инквизитор", "weapon": "Алебарда Солнца",  "foot_y": 183.0, "atb_rate": 0.28, "atk_dur": 0.62, "idle_fps": 7.4, "spd": "Средн.", "atk": 44, "hp": 260, "color": Color(1.00, 0.84, 0.36), "ult": "СУД АЛОГО СОЛНЦА!",    "unlock_hint": "Забытый склеп (Ранг D)"},
	"elvira":    {"slug": "elvira",    "name": "Эльвира",  "role": "Лёд • Снайпер",     "weapon": "Лук Вечной Луны",  "foot_y": 183.0, "atb_rate": 0.36, "atk_dur": 0.52, "idle_fps": 8.2, "spd": "Быстр.", "atk": 52, "hp": 235, "color": Color(0.46, 0.86, 1.00), "ult": "СТРЕЛА ВЕЧНОЙ ЛУНЫ!",  "unlock_hint": "Столица Соларис (Ранг S)"},
}

const HERO_ORDER := ["rin", "mila", "tara", "clover", "rika", "akane", "hina", "vesper", "yuki", "aoi", "unicorn", "kolobok", "kaira", "freya", "mora", "nyx", "seraphina", "elvira"]

const CHAPTER1_NODES := [
	{"id": "village_oak",     "name": "Деревня Оукхейвен", "type": "town",     "tier": 1, "icon": "res://assets/map_nodes/node_village.png", "bg": "res://assets/ui/town_village_bg.png", "size": 116, "pos": Vector2(0.11, 0.64), "requires": [],              "stage": 0, "desc": "Маленькая стартовая деревня: сельская лавка, простая кузница (до +2) и костёр."},
	{"id": "forest_amb",      "name": "Лесная тропа",      "type": "survival", "tier": 0, "icon": "res://assets/map_nodes/node_forest.png",  "bg": "res://assets/backgrounds/party_bg_forest_pano.png", "size": 118, "pos": Vector2(0.26, 0.40), "requires": [],              "stage": 1, "desc": "Засада монстров в чаще! Режим Выживания (фарм золота и руды)."},
	{"id": "old_bridge",      "name": "Старый мост",       "type": "story",    "tier": 0, "icon": "res://assets/map_nodes/node_bridge.png",  "bg": "res://assets/backgrounds/party_bg_forest_pano.png", "size": 118, "pos": Vector2(0.41, 0.62), "requires": ["forest_amb"],  "stage": 1, "desc": "Сюжетная встреча у переправы: к отряду присоединяются Аканэ и Хина!"},
	{"id": "town_valden",     "name": "Город Валден",      "type": "town",     "tier": 2, "icon": "res://assets/map_nodes/node_town.png",    "bg": "res://assets/ui/town_city_bg.png",    "size": 138, "pos": Vector2(0.55, 0.42), "requires": ["old_bridge"],  "stage": 0, "desc": "Укреплённый торговый город: расширенная лавка, мастерская кузница (до +5) и таверна."},
	{"id": "ruins_3d",        "name": "Древние руины",     "type": "party3d",  "tier": 0, "icon": "res://assets/map_nodes/node_ruins.png",   "bg": "res://assets/backgrounds/party_bg_ruins_pano.png",  "size": 124, "pos": Vector2(0.69, 0.25), "requires": ["old_bridge"],  "stage": 0, "desc": "Командный Псевдо-3D бой (3 героини). Награда: Веспер!"},
	{"id": "arena_duel",      "name": "Арена Валдена",     "type": "duel",     "tier": 0, "icon": "res://assets/map_nodes/node_arena.png",   "bg": "res://assets/backgrounds/party_bg_ruins_pano.png",  "size": 126, "pos": Vector2(0.70, 0.70), "requires": ["old_bridge"],  "stage": 0, "desc": "Дуэль 1-на-1 против Чемпиона! Награда: Юки и Колобок!"},
	{"id": "dragon_boss",     "name": "Логово Стража",     "type": "boss3d",   "tier": 0, "icon": "res://assets/map_nodes/node_boss.png",    "bg": "res://assets/backgrounds/party_bg_dragon_pano.png", "size": 134, "pos": Vector2(0.84, 0.36), "requires": ["ruins_3d"],    "stage": 2, "desc": "Босс Главы 1 (Командный 3D-бой). Награда: Аой, Юникорн и путь в Столицу!"},
	{"id": "citadel_solaris", "name": "Столица Соларис",   "type": "town",     "tier": 3, "icon": "res://assets/map_nodes/node_citadel.png", "bg": "res://assets/ui/town_city_bg.png",    "size": 156, "pos": Vector2(0.91, 0.66), "requires": ["dragon_boss"], "stage": 0, "desc": "Величественная столица королевства: королевская кузница (до +10) и врата Главы 2!"},
]

const CHAPTER1_EDGES := [
	["village_oak", "forest_amb"],
	["forest_amb", "old_bridge"],
	["old_bridge", "town_valden"],
	["town_valden", "ruins_3d"],
	["town_valden", "arena_duel"],
	["ruins_3d", "dragon_boss"],
	["arena_duel", "dragon_boss"],
	["dragon_boss", "citadel_solaris"],
]

const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const RANK_COLORS := {
	"F": Color(0.74, 0.77, 0.84),
	"E": Color(0.44, 0.90, 0.56),
	"D": Color(0.36, 0.78, 1.00),
	"C": Color(0.76, 0.50, 1.00),
	"B": Color(1.00, 0.64, 0.24),
	"A": Color(1.00, 0.34, 0.38),
	"S": Color(1.00, 0.90, 0.24),
}

const GUILD_QUESTS := [
	# Деревня Оукхейвен (tier 1) — ранги F и E
	{"id": "q_forest_patrol", "city": "village_oak",     "rank": "F", "min_lv": 1, "title": "Зачистка лесной опушки",   "type": "survival", "stage": 1, "xp": 65,  "gold": 85,  "ore": 2, "crystal": 0, "unlock": ["mila"],            "repeatable": true,  "desc": "Выживание: отбейся от слаймов у опушки. Открывает Милу!"},
	{"id": "q_goblin_raid",   "city": "village_oak",     "rank": "F", "min_lv": 1, "title": "Налёт гоблинов в роще",    "type": "party3d",  "stage": 3, "xp": 85,  "gold": 110, "ore": 2, "crystal": 0, "unlock": ["tara"],            "repeatable": true,  "desc": "3D-бой в Гоблинской роще против гоблинов и волка! Открывает Тару!"},
	{"id": "q_village_tact",  "city": "village_oak",     "rank": "F", "min_lv": 1, "title": "Тактическая оборона поляны","type": "tactical", "stage": 0, "xp": 95,  "gold": 125, "ore": 2, "crystal": 1, "unlock": [],                  "repeatable": true,  "desc": "Пошаговый позиционный бой на сетке 6×4 против отряда монстров!"},
	{"id": "q_old_bridge",    "city": "village_oak",     "rank": "F", "min_lv": 1, "title": "Помощь у Старого моста",   "type": "story",    "stage": 1, "xp": 90,  "gold": 100, "ore": 1, "crystal": 0, "unlock": ["akane", "hina"],   "repeatable": false, "desc": "Сюжет: прими Аканэ и Хину в отряд!"},
	{"id": "q_spider_ravine", "city": "village_oak",     "rank": "E", "min_lv": 2, "title": "Паутина в Паучьем овраге", "type": "party3d",  "stage": 4, "xp": 130, "gold": 145, "ore": 3, "crystal": 1, "unlock": ["clover", "vesper"],"repeatable": true,  "desc": "3D-бой против лесных пауков и мышей. Открывает Клевер и Веспер!"},
	{"id": "q_village_duel",  "city": "village_oak",     "rank": "E", "min_lv": 2, "title": "Испытание старосты",       "type": "duel",     "stage": 0, "xp": 110, "gold": 135, "ore": 2, "crystal": 1, "unlock": ["rika", "yuki", "kolobok"], "repeatable": true,  "desc": "Дуэль 1-на-1. Открывает Рику, Юки и Колобка!"},
	# Город Валден (tier 2) — ранги D, C и B
	{"id": "q_valden_crypt",  "city": "town_valden",     "rank": "D", "min_lv": 3, "title": "Упокоить Забытый склеп",   "type": "party3d",  "stage": 5, "xp": 165, "gold": 195, "ore": 4, "crystal": 2, "unlock": ["seraphina"],               "repeatable": true,  "desc": "3D-бой в Забытом склепе против скелетов! Открывает Серафину!"},
	{"id": "q_valden_swamp",  "city": "town_valden",     "rank": "C", "min_lv": 4, "title": "Зачистка Болота Туманов",  "type": "party3d",  "stage": 6, "xp": 215, "gold": 250, "ore": 4, "crystal": 3, "unlock": ["mora", "aoi"],             "repeatable": true,  "desc": "3D-бой на Болоте Туманов против орка и паука. Открывает Мору и Аой!"},
	{"id": "q_valden_dragon", "city": "town_valden",     "rank": "B", "min_lv": 5, "title": "Штурм Логова Стража",      "type": "boss3d",   "stage": 2, "xp": 290, "gold": 350, "ore": 5, "crystal": 4, "unlock": ["kaira", "freya", "unicorn"],"repeatable": true,  "desc": "3D-Босс против Орка, Голема и Виверны! Открывает Кайру, Фрейю и Юникорн!"},
	# Столица Соларис (tier 3) — высшие ранги A и S
	{"id": "q_solaris_siege", "city": "citadel_solaris", "rank": "A", "min_lv": 6, "title": "Осада Древнего Дракона",   "type": "boss3d",   "stage": 2, "xp": 380, "gold": 480, "ore": 7, "crystal": 6, "unlock": ["nyx"],                     "repeatable": true,  "desc": "Элитный 3D-бой ранга A у стен столицы! Открывает Никс!"},
	{"id": "q_solaris_abyss", "city": "citadel_solaris", "rank": "S", "min_lv": 7, "title": "Испытание Владыки Бездны", "type": "boss3d",   "stage": 2, "xp": 550, "gold": 750, "ore": 10,"crystal": 10,"unlock": ["elvira"],                  "repeatable": true,  "desc": "Легендарный заказ ранга S! Открывает Эльвиру!"},
]

const ROAD_TRIPS := {
	"village_oak": {"target": "town_valden",     "target_name": "Город Валден",    "req_lv": 3, "stage": 0, "event_title": "Сломанная телега на тракте", "event_text": "По дороге в Валден вы встречаете торговца со сломанным колесом. В лесу уже слышен вой монстров..."},
	"town_valden": {"target": "citadel_solaris", "target_name": "Столица Соларис", "req_lv": 5, "stage": 2, "event_title": "Королевский пост у перевала", "event_text": "Перед перевалом к Столице Соларис дорогу преградили обломки и отряд стражей огня!"},
}

var gold: int = 180
var ore: int = 4
var crystal: int = 2
var essence: int = 1
var potions: int = 3

var chapter: int = 1
var party_level: int = 1
var party_xp: int = 0
var current_node_id: String = "village_oak"
var unlocked_cities: Array[String] = ["village_oak"]
var completed_quests: Array[String] = []
var unlocked_heroes: Array[String] = ["rin"]
var party: Array[String] = ["rin"]
var completed_nodes: Array[String] = []
var hero_levels: Dictionary = {}
var weapon_levels: Dictionary = {}
var skill_levels: Dictionary = {}
var hero_bond: Dictionary = {}
var play_seconds: float = 0.0

var hero_db: Dictionary = {}
var hero_order: Array[String] = []
var dlc_paths: Dictionary = {}

var settings: Dictionary = {
	"music_vol": 0.8,
	"sfx_vol": 0.9,
	"battle_speed": 1.0,
	"auto_battle": false,
	"api_base_url": "http://192.168.0.176:8000",
}


func _ready() -> void:
	hero_db = HERO_DB.duplicate(true)
	hero_order.clear()
	for s in HERO_ORDER:
		hero_order.append(String(s))
	_load_cached_dlc_characters()
	reset_new_game()


func _load_cached_dlc_characters() -> void:
	var base := "user://dlc_characters"
	if not DirAccess.dir_exists_absolute(base):
		return
	var dir := DirAccess.open(base)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if dir.current_is_dir() and not name.begins_with("."):
			var mpath := "%s/%s/manifest.json" % [base, name]
			if FileAccess.file_exists(mpath):
				var f := FileAccess.open(mpath, FileAccess.READ)
				if f != null:
					var parsed = JSON.parse_string(f.get_as_text())
					f.close()
					if typeof(parsed) == TYPE_DICTIONARY:
						register_dlc_character(parsed as Dictionary, "%s/%s" % [base, name])
		name = dir.get_next()
	dir.list_dir_end()


func register_dlc_character(meta: Dictionary, dir_path: String) -> void:
	var slug: String = String(meta.get("slug", "")).strip_edges().to_lower()
	if slug.is_empty():
		return
	var col_str: String = String(meta.get("color", "#66ccff"))
	var spec := {
		"slug": slug,
		"name": String(meta.get("name", slug.capitalize())),
		"role": String(meta.get("role", "DLC • Героиня")),
		"weapon": String(meta.get("weapon", "Особое оружие")),
		"foot_y": float(meta.get("foot_y", 190.0)),
		"atb_rate": float(meta.get("atb_rate", 0.30)),
		"atk_dur": float(meta.get("atk_dur", 0.60)),
		"idle_fps": float(meta.get("idle_fps", 7.5)),
		"spd": String(meta.get("spd", "Средн.")),
		"atk": int(meta.get("atk", 40)),
		"hp": int(meta.get("hp", 225)),
		"color": Color.html(col_str) if col_str.begins_with("#") else Color(0.4, 0.8, 1.0),
		"ult": String(meta.get("ult", "СУПЕРУДАР!")),
		"unlock_hint": "Скачано с сервера (API)",
	}
	hero_db[slug] = spec
	dlc_paths[slug] = dir_path
	if hero_order.find(slug) < 0:
		hero_order.append(slug)
	if not hero_levels.has(slug): hero_levels[slug] = 1
	if not weapon_levels.has(slug): weapon_levels[slug] = 1
	if not skill_levels.has(slug): skill_levels[slug] = 1
	if not hero_bond.has(slug): hero_bond[slug] = 1


func load_portrait_texture(slug: String) -> Texture2D:
	if dlc_paths.has(slug):
		var p := "%s/portrait.png" % String(dlc_paths[slug])
		if FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img != null:
				return ImageTexture.create_from_image(img)
	return load("res://assets/portraits/portrait_%s.png" % slug) as Texture2D


func _process(delta: float) -> void:
	play_seconds += delta


func reset_new_game() -> void:
	gold = 180
	ore = 4
	crystal = 2
	essence = 1
	potions = 3
	chapter = 1
	party_level = 1
	party_xp = 0
	current_node_id = "village_oak"
	unlocked_cities = ["village_oak"]
	completed_quests = []
	unlocked_heroes = ["rin"]
	party = ["rin"]
	completed_nodes = []
	hero_levels = {}
	weapon_levels = {}
	skill_levels = {}
	hero_bond = {}
	for slug in HERO_ORDER:
		hero_levels[slug] = 1
		weapon_levels[slug] = 1
		skill_levels[slug] = 1
		hero_bond[slug] = 1
	play_seconds = 0.0


func unlock_hero(slug: String) -> bool:
	if not hero_db.has(slug):
		return false
	if unlocked_heroes.find(slug) >= 0:
		return false
	unlocked_heroes.append(slug)
	if party.size() < 3 and party.find(slug) < 0:
		party.append(slug)
	return true


func is_node_unlocked(node_id: String) -> bool:
	for n in CHAPTER1_NODES:
		if String(n["id"]) == node_id:
			var reqs: Array = n["requires"]
			for r in reqs:
				if completed_nodes.find(String(r)) < 0:
					return false
			return true
	return false


func get_node_by_id(node_id: String) -> Dictionary:
	for n in CHAPTER1_NODES:
		if String(n["id"]) == node_id:
			return n
	return {}


func get_town_max_weapon_lv(tier: int) -> int:
	if tier <= 1:
		return 2
	if tier == 2:
		return 5
	return 10


func get_town_max_skill_lv(tier: int) -> int:
	if tier <= 1:
		return 2 # В деревне — только самые базовые скиллы!
	if tier == 2:
		return 5 # В Валдене — продвинутые скиллы
	return 10    # В Столице Соларис — мастерские скиллы


func get_hero_skill_mult(slug: String) -> float:
	var slv: int = int(skill_levels.get(slug, 1))
	return 1.0 + float(slv - 1) * 0.18


func mark_node_completed(node_id: String) -> void:
	if completed_nodes.find(node_id) < 0:
		completed_nodes.append(node_id)
	save_to_slot(0) # Autosave after every milestone!


func xp_for_next_level() -> int:
	return 80 + (party_level - 1) * 60


func add_xp(amount: int) -> int:
	var gained_levels := 0
	party_xp += maxi(0, amount)
	while party_xp >= xp_for_next_level():
		party_xp -= xp_for_next_level()
		party_level += 1
		gained_levels += 1
		for s in hero_order:
			hero_levels[s] = maxi(int(hero_levels.get(s, 1)), party_level)
	return gained_levels


func can_travel_from(city_id: String) -> bool:
	if not ROAD_TRIPS.has(city_id):
		return false
	var trip: Dictionary = ROAD_TRIPS[city_id]
	return party_level >= int(trip["req_lv"])


func unlock_city(city_id: String) -> void:
	if unlocked_cities.find(city_id) < 0:
		unlocked_cities.append(city_id)
	if city_id == "town_valden":
		mark_node_completed("forest_amb")
		mark_node_completed("old_bridge")
	elif city_id == "citadel_solaris":
		mark_node_completed("ruins_3d")
		mark_node_completed("dragon_boss")


func get_rank_index(rank_str: String) -> int:
	var idx := RANKS.find(rank_str)
	return idx if idx >= 0 else 0


func get_rank_color(rank_str: String) -> Color:
	return RANK_COLORS.get(rank_str, Color.WHITE) as Color


func get_party_rank() -> String:
	return String(RANKS[clampi(party_level - 1, 0, RANKS.size() - 1)])


func get_hero_rank(slug: String) -> String:
	var lv: int = maxi(int(hero_levels.get(slug, 1)), party_level)
	var wlv: int = int(weapon_levels.get(slug, 1))
	var slv: int = int(skill_levels.get(slug, 1))
	var bonus := (wlv - 1) / 2 + (slv - 1) / 2
	return String(RANKS[clampi(lv - 1 + bonus, 0, RANKS.size() - 1)])


func can_take_quest(q: Dictionary) -> bool:
	var qid: String = String(q["id"])
	var done := completed_quests.find(qid) >= 0
	if done and not bool(q.get("repeatable", true)):
		return false
	var req_rank: String = String(q.get("rank", "F"))
	return get_rank_index(get_party_rank()) >= get_rank_index(req_rank)


func get_quests_for_city(city_id: String) -> Array:
	var res: Array = []
	for q in GUILD_QUESTS:
		if String(q["city"]) == city_id:
			res.append(q)
	return res


func mark_quest_completed(quest_id: String) -> void:
	if completed_quests.find(quest_id) < 0:
		completed_quests.append(quest_id)


func get_hero_atk(slug: String) -> int:
	var base: int = int(hero_db[slug]["atk"])
	var lv: int = maxi(int(hero_levels.get(slug, 1)), party_level)
	var wlv: int = int(weapon_levels.get(slug, 1))
	return base + (lv - 1) * 5 + (wlv - 1) * 9


func get_hero_hp(slug: String) -> int:
	var base: int = int(hero_db[slug]["hp"])
	var lv: int = maxi(int(hero_levels.get(slug, 1)), party_level)
	var bond: int = int(hero_bond.get(slug, 1))
	return base + (lv - 1) * 22 + (bond - 1) * 15


func save_to_slot(slot: int) -> bool:
	var data := {
		"slot": slot,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"unix": int(Time.get_unix_time_from_system()),
		"gold": gold,
		"ore": ore,
		"crystal": crystal,
		"essence": essence,
		"potions": potions,
		"chapter": chapter,
		"party_level": party_level,
		"party_xp": party_xp,
		"current_node_id": current_node_id,
		"unlocked_cities": unlocked_cities,
		"completed_quests": completed_quests,
		"unlocked_heroes": unlocked_heroes,
		"party": party,
		"completed_nodes": completed_nodes,
		"hero_levels": hero_levels,
		"weapon_levels": weapon_levels,
		"skill_levels": skill_levels,
		"hero_bond": hero_bond,
		"play_seconds": play_seconds,
		"settings": settings,
	}
	var f := FileAccess.open("user://save_%d.json" % slot, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func load_from_slot(slot: int) -> bool:
	var path := "user://save_%d.json" % slot
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	gold = maxi(0, int(d.get("gold", 180)))
	ore = maxi(0, int(d.get("ore", 4)))
	crystal = maxi(0, int(d.get("crystal", 2)))
	essence = maxi(0, int(d.get("essence", 1)))
	potions = maxi(0, int(d.get("potions", 3)))
	chapter = maxi(1, int(d.get("chapter", 1)))
	party_level = maxi(1, int(d.get("party_level", 1)))
	party_xp = maxi(0, int(d.get("party_xp", 0)))
	current_node_id = String(d.get("current_node_id", "village_oak"))
	unlocked_cities.clear()
	for c in d.get("unlocked_cities", ["village_oak"]):
		var cs := String(c)
		if unlocked_cities.find(cs) < 0:
			unlocked_cities.append(cs)
	if unlocked_cities.is_empty():
		unlocked_cities.append("village_oak")
	completed_quests.clear()
	for q in d.get("completed_quests", []):
		completed_quests.append(String(q))
	unlocked_heroes.clear()
	for s in d.get("unlocked_heroes", ["rin"]):
		var hs := String(s)
		if hero_db.has(hs) and unlocked_heroes.find(hs) < 0:
			unlocked_heroes.append(hs)
	if unlocked_heroes.is_empty():
		unlocked_heroes.append("rin")
	party.clear()
	for s in d.get("party", ["rin"]):
		var ps := String(s)
		if hero_db.has(ps) and party.find(ps) < 0 and party.size() < 3:
			party.append(ps)
	if party.is_empty():
		party.append(unlocked_heroes[0])
	completed_nodes.clear()
	for s in d.get("completed_nodes", []):
		completed_nodes.append(String(s))
	hero_levels = d.get("hero_levels", hero_levels)
	weapon_levels = d.get("weapon_levels", weapon_levels)
	skill_levels = d.get("skill_levels", skill_levels)
	hero_bond = d.get("hero_bond", hero_bond)
	play_seconds = float(d.get("play_seconds", 0.0))
	if typeof(d.get("settings")) == TYPE_DICTIONARY:
		settings = d["settings"]
	return true


func get_slot_summary(slot: int) -> Dictionary:
	var path := "user://save_%d.json" % slot
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func get_latest_slot() -> int:
	var best_slot := -1
	var best_unix := -1
	for s in range(0, 6):
		var d := get_slot_summary(s)
		if not d.is_empty():
			var u: int = int(d.get("unix", 0))
			if u > best_unix:
				best_unix = u
				best_slot = s
	return best_slot


func has_any_save() -> bool:
	return get_latest_slot() >= 0
