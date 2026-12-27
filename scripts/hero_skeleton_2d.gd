class_name HeroSkeleton2D
extends Node2D

## Data-driven 2D skeletal rig (Skeleton2D + Bone2D + AnimationPlayer) for all heroines.
## Reads assets/skeleton/<slug>/rig_meta.json (with special Rin Flame Staff & Kolobok squash-stretch support).
## Works both in 2D UI/Survival/Tactical/Duel and inside a transparent SubViewport for 3D Sprite3D battles.

var hero_slug: String = "rin"
var rig_type: String = "humanoid"
var skeleton: Skeleton2D
var anim_player: AnimationPlayer
var bones: Dictionary = {}
var _flame_sprite: Sprite2D
var _pelvis_rest: Vector2 = Vector2(224.0, 188.0)
var _has_staff: bool = false
var show_bones: bool = false


static func has_rig(slug: String) -> bool:
	return FileAccess.file_exists("res://assets/skeleton/%s/rig_meta.json" % slug)


func setup(slug: String = "rin") -> void:
	hero_slug = slug
	for c in get_children():
		c.queue_free()
	bones.clear()
	_flame_sprite = null
	_has_staff = false

	var meta := _load_meta(slug)
	rig_type = String(meta.get("type", "humanoid"))
	if rig_type == "round":
		_build_round_skeleton(meta)
		_build_round_animations()
	elif slug == "rin":
		_build_rin_skeleton()
		_build_humanoid_animations()
	else:
		_build_data_humanoid_skeleton(meta)
		_build_humanoid_animations()
	play_anim("idle")


func _ready() -> void:
	if skeleton == null:
		setup(hero_slug)


func _process(_delta: float) -> void:
	if show_bones:
		queue_redraw()


func _draw() -> void:
	if not show_bones or skeleton == null:
		return
	var links: Array = []
	if rig_type == "round":
		links = [["Pelvis", "Body"], ["Body", "Aura"]]
	else:
		links = [
			["Pelvis", "BackLeg"], ["Pelvis", "FrontLeg"], ["Pelvis", "Skirt"],
			["Pelvis", "Torso"], ["Torso", "Head"], ["Torso", "FrontArm"],
			["Torso", "BackArm"]
		]
		if _has_staff:
			links.append(["BackArm", "Staff"])
			links.append(["Staff", "StaffTip"])
	var inv := global_transform.affine_inverse()
	for pair in links:
		if bones.has(pair[0]) and bones.has(pair[1]):
			var p0: Vector2 = inv * (bones[pair[0]] as Bone2D).global_position
			var p1: Vector2 = inv * (bones[pair[1]] as Bone2D).global_position
			draw_line(p0, p1, Color(0.25, 0.95, 1.0, 0.90), 3.0, true)
	for bname in bones:
		var p: Vector2 = inv * (bones[bname] as Bone2D).global_position
		draw_circle(p, 5.5, Color(1.0, 0.88, 0.25, 0.95))
		draw_circle(p, 2.5, Color(0.10, 0.12, 0.20, 1.0))


func _load_meta(slug: String) -> Dictionary:
	var path := "res://assets/skeleton/%s/rig_meta.json" % slug
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}


func _load_part(part_name: String) -> Texture2D:
	var path := "res://assets/skeleton/%s/%s.png" % [hero_slug, part_name]
	return load(path) as Texture2D


func _make_bone(bname: String, parent: Node, pos: Vector2, rot_deg: float = 0.0, length: float = 36.0) -> Bone2D:
	var b := Bone2D.new()
	b.name = bname
	b.position = pos
	b.rotation_degrees = rot_deg
	b.set_length(length)
	b.set_autocalculate_length_and_angle(false)
	parent.add_child(b)
	b.set_rest(b.transform)
	bones[bname] = b
	return b


func _attach_sprite(parent: Node, part_name: String, offset: Vector2, z: int, additive: bool = false) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "Spr_" + part_name
	s.texture = _load_part(part_name)
	s.centered = false
	s.offset = offset
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	parent.add_child(s)
	return s


func _v2(arr: Variant, fallback: Vector2) -> Vector2:
	if typeof(arr) == TYPE_ARRAY and (arr as Array).size() >= 2:
		return Vector2(float(arr[0]), float(arr[1]))
	return fallback


