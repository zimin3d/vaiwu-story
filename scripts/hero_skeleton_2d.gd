class_name HeroSkeleton2D
extends Node2D

## Reusable 2D skeletal rig (Skeleton2D + Bone2D + AnimationPlayer) for heroines.
## Designed to work both directly in 2D UI (Codex) and inside a transparent SubViewport
## driving a Sprite3D + silhouette ground shadow in pseudo-3D battles at smooth 60 FPS.

const SUPPORTED_SLUGS := ["rin"]

var hero_slug: String = "rin"
var skeleton: Skeleton2D
var anim_player: AnimationPlayer
var bones: Dictionary = {}
var _flame_sprite: Sprite2D
var show_bones: bool = false


func _process(_delta: float) -> void:
	if show_bones:
		queue_redraw()


func _draw() -> void:
	if not show_bones or skeleton == null:
		return
	var links := [
		["Pelvis", "BackLeg"], ["Pelvis", "FrontLeg"], ["Pelvis", "Skirt"],
		["Pelvis", "Torso"], ["Torso", "Head"], ["Torso", "FrontArm"],
		["Torso", "BackArm"], ["BackArm", "Staff"], ["Staff", "StaffTip"]
	]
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


static func has_rig(slug: String) -> bool:
	return SUPPORTED_SLUGS.has(slug)


func setup(slug: String = "rin") -> void:
	hero_slug = slug
	for c in get_children():
		c.queue_free()
	bones.clear()
	_build_rin_skeleton()
	_build_animations()
	play_anim("idle")


func _ready() -> void:
	if skeleton == null:
		setup(hero_slug)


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


func _build_rin_skeleton() -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)

	# Coordinates match 448x448 canvas with feet anchored near y = 412 (foot_y = 188)
	var pelvis := _make_bone("Pelvis", skeleton, Vector2(224.0, 188.0), 0.0, 32.0)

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
	_flame_sprite.scale = Vector2(0.55, 0.55)
	_flame_sprite.modulate = Color(1.0, 0.85, 0.55, 0.72)

	_attach_sprite(back_arm, "back_arm", Vector2(-38.0, -9.0), 4)
	_attach_sprite(torso, "torso", Vector2(-40.0, -93.0), 4)

	var skirt := _make_bone("Skirt", pelvis, Vector2(0.0, 0.0), 0.0, 45.0)
	_attach_sprite(skirt, "skirt", Vector2(-47.0, -18.0), 5)

	var head := _make_bone("Head", torso, Vector2(2.0, -82.0), 0.0, 64.0)
	_attach_sprite(head, "head", Vector2(-40.0, -64.0), 6)

	var front_arm := _make_bone("FrontArm", torso, Vector2(20.0, -64.0), 0.0, 74.0)
	_attach_sprite(front_arm, "front_arm", Vector2(-13.0, -21.0), 7)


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


