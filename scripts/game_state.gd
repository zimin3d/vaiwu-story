extends Node

const HERO_DB := {
	"rin":     {"slug": "rin",     "name": "Рин",     "role": "Огонь • Маг AoE",   "weapon": "Посох Пламени",   "foot_y": 194.0, "atb_rate": 0.27, "atk_dur": 0.64, "idle_fps": 7.4, "spd": "Средн.", "atk": 38, "hp": 220, "color": Color(1.00, 0.42, 0.30), "ult": "БАГРОВЫЙ ВЗРЫВ!",     "unlock_hint": "Стартовая героиня"},
	"akane":   {"slug": "akane",   "name": "Аканэ",   "role": "Огонь • Когти",     "weapon": "Лисьи Клинки",    "foot_y": 189.0, "atb_rate": 0.36, "atk_dur": 0.52, "idle_fps": 8.6, "spd": "Быстр.", "atk": 34, "hp": 210, "color": Color(1.00, 0.56, 0.22), "ult": "ПЫЛАЮЩИЙ КЛЫК!",     "unlock_hint": "Старый мост (Глава 1)"},
	"hina":    {"slug": "hina",    "name": "Хина",    "role": "Ветер • Боец",      "weapon": "Перчатки Шторма", "foot_y": 191.0, "atb_rate": 0.42, "atk_dur": 0.46, "idle_fps": 9.2, "spd": "Быстр.", "atk": 31, "hp": 205, "color": Color(0.42, 0.92, 0.58), "ult": "ВИХРЬ ЛАДОНЕЙ!",     "unlock_hint": "Старый мост (Глава 1)"},
	"vesper":  {"slug": "vesper",  "name": "Веспер",  "role": "Тьма • Проклятия",  "weapon": "Гримуар Бездны",  "foot_y": 187.0, "atb_rate": 0.20, "atk_dur": 0.74, "idle_fps": 6.4, "spd": "Тяжёл.", "atk": 46, "hp": 230, "color": Color(0.72, 0.36, 1.00), "ult": "ЗАТМЕНИЕ БЕЗДНЫ!",   "unlock_hint": "Заброшенные руины"},
	"yuki":    {"slug": "yuki",    "name": "Юки",     "role": "Сакура • Лекарь",   "weapon": "Веер Сакуры",     "foot_y": 191.0, "atb_rate": 0.23, "atk_dur": 0.68, "idle_fps": 6.8, "spd": "Средн.", "atk": 28, "hp": 240, "color": Color(0.84, 0.62, 1.00), "ult": "БЛАГОСЛОВЕНИЕ САКУРЫ!", "unlock_hint": "Арена Оукхейвена"},
	"aoi":     {"slug": "aoi",     "name": "Аой",     "role": "Вода • Маг",        "weapon": "Жезл Прилива",    "foot_y": 191.0, "atb_rate": 0.25, "atk_dur": 0.66, "idle_fps": 7.0, "spd": "Средн.", "atk": 40, "hp": 215, "color": Color(0.30, 0.76, 1.00), "ult": "ШТОРМ ПРИЛИВА!",     "unlock_hint": "Логово Стража (Босс)"},
	"unicorn": {"slug": "unicorn", "name": "Юникорн", "role": "Свет • Поддержка",  "weapon": "Рог Звёзд",       "foot_y": 194.0, "atb_rate": 0.29, "atk_dur": 0.60, "idle_fps": 7.8, "spd": "Средн.", "atk": 32, "hp": 235, "color": Color(1.00, 0.90, 0.44), "ult": "ЗВЁЗДНОЕ СИЯНИЕ!",   "unlock_hint": "Логово Стража (Босс)"},
	"kolobok": {"slug": "kolobok", "name": "Колобок", "role": "Земля • Танк",      "weapon": "Золотая Корочка", "foot_y": 134.0, "atb_rate": 0.18, "atk_dur": 0.78, "idle_fps": 6.0, "spd": "Тяжёл.", "atk": 36, "hp": 320, "color": Color(0.96, 0.74, 0.26), "ult": "ЗОЛОТОЙ ТАРАН!",     "unlock_hint": "Секретный приз Арены"},
}

const HERO_ORDER := ["rin", "akane", "hina", "vesper", "yuki", "aoi", "unicorn", "kolobok"]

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

var gold: int = 180
var ore: int = 4
var crystal: int = 2
var essence: int = 1
var potions: int = 3

var chapter: int = 1
var current_node_id: String = "village_oak"
var unlocked_heroes: Array[String] = ["rin"]
var party: Array[String] = ["rin"]
var completed_nodes: Array[String] = []
var hero_levels: Dictionary = {}
var weapon_levels: Dictionary = {}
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
	current_node_id = "village_oak"
	unlocked_heroes = ["rin"]
	party = ["rin"]
	completed_nodes = []
	hero_levels = {}
	weapon_levels = {}
	hero_bond = {}
	for slug in HERO_ORDER:
		hero_levels[slug] = 1
		weapon_levels[slug] = 1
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


func mark_node_completed(node_id: String) -> void:
	if completed_nodes.find(node_id) < 0:
		completed_nodes.append(node_id)
	save_to_slot(0) # Autosave after every milestone!


func get_hero_atk(slug: String) -> int:
	var base: int = int(hero_db[slug]["atk"])
	var lv: int = int(hero_levels.get(slug, 1))
	var wlv: int = int(weapon_levels.get(slug, 1))
	return base + (lv - 1) * 5 + (wlv - 1) * 9


func get_hero_hp(slug: String) -> int:
	var base: int = int(hero_db[slug]["hp"])
	var lv: int = int(hero_levels.get(slug, 1))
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
		"current_node_id": current_node_id,
		"unlocked_heroes": unlocked_heroes,
		"party": party,
		"completed_nodes": completed_nodes,
		"hero_levels": hero_levels,
		"weapon_levels": weapon_levels,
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
	current_node_id = String(d.get("current_node_id", "village_oak"))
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