func _build_rin_skeleton() -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	_pelvis_rest = Vector2(224.0, 188.0)
	_has_staff = true

	var pelvis := _make_bone("Pelvis", skeleton, _pelvis_rest, 0.0, 32.0)

	var back_leg := _make_bone("BackLeg", pelvis, Vector2(-14.0, 36.0), 0.0, 150.0)
	_attach_sprite(back_leg, "back_leg", Vector2(-29.0, -13.0), 1)

	var front_leg := _make_bone("FrontLeg", pelvis, Vector2(2.0, 36.0), 0.0, 175.0)
	_attach_sprite(front_leg, "front_leg", Vector2(-45.0, -13.0), 2)

	var torso := _make_bone("Torso", pelvis, Vector2(-8.0, -2.0), 0.0, 82.0)

	var back_arm := _make_bone("BackArm", torso, Vector2(-14.0, -36.0), 0.0, 48.0)
	var staff := _make_bone("Staff", back_arm, Vector2(-24.0, 40.0), -22.0, 130.0)
	_attach_sprite(staff, "staff", Vector2(-50.0, -165.0), 3)

	var staff_tip := _make_bone("StaffTip", staff, Vector2(0.0, -124.0), 0.0, 24.0)
	_flame_sprite = _attach_sprite(staff_tip, "flame_fx", Vector2(-64.0, -64.0), 8, true)
	_flame_sprite.scale = Vector2(0.62, 0.62)
	_flame_sprite.modulate = Color(1.0, 0.85, 0.55, 0.78)

	_attach_sprite(back_arm, "back_arm", Vector2(-38.0, -9.0), 4)
	_attach_sprite(torso, "torso", Vector2(-40.0, -93.0), 4)

	var skirt := _make_bone("Skirt", pelvis, Vector2(0.0, 0.0), 0.0, 45.0)
	_attach_sprite(skirt, "skirt", Vector2(-47.0, -18.0), 5)

	var head := _make_bone("Head", torso, Vector2(2.0, -82.0), 0.0, 64.0)
	_attach_sprite(head, "head", Vector2(-40.0, -64.0), 6)

	var front_arm := _make_bone("FrontArm", torso, Vector2(20.0, -64.0), 0.0, 74.0)
	_attach_sprite(front_arm, "front_arm", Vector2(-13.0, -21.0), 7)


func _build_data_humanoid_skeleton(meta: Dictionary) -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)

	var parts: Dictionary = meta.get("parts", {})
	_pelvis_rest = _v2(meta.get("pelvis"), Vector2(224.0, 210.0))
	var p_torso := _v2(parts.get("torso", {}).get("pivot"), _pelvis_rest)
	var p_head := _v2(parts.get("head", {}).get("pivot"), _pelvis_rest + Vector2(0, -76))
	var p_skirt := _v2(parts.get("skirt", {}).get("pivot"), _pelvis_rest + Vector2(0, 4))
	var p_barm := _v2(parts.get("back_arm", {}).get("pivot"), p_torso + Vector2(-22, -48))
	var p_farm := _v2(parts.get("front_arm", {}).get("pivot"), p_torso + Vector2(22, -48))
	var p_fleg := _v2(parts.get("front_leg", {}).get("pivot"), _pelvis_rest + Vector2(-16, 32))
	var p_bleg := _v2(parts.get("back_leg", {}).get("pivot"), _pelvis_rest + Vector2(16, 32))

	var pelvis := _make_bone("Pelvis", skeleton, _pelvis_rest, 0.0, 32.0)

	var back_leg := _make_bone("BackLeg", pelvis, p_bleg - _pelvis_rest, 0.0, 130.0)
	_attach_sprite(back_leg, "back_leg", _v2(parts.get("back_leg", {}).get("offset"), Vector2(-30, -10)), 1)

	var front_leg := _make_bone("FrontLeg", pelvis, p_fleg - _pelvis_rest, 0.0, 145.0)
	_attach_sprite(front_leg, "front_leg", _v2(parts.get("front_leg", {}).get("offset"), Vector2(-40, -10)), 2)

	var torso := _make_bone("Torso", pelvis, p_torso - _pelvis_rest, 0.0, 74.0)

	var back_arm := _make_bone("BackArm", torso, p_barm - p_torso, 0.0, 56.0)
	_attach_sprite(back_arm, "back_arm", _v2(parts.get("back_arm", {}).get("offset"), Vector2(-40, -10)), 3)

	_attach_sprite(torso, "torso", _v2(parts.get("torso", {}).get("offset"), Vector2(-36, -70)), 4)

	var skirt := _make_bone("Skirt", pelvis, p_skirt - _pelvis_rest, 0.0, 44.0)
	_attach_sprite(skirt, "skirt", _v2(parts.get("skirt", {}).get("offset"), Vector2(-48, -16)), 5)

	var head := _make_bone("Head", torso, p_head - p_torso, 0.0, 62.0)
	_attach_sprite(head, "head", _v2(parts.get("head", {}).get("offset"), Vector2(-40, -64)), 6)

	var front_arm := _make_bone("FrontArm", torso, p_farm - p_torso, 0.0, 62.0)
	_attach_sprite(front_arm, "front_arm", _v2(parts.get("front_arm", {}).get("offset"), Vector2(-14, -18)), 7)