func _build_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var lib := AnimationLibrary.new()

	# 1. IDLE (2.0s smooth breathing, hip sway, skirt follow-through, head tilt, floating staff & flame pulse)
	var idle := Animation.new()
	idle.length = 2.0
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(idle, "Pelvis", [[0.0, Vector2(224, 188)], [0.5, Vector2(222, 192)], [1.0, Vector2(224, 188)], [1.5, Vector2(226, 191)], [2.0, Vector2(224, 188)]])
	_add_rot_track(idle, "Pelvis/Torso", [[0.0, 0.0], [0.5, 3.2], [1.0, 0.5], [1.5, -2.5], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/Head", [[0.0, 0.0], [0.6, -5.5], [1.1, 1.5], [1.6, 4.0], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/Skirt", [[0.0, 0.0], [0.55, -4.5], [1.05, 1.0], [1.55, 4.2], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.5, -7.5], [1.0, 2.0], [1.5, 6.5], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.5, 8.5], [1.0, -1.5], [1.5, -5.5], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.5, -27.0], [1.0, -20.0], [1.5, -17.0], [2.0, -22.0]])
	_add_rot_track(idle, "Pelvis/FrontLeg", [[0.0, 0.0], [0.5, -3.5], [1.0, 0.0], [1.5, 2.5], [2.0, 0.0]])
	_add_rot_track(idle, "Pelvis/BackLeg", [[0.0, 0.0], [0.5, 4.0], [1.0, 0.0], [1.5, -3.0], [2.0, 0.0]])
	_add_scale_track(idle, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.52, 0.52)], [0.5, Vector2(0.72, 0.72)], [1.0, Vector2(0.50, 0.50)], [1.5, Vector2(0.68, 0.68)], [2.0, Vector2(0.52, 0.52)]])
	lib.add_animation("idle", idle)

	# 2. ATTACK (0.64s dynamic coil -> cast lunge -> staff swing + flame burst -> recovery)
	var atk := Animation.new()
	atk.length = 0.64
	atk.loop_mode = Animation.LOOP_NONE
	_add_pos_track(atk, "Pelvis", [[0.0, Vector2(224, 188)], [0.14, Vector2(236, 193)], [0.30, Vector2(204, 183)], [0.46, Vector2(212, 186)], [0.64, Vector2(224, 188)]])
	_add_rot_track(atk, "Pelvis/Torso", [[0.0, 0.0], [0.14, 12.0], [0.30, -16.0], [0.46, -10.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/Head", [[0.0, 0.0], [0.14, -8.0], [0.30, 10.0], [0.48, 5.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/Skirt", [[0.0, 0.0], [0.14, -9.0], [0.32, 12.0], [0.50, 4.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.14, 18.0], [0.30, -34.0], [0.46, -20.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.14, -22.0], [0.30, 48.0], [0.46, 32.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.14, 10.0], [0.30, -64.0], [0.46, -48.0], [0.64, -22.0]])
	_add_rot_track(atk, "Pelvis/FrontLeg", [[0.0, 0.0], [0.14, 8.0], [0.30, -12.0], [0.64, 0.0]])
	_add_rot_track(atk, "Pelvis/BackLeg", [[0.0, 0.0], [0.14, -6.0], [0.30, 15.0], [0.64, 0.0]])
	_add_scale_track(atk, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.55, 0.55)], [0.14, Vector2(0.95, 0.95)], [0.30, Vector2(1.65, 1.65)], [0.46, Vector2(1.10, 1.10)], [0.64, Vector2(0.55, 0.55)]])
	lib.add_animation("attack", atk)

	# 3. HIT (0.30s crisp recoil & recovery)
	var hit := Animation.new()
	hit.length = 0.30
	hit.loop_mode = Animation.LOOP_NONE
	_add_pos_track(hit, "Pelvis", [[0.0, Vector2(224, 188)], [0.09, Vector2(242, 192)], [0.30, Vector2(224, 188)]])
	_add_rot_track(hit, "Pelvis/Torso", [[0.0, 0.0], [0.09, 16.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/Head", [[0.0, 0.0], [0.10, 14.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.09, 26.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.09, -18.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Skirt", [[0.0, 0.0], [0.12, -12.0], [0.30, 0.0]])
	lib.add_animation("hit", hit)

	# 4. ULT (1.10s dramatic high staff raise + blazing charge + downward fire cast!)
	var ult := Animation.new()
	ult.length = 1.10
	ult.loop_mode = Animation.LOOP_NONE
	_add_pos_track(ult, "Pelvis", [[0.0, Vector2(224, 188)], [0.35, Vector2(228, 180)], [0.65, Vector2(226, 178)], [0.85, Vector2(202, 188)], [1.10, Vector2(224, 188)]])
	_add_rot_track(ult, "Pelvis/Torso", [[0.0, 0.0], [0.35, 10.0], [0.65, 12.0], [0.85, -18.0], [1.10, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/Head", [[0.0, 0.0], [0.35, -12.0], [0.65, -10.0], [0.85, 10.0], [1.10, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.35, 58.0], [0.65, 64.0], [0.85, 36.0], [1.10, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.35, -54.0], [0.65, -60.0], [0.85, -72.0], [1.10, -22.0]])
	_add_rot_track(ult, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.35, -28.0], [0.65, -34.0], [0.85, -22.0], [1.10, 0.0]])
	_add_rot_track(ult, "Pelvis/Skirt", [[0.0, 0.0], [0.35, -10.0], [0.85, 14.0], [1.10, 0.0]])
	_add_scale_track(ult, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.55, 0.55)], [0.35, Vector2(1.45, 1.45)], [0.65, Vector2(1.95, 1.95)], [0.85, Vector2(2.20, 2.20)], [1.10, Vector2(0.55, 0.55)]])
	lib.add_animation("ult", ult)

	anim_player.add_animation_library("", lib)
	anim_player.animation_finished.connect(_on_anim_finished)


func _on_anim_finished(anim_name: StringName) -> void:
	if anim_name != &"idle" and anim_player != null and anim_player.has_animation("idle"):
		anim_player.play("idle", 0.12)


func play_anim(anim_name: String) -> void:
	if anim_player == null:
		return
	var target := anim_name if anim_player.has_animation(anim_name) else "idle"
	if target == "idle" and anim_player.current_animation == "idle" and anim_player.is_playing():
		return
	anim_player.play(target, 0.10)


func get_bone_count() -> int:
	return bones.size()


func get_animation_names() -> PackedStringArray:
	if anim_player == null:
		return PackedStringArray()
	return anim_player.get_animation_list()
