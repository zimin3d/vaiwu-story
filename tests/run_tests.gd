extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const ApiClientScript := preload("res://scripts/character_api_client.gd")
const AppUpdaterScript := preload("res://scripts/app_updater.gd")
const HeroSkeleton2DScript := preload("res://scripts/hero_skeleton_2d.gd")
const Battle3DScript := preload("res://scripts/battle_3d_party.gd")
const BattleSurvivalScript := preload("res://scripts/battle_survival.gd")
const BattleDuelScript := preload("res://scripts/battle_duel.gd")
const BattleTacticalScript := preload("res://scripts/battle_tactical.gd")
const UiThemeScript := preload("res://scripts/ui_theme.gd")

var _passed := 0
var _failed := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


func _init() -> void:
	print("=== Vaiwu Story Headless Test Suite ===")
	_test_game_state_progression()
	_test_guild_quests_xp_and_road_trip()
	_test_town_tiers_and_economy()
	_test_save_and_load_roundtrip()
	_test_api_security_validation()
	_test_app_updater()
	_test_hero_skeleton_2d()
	_test_ui_theme_helpers()
	_test_all_4_battle_modes_start()
	_test_required_assets_exist()
	print("=== Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_guild_quests_xp_and_road_trip() -> void:
	var gs: Node = GameStateScript.new()
	gs._ready()
	_assert(gs.party_level == 1 and gs.party_xp == 0, "New game starts at Level 1 with 0 XP")
	_assert(gs.get_party_rank() == "F" and gs.get_hero_rank("rin") == "F", "New game starts at Rank F for party and Rin")

	# Verify all 7 ranks F, E, D, C, B, A, S exist in GUILD_QUESTS
	var seen_ranks := {}
	for q in gs.GUILD_QUESTS:
		seen_ranks[String(q["rank"])] = true
	for r in ["F", "E", "D", "C", "B", "A", "S"]:
		_assert(seen_ranks.has(r), "Guild has at least one quest of Rank %s" % r)

	_assert(gs.get_quests_for_city("village_oak").size() >= 4, "Starter village Guild offers 4+ quests")
	_assert(not gs.can_travel_from("village_oak"), "Cannot travel to Valden at Level 1")

	var lv_ups: int = gs.add_xp(240)
	_assert(lv_ups >= 2 and gs.party_level >= 3 and gs.get_party_rank() == "D", "Gaining XP raises party to Level 3 / Rank D")
	gs.party_level = 7
	_assert(gs.get_party_rank() == "S" and gs.get_hero_rank("rin") == "S", "Max progression reaches Rank S")
	gs.party_level = 3
	_assert(gs.can_travel_from("village_oak"), "Caravan to Trade City Valden unlocks at Level 3")

	gs.unlock_city("town_valden")
	_assert(gs.unlocked_cities.find("town_valden") >= 0, "Trade City Valden added to unlocked_cities")
	_assert(gs.get_quests_for_city("town_valden").size() >= 3, "Valden Guild offers higher-rank quests")

	gs.mark_quest_completed("q_old_bridge")
	_assert(gs.save_to_slot(4), "Saving guild progress to slot 4 succeeds")
	gs.reset_new_game()
	_assert(gs.load_from_slot(4), "Loading guild progress from slot 4 succeeds")
	_assert(gs.party_level >= 3 and gs.unlocked_cities.find("town_valden") >= 0, "Loaded save preserves level and unlocked cities")
	gs.free()


func _test_game_state_progression() -> void:
	var gs: Node = GameStateScript.new()
	gs._ready()
	_assert(gs.unlocked_heroes.size() == 1 and gs.unlocked_heroes[0] == "rin", "New game starts with only Rin unlocked")
	_assert(gs.is_node_unlocked("village_oak"), "Starter village Oakhaven is unlocked")
	_assert(gs.is_node_unlocked("forest_amb"), "Forest ambush is unlocked at start")
	_assert(not gs.is_node_unlocked("old_bridge"), "Old bridge is locked before forest ambush")
	_assert(not gs.is_node_unlocked("town_valden"), "Trade town Valden is locked before Old Bridge")
	_assert(not gs.is_node_unlocked("citadel_solaris"), "Capital Citadel Solaris is locked before Boss")

	gs.mark_node_completed("forest_amb")
	_assert(gs.is_node_unlocked("old_bridge"), "Old bridge unlocks after forest ambush")
	gs.mark_node_completed("old_bridge")
	_assert(gs.is_node_unlocked("town_valden"), "Trade town Valden unlocks after Old Bridge")
	_assert(gs.is_node_unlocked("ruins_3d"), "Ancient ruins unlock after Old Bridge")
	_assert(gs.is_node_unlocked("arena_duel"), "Valden Arena unlocks after Old Bridge")

	gs.mark_node_completed("ruins_3d")
	_assert(gs.is_node_unlocked("dragon_boss"), "Chapter 1 Boss unlocks after Ancient Ruins")
	gs.mark_node_completed("dragon_boss")
	_assert(gs.is_node_unlocked("citadel_solaris"), "Capital Citadel Solaris unlocks after Boss")
	gs.free()


func _test_town_tiers_and_economy() -> void:
	var gs: Node = GameStateScript.new()
	gs._ready()
	var v_node: Dictionary = gs.get_node_by_id("village_oak")
	var t_node: Dictionary = gs.get_node_by_id("town_valden")
	var c_node: Dictionary = gs.get_node_by_id("citadel_solaris")
	_assert(int(v_node["tier"]) == 1 and int(t_node["tier"]) == 2 and int(c_node["tier"]) == 3, "Town tiers grow 1 -> 2 -> 3")
	_assert(float(v_node["size"]) < float(t_node["size"]) and float(t_node["size"]) < float(c_node["size"]), "Map town icon sizes scale up with city size")
	_assert(gs.get_town_max_weapon_lv(1) == 2 and gs.get_town_max_weapon_lv(2) == 5 and gs.get_town_max_weapon_lv(3) == 10, "Forge upgrade cap grows with town tier")
	_assert(gs.get_town_max_skill_lv(1) == 2 and gs.get_town_max_skill_lv(2) == 5 and gs.get_town_max_skill_lv(3) == 10, "Training ground skill cap is basic (2) in village and grows in larger cities")
	var base_sm: float = gs.get_hero_skill_mult("rin")
	gs.skill_levels["rin"] = 2
	_assert(gs.get_hero_skill_mult("rin") > base_sm, "Training skills increases hero skill multiplier")

	var base_atk: int = gs.get_hero_atk("rin")
	gs.weapon_levels["rin"] = 3
	_assert(gs.get_hero_atk("rin") > base_atk, "Upgrading weapon increases hero ATK")
	gs.free()


func _test_save_and_load_roundtrip() -> void:
	var gs: Node = GameStateScript.new()
	gs._ready()
	gs.gold = 777
	gs.ore = 19
	gs.unlock_hero("akane")
	gs.unlock_hero("hina")
	gs.weapon_levels["akane"] = 4
	_assert(gs.save_to_slot(5), "Saving to manual slot 5 succeeds")

	gs.reset_new_game()
	_assert(gs.gold == 180 and gs.unlocked_heroes.size() == 1, "Reset restores starter state")
	_assert(gs.load_from_slot(5), "Loading from slot 5 succeeds")
	_assert(gs.gold == 777 and gs.ore == 19, "Loaded resources match saved slot")
	_assert(gs.unlocked_heroes.size() == 3, "Loaded unlocked heroes match saved slot")
	_assert(int(gs.weapon_levels.get("akane", 1)) == 4, "Loaded weapon levels match saved slot")
	gs.free()


func _test_api_security_validation() -> void:
	_assert(ApiClientScript.is_valid_slug("mira_01"), "Valid slug accepted")
	_assert(not ApiClientScript.is_valid_slug("../evil"), "Path traversal slug rejected")
	_assert(not ApiClientScript.is_valid_slug("a/b"), "Slash in slug rejected")
	_assert(not ApiClientScript.is_valid_slug(""), "Empty slug rejected")
	_assert(ApiClientScript.is_valid_base_url("http://192.168.0.176:8000"), "HTTP base URL accepted")
	_assert(ApiClientScript.is_valid_base_url("https://api.example.com"), "HTTPS base URL accepted")
	_assert(not ApiClientScript.is_valid_base_url("file:///etc/passwd"), "file:// scheme rejected")
	_assert(not ApiClientScript.is_valid_base_url("javascript:alert(1)"), "javascript: scheme rejected")
	_assert(not ApiClientScript.is_valid_image_buffer(PackedByteArray([1, 2, 3, 4])), "Invalid non-PNG buffer rejected")


func _test_required_assets_exist() -> void:
	var required := [
		"res://assets/ui/world_map_bg.png",
		"res://assets/ui/town_village_bg.png",
		"res://assets/ui/town_village_morning.png",
		"res://assets/ui/town_village_evening.png",
		"res://assets/ui/town_village_night.png",
		"res://assets/ui/town_city_bg.png",
		"res://assets/map_nodes/node_village.png",
		"res://assets/map_nodes/node_forest.png",
		"res://assets/map_nodes/node_bridge.png",
		"res://assets/map_nodes/node_town.png",
		"res://assets/map_nodes/node_ruins.png",
		"res://assets/map_nodes/node_arena.png",
		"res://assets/map_nodes/node_boss.png",
		"res://assets/map_nodes/node_citadel.png",
		"res://assets/portraits/portrait_rin.png",
		"res://assets/floors/floor_ruins.png",
		"res://assets/floors/floor_forest.png",
		"res://assets/floors/floor_dragon.png",
		"res://assets/floors/floor_goblin_camp.png",
		"res://assets/floors/floor_spider_ravine.png",
		"res://assets/floors/floor_crypt.png",
		"res://assets/floors/floor_swamp.png",
		"res://assets/sprites/monster_goblin_side.png",
		"res://assets/sprites/monster_spider_side.png",
		"res://assets/sprites/monster_wolf_side.png",
		"res://assets/sprites/monster_skeleton_side.png",
		"res://assets/sprites/monster_orc_side.png",
		"res://assets/sprites/monster_wyvern_side.png",
		"res://assets/portraits/portrait_mila.png",
		"res://assets/portraits/portrait_tara.png",
		"res://assets/portraits/portrait_clover.png",
		"res://assets/portraits/portrait_rika.png",
		"res://assets/skeleton/rin/head.png",
		"res://assets/skeleton/rin/torso.png",
		"res://assets/skeleton/rin/skirt.png",
		"res://assets/skeleton/rin/front_arm.png",
		"res://assets/skeleton/rin/back_arm.png",
		"res://assets/skeleton/rin/front_leg.png",
		"res://assets/skeleton/rin/back_leg.png",
		"res://assets/skeleton/rin/staff.png",
		"res://assets/skeleton/rin/flame_fx.png",
	]
	for p in required:
		_assert(FileAccess.file_exists(p), "Asset exists: %s" % p)


func _test_app_updater() -> void:
	_assert(AppUpdaterScript.is_newer_version("v0.5.0", "0.4.2"), "v0.5.0 is newer than 0.4.2")
	_assert(AppUpdaterScript.is_newer_version("v0.4.3", "0.4.2"), "v0.4.3 is newer than 0.4.2")
	_assert(not AppUpdaterScript.is_newer_version("v0.4.2", "0.4.2"), "v0.4.2 is not newer than 0.4.2")
	_assert(not AppUpdaterScript.is_newer_version("v0.4.1", "0.4.2"), "v0.4.1 is not newer than 0.4.2")
	_assert(AppUpdaterScript.is_trusted_download_url("https://github.com/zimin3d/vaiwu-story/releases/download/v0.5.0/vaiwu-story.apk"), "Accepts official GitHub release APK URL")
	_assert(not AppUpdaterScript.is_trusted_download_url("https://evil.example.com/fake.apk"), "Rejects untrusted APK download host")
	var sample := '{"tag_name":"v0.5.0","html_url":"https://github.com/zimin3d/vaiwu-story/releases/tag/v0.5.0","body":"New chapter!","assets":[{"name":"vaiwu-story.apk","size":52428800,"browser_download_url":"https://github.com/zimin3d/vaiwu-story/releases/download/v0.5.0/vaiwu-story.apk"}]}'
	var info: Dictionary = AppUpdaterScript.parse_release_payload(sample, "0.4.2")
	_assert(bool(info["ok"]) and bool(info["has_update"]), "Parses valid GitHub release JSON and detects newer version")
	_assert(String(info["download_url"]).ends_with("vaiwu-story.apk"), "Extracts direct APK download URL")


func _test_hero_skeleton_2d() -> void:
	var gs: Node = GameStateScript.new()
	gs._ready()
	_assert(not HeroSkeleton2DScript.has_rig("nonexistent"), "HeroSkeleton2D returns false for unknown hero")
	for slug in gs.HERO_ORDER:
		var s: String = String(slug)
		_assert(HeroSkeleton2DScript.has_rig(s), "HeroSkeleton2D rig exists for %s" % s)
		var rig: Node2D = HeroSkeleton2DScript.new()
		rig.setup(s)
		_assert(rig.skeleton is Skeleton2D, "%s creates a real Skeleton2D" % s)
		_assert(rig.get_bone_count() >= 3, "%s has >= 3 Bone2D joints" % s)
		var anims: PackedStringArray = rig.get_animation_names()
		for req in ["idle", "walk", "attack", "hit", "ult"]:
			_assert(anims.has(req), "%s Skeleton2D has '%s' animation" % [s, req])
		rig.free()
	gs.free()


func _test_ui_theme_helpers() -> void:
	var elem_fire: Dictionary = UiThemeScript.get_element_info("Огонь • Маг AoE")
	_assert(String(elem_fire["name"]) == "ОГОНЬ", "UiTheme parses fire element from hero role")
	var elem_ice: Dictionary = UiThemeScript.get_element_info("Лёд • Снайпер")
	_assert(String(elem_ice["name"]) == "ЛЁД", "UiTheme parses ice element from hero role")
	var badge: PanelContainer = UiThemeScript.make_pill_badge("РАНГ S", Color(1.0, 0.8, 0.2))
	_assert(badge != null and badge.get_child_count() == 1, "UiTheme creates styled pill badge")
	badge.free()
	var bar: Dictionary = UiThemeScript.make_trailing_bar(Color(0.2, 0.8, 0.4), 16.0)
	UiThemeScript.update_trailing_bar(bar, 100.0, 100.0, 0.016)
	UiThemeScript.update_trailing_bar(bar, 40.0, 100.0, 0.016)
	_assert((bar["main"] as ProgressBar).value == 40.0 and (bar["trail"] as ProgressBar).value > 40.0, "UiTheme trailing HP bar lags smoothly behind damage")
	(bar["wrap"] as Control).free()


func _test_all_4_battle_modes_start() -> void:
	var created_gs := false
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		gs = GameStateScript.new()
		gs.name = "GameState"
		root.add_child(gs)
		if gs.hero_db.is_empty():
			gs._ready()
		created_gs = true

	var test_party: Array[String] = ["rin", "tara"]

	# 1. Party 3D Battle
	var b3d: Node3D = Battle3DScript.new()
	b3d.setup(0, false, test_party)
	root.add_child(b3d)
	if b3d._cam == null:
		b3d._ready()
	b3d._process(0.016)
	_assert(b3d._cam != null and b3d._cam.current, "Battle3D creates active current Camera3D")
	_assert(b3d._heroes.size() == 2 and b3d._enemies.size() == 3, "Battle3D spawns 2 heroes and 3 enemies")
	_assert(b3d._heroes[0]["idle"].size() >= 16 and b3d._heroes[0]["attack"].size() >= 16, "Battle3D loads Rin's 16-frame HQ Idle+Attack")
	_assert(b3d._heroes[1]["idle"].size() >= 16 and b3d._heroes[1]["attack"].size() >= 16, "Battle3D loads Tara's 16-frame HQ Idle+Attack")
	_assert(b3d._slash_tex != null, "Battle3D generates crescent slash VFX texture")
	b3d._trigger_action(0, 0)
	_assert(b3d._slash_vfx.size() >= 1, "Battle3D attack spawns slash VFX arc")
	root.remove_child(b3d)
	b3d.free()

	var screen_root := Control.new()
	screen_root.size = Vector2(1920, 1080)
	root.add_child(screen_root)

	# 2. Survival Battle
	var bsurv: Control = BattleSurvivalScript.new()
	bsurv.setup("rin")
	screen_root.add_child(bsurv)
	if bsurv._hero_spr == null:
		bsurv._ready()
	bsurv._process(0.016)
	var surv_bg := bsurv.get_node_or_null("GroundBg") as TextureRect
	_assert(bsurv.anchor_right == 1.0 and bsurv.anchor_bottom == 1.0 and bsurv.offset_right == 0.0 and bsurv.offset_bottom == 0.0, "BattleSurvival anchors/offsets fill full screen (not 0x0)")
	_assert(surv_bg != null and surv_bg.texture != null, "BattleSurvival renders GroundBg texture (no grey screen)")
	_assert(bsurv._hero_spr != null and bsurv._hero_spr.texture != null, "BattleSurvival renders heroine sprite")
	_assert(bsurv._hero_spr.size.x <= 200.0 and bsurv._hero_spr.size.y <= 200.0, "BattleSurvival hero sprite keeps 180x180 size (not 448x448)")
	screen_root.remove_child(bsurv)
	bsurv.free()

	# 3. 1v1 Arena Duel
	var bduel: Control = BattleDuelScript.new()
	bduel.setup("tara")
	screen_root.add_child(bduel)
	if bduel._hero_spr == null:
		bduel._ready()
	bduel._process(0.016)
	var duel_bg := bduel.get_node_or_null("ArenaBg") as TextureRect
	_assert(bduel.anchor_right == 1.0 and bduel.anchor_bottom == 1.0 and bduel.offset_right == 0.0 and bduel.offset_bottom == 0.0, "BattleDuel anchors/offsets fill full screen (not 0x0)")
	_assert(duel_bg != null and duel_bg.texture != null, "BattleDuel renders ArenaBg texture (no grey screen)")
	_assert(bduel._hero_spr != null and bduel._hero_spr.texture != null, "BattleDuel renders heroine sprite")
	var hp_before: float = bduel._boss_hp
	bduel._turn("atk")
	_assert(bduel._boss_hp < hp_before, "BattleDuel attack action reduces boss HP")
	screen_root.remove_child(bduel)
	bduel.free()

	# 4. 6x4 Tactical Battle
	var btac: Control = BattleTacticalScript.new()
	btac.setup(test_party)
	screen_root.add_child(btac)
	if btac._cell_btns.is_empty():
		btac._ready()
	var tac_bg := btac.get_node_or_null("TacticalBg") as TextureRect
	_assert(btac.anchor_right == 1.0 and btac.anchor_bottom == 1.0 and btac.offset_right == 0.0 and btac.offset_bottom == 0.0, "BattleTactical anchors/offsets fill full screen (not 0x0)")
	_assert(tac_bg != null and tac_bg.texture != null, "BattleTactical renders TacticalBg texture (no grey screen)")
	_assert(btac._cell_btns.size() == 24, "BattleTactical builds 6x4 (24-cell) grid")
	_assert(btac._heroes.size() == 2 and btac._enemies.size() == 3, "BattleTactical spawns 2 heroes and 3 enemies")
	screen_root.remove_child(btac)
	btac.free()

	root.remove_child(screen_root)
	screen_root.free()

	if created_gs:
		root.remove_child(gs)
		gs.free()