func _build_round_skeleton(meta: Dictionary) -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	var parts: Dictionary = meta.get("parts", {})
	_pelvis_rest = _v2(meta.get("pelvis"), Vector2(224.0, 355.0))
	var pelvis := _make_bone("Pelvis", skeleton, _pelvis_rest, 0.0, 32.0)
	var body := _make_bone("Body", pelvis, Vector2.ZERO, 0.0, 90.0)
	_attach_sprite(body, "body", _v2(parts.get("body", {}).get("offset"), Vector2(-90, -160)), 3)
	var aura := _make_bone("Aura", body, Vector2(0.0, -76.0), 0.0, 32.0)
	_flame_sprite = _attach_sprite(aura, "aura", Vector2(-80.0, -80.0), 1, true)
	_flame_sprite.scale = Vector2(0.85, 0.85)


func _add_rot_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var tid := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tid, NodePath("Skeleton2D/" + bone_path + ":rotation_degrees"))
	anim.track_set_interpolation_type(tid, Animation.INTERPOLATION_CUBIC)
	for kv in keys:
		anim.track_insert_key(tid, float(kv[0]), float(kv[1]))


func _add_pos_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var tid := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tid, NodePath("Skeleton2D/" + bone_path + ":position"))
	anim.track_set_interpolation_type(tid, Animation.INTERPOLATION_CUBIC)
	for kv in keys:
		anim.track_insert_key(tid, float(kv[0]), kv[1] as Vector2)


func _add_scale_track(anim: Animation, node_path: String, keys: Array) -> void:
	var tid := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tid, NodePath("Skeleton2D/" + node_path + ":scale"))
	anim.track_set_interpolation_type(tid, Animation.INTERPOLATION_CUBIC)
	for kv in keys:
		anim.track_insert_key(tid, float(kv[0]), kv[1] as Vector2)


func _build_humanoid_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var p0 := _pelvis_rest
	var lib := AnimationLibrary.new()

	# 1. IDLE (1.6s lively JRPG combat breathing, hip sway, expressive head/arms/skirt motion!)
	var idle := Animation.new()
	idle.length = 1.6
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(idle, "Pelvis", [[0.0, p0], [0.4, p0 + Vector2(-5, 9)], [0.8, p0 + Vector2(0, -2)], [1.2, p0 + Vector2(5, 8)], [1.6, p0]])
	_add_rot_track(idle, "Pelvis/Torso", [[0.0, 0.0], [0.4, 6.5], [0.8, 0.5], [1.2, -5.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/Head", [[0.0, 0.0], [0.45, -9.5], [0.85, 2.0], [1.25, 8.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Skirt", [[0.0, 0.0], [0.45, -8.5], [0.85, 2.0], [1.25, 8.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.4, -15.0], [0.8, 3.0], [1.2, 13.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.4, 17.0], [0.8, -3.0], [1.2, -12.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/FrontLeg", [[0.0, 0.0], [0.4, -7.0], [0.8, 1.0], [1.2, 5.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/BackLeg", [[0.0, 0.0], [0.4, 7.5], [0.8, -1.0], [1.2, -6.5], [1.6, 0.0]])
	if _has_staff:
		_add_rot_track(idle, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.4, -33.0], [0.8, -19.0], [1.2, -13.0], [1.6, -22.0]])
		_add_scale_track(idle, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.58, 0.58)], [0.4, Vector2(0.92, 0.92)], [0.8, Vector2(0.54, 0.54)], [1.2, Vector2(0.86, 0.86)], [1.6, Vector2(0.58, 0.58)]])
	lib.add_animation("idle", idle)

	# 2. WALK (0.56s lively stride for Survival & Tactical grid movement!)
	var walk := Animation.new()
	walk.length = 0.56
	walk.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(walk, "Pelvis", [[0.0, p0], [0.14, p0 + Vector2(-4, -10)], [0.28, p0 + Vector2(0, 3)], [0.42, p0 + Vector2(4, -10)], [0.56, p0]])
	_add_rot_track(walk, "Pelvis/Torso", [[0.0, -7.0], [0.14, -11.0], [0.28, -5.0], [0.42, -11.0], [0.56, -7.0]])
	_add_rot_track(walk, "Pelvis/Torso/Head", [[0.0, 5.0], [0.14, 9.0], [0.28, 3.0], [0.42, 9.0], [0.56, 5.0]])
	_add_rot_track(walk, "Pelvis/Skirt", [[0.0, 0.0], [0.14, 11.0], [0.28, -2.0], [0.42, -11.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/FrontLeg", [[0.0, 0.0], [0.14, -22.0], [0.28, 0.0], [0.42, 20.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/BackLeg", [[0.0, 0.0], [0.14, 22.0], [0.28, 0.0], [0.42, -20.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.14, 24.0], [0.28, 0.0], [0.42, -22.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.14, -20.0], [0.28, 0.0], [0.42, 24.0], [0.56, 0.0]])
	lib.add_animation("walk", walk)

	# 3. ATTACK (0.58s big dynamic coil -> lunge -> wide weapon/arm strike -> recovery)
	var atk := Animation.new()
	atk.length = 0.58
	atk.loop_mode = Animation.LOOP_NONE
	_add_pos_track(atk, "Pelvis", [[0.0, p0], [0.13, p0 + Vector2(20, 10)], [0.28, p0 + Vector2(-34, -8)], [0.44, p0 + Vector2(-18, -2)], [0.58, p0]])
	_add_rot_track(atk, "Pelvis/Torso", [[0.0, 0.0], [0.13, 18.0], [0.28, -24.0], [0.44, -14.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/Head", [[0.0, 0.0], [0.13, -12.0], [0.28, 16.0], [0.44, 8.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Skirt", [[0.0, 0.0], [0.13, -14.0], [0.30, 18.0], [0.46, 8.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.13, 28.0], [0.28, -46.0], [0.44, -26.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.13, -32.0], [0.28, 66.0], [0.44, 42.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/FrontLeg", [[0.0, 0.0], [0.13, 14.0], [0.28, -20.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/BackLeg", [[0.0, 0.0], [0.13, -10.0], [0.28, 24.0], [0.58, 0.0]])
	if _has_staff:
		_add_rot_track(atk, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.13, 18.0], [0.28, -76.0], [0.44, -56.0], [0.58, -22.0]])
		_add_scale_track(atk, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.60, 0.60)], [0.13, Vector2(1.15, 1.15)], [0.28, Vector2(1.95, 1.95)], [0.44, Vector2(1.25, 1.25)], [0.58, Vector2(0.60, 0.60)]])
	lib.add_animation("attack", atk)

	# 4. HIT (0.30s crisp recoil & recovery)
	var hit := Animation.new()
	hit.length = 0.30
	hit.loop_mode = Animation.LOOP_NONE
	_add_pos_track(hit, "Pelvis", [[0.0, p0], [0.09, p0 + Vector2(26, 8)], [0.30, p0]])
	_add_rot_track(hit, "Pelvis/Torso", [[0.0, 0.0], [0.09, 22.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/Head", [[0.0, 0.0], [0.10, 20.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.09, 36.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.09, -28.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Skirt", [[0.0, 0.0], [0.12, -16.0], [0.30, 0.0]])
	lib.add_animation("hit", hit)

	# 5. ULT (1.05s dramatic leap/charge + massive strike!)
	var ult := Animation.new()
	ult.length = 1.05
	ult.loop_mode = Animation.LOOP_NONE
	_add_pos_track(ult, "Pelvis", [[0.0, p0], [0.32, p0 + Vector2(8, -22)], [0.62, p0 + Vector2(4, -26)], [0.82, p0 + Vector2(-34, 4)], [1.05, p0]])
	_add_rot_track(ult, "Pelvis/Torso", [[0.0, 0.0], [0.32, 16.0], [0.62, 18.0], [0.82, -26.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/Head", [[0.0, 0.0], [0.32, -16.0], [0.62, -14.0], [0.82, 16.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.32, 72.0], [0.62, 78.0], [0.82, 48.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.32, -38.0], [0.62, -44.0], [0.82, -32.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Skirt", [[0.0, 0.0], [0.32, -14.0], [0.82, 20.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/FrontLeg", [[0.0, 0.0], [0.32, 16.0], [0.82, -18.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/BackLeg", [[0.0, 0.0], [0.32, -14.0], [0.82, 22.0], [1.05, 0.0]])
	if _has_staff:
		_add_rot_track(ult, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.32, -62.0], [0.62, -68.0], [0.82, -82.0], [1.05, -22.0]])
		_add_scale_track(ult, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.60, 0.60)], [0.32, Vector2(1.65, 1.65)], [0.62, Vector2(2.25, 2.25)], [0.82, Vector2(2.60, 2.60)], [1.05, Vector2(0.60, 0.60)]])
	lib.add_animation("ult", ult)

	anim_player.add_animation_library("", lib)
	anim_player.animation_finished.connect(_on_anim_finished)


func _build_round_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var p0 := _pelvis_rest
	var lib := AnimationLibrary.new()

	var idle := Animation.new()
	idle.length = 1.2
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(idle, "Pelvis", [[0.0, p0], [0.3, p0 + Vector2(0, -16)], [0.6, p0], [0.9, p0 + Vector2(0, -10)], [1.2, p0]])
	_add_scale_track(idle, "Pelvis/Body", [[0.0, Vector2(1.06, 0.94)], [0.3, Vector2(0.92, 1.10)], [0.6, Vector2(1.08, 0.92)], [0.9, Vector2(0.95, 1.06)], [1.2, Vector2(1.06, 0.94)]])
	_add_rot_track(idle, "Pelvis/Body", [[0.0, 0.0], [0.3, -8.0], [0.6, 0.0], [0.9, 8.0], [1.2, 0.0]])
	lib.add_animation("idle", idle)

	var walk := Animation.new()
	walk.length = 0.50
	walk.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(walk, "Pelvis", [[0.0, p0], [0.25, p0 + Vector2(0, -24)], [0.50, p0]])
	_add_rot_track(walk, "Pelvis/Body", [[0.0, 0.0], [0.25, -22.0], [0.50, 0.0]])
	_add_scale_track(walk, "Pelvis/Body", [[0.0, Vector2(1.12, 0.88)], [0.25, Vector2(0.88, 1.14)], [0.50, Vector2(1.12, 0.88)]])
	lib.add_animation("walk", walk)

	var atk := Animation.new()
	atk.length = 0.56
	atk.loop_mode = Animation.LOOP_NONE
	_add_pos_track(atk, "Pelvis", [[0.0, p0], [0.14, p0 + Vector2(22, 0)], [0.28, p0 + Vector2(-46, -24)], [0.46, p0 + Vector2(-18, 0)], [0.56, p0]])
	_add_rot_track(atk, "Pelvis/Body", [[0.0, 0.0], [0.14, 18.0], [0.28, -36.0], [0.56, 0.0]])
	_add_scale_track(atk, "Pelvis/Body", [[0.0, Vector2(1.0, 1.0)], [0.14, Vector2(1.18, 0.84)], [0.28, Vector2(1.22, 0.86)], [0.56, Vector2(1.0, 1.0)]])
	lib.add_animation("attack", atk)

	var hit := Animation.new()
	hit.length = 0.30
	hit.loop_mode = Animation.LOOP_NONE
	_add_pos_track(hit, "Pelvis", [[0.0, p0], [0.10, p0 + Vector2(28, -6)], [0.30, p0]])
	_add_scale_track(hit, "Pelvis/Body", [[0.0, Vector2(1.0, 1.0)], [0.10, Vector2(0.80, 1.24)], [0.30, Vector2(1.0, 1.0)]])
	lib.add_animation("hit", hit)

	var ult := Animation.new()
	ult.length = 1.00
	ult.loop_mode = Animation.LOOP_NONE
	_add_pos_track(ult, "Pelvis", [[0.0, p0], [0.35, p0 + Vector2(0, -48)], [0.75, p0 + Vector2(-54, -14)], [1.00, p0]])
	_add_rot_track(ult, "Pelvis/Body", [[0.0, 0.0], [0.35, -180.0], [0.75, -360.0], [1.00, -360.0]])
	_add_scale_track(ult, "Pelvis/Body/Aura/Spr_aura", [[0.0, Vector2(0.85, 0.85)], [0.4, Vector2(1.9, 1.9)], [0.75, Vector2(2.3, 2.3)], [1.0, Vector2(0.85, 0.85)]])
	lib.add_animation("ult", ult)

	anim_player.add_animation_library("", lib)
	anim_player.animation_finished.connect(_on_anim_finished)


func _on_anim_finished(anim_name: StringName) -> void:
	if anim_name != &"idle" and anim_name != &"walk" and anim_player != null and anim_player.has_animation("idle"):
		anim_player.play("idle", 0.12)


func play_anim(anim_name: String) -> void:
	if anim_player == null:
		return
	var target := anim_name if anim_player.has_animation(anim_name) else "idle"
	if (target == "idle" or target == "walk") and anim_player.current_animation == target and anim_player.is_playing():
		return
	anim_player.play(target, 0.10)


func get_bone_count() -> int:
	return bones.size()


func get_animation_names() -> PackedStringArray:
	if anim_player == null:
		return PackedStringArray()
	return anim_player.get_animation_list()
