class_name HeroSkeleton2D
extends Node2D

## Hybrid 2D skeletal rig (Skeleton2D + Bone2D + AnimationPlayer) for all heroines.
## - 'rin': true 10-bone separated-parts cut-out rig with Flame Staff.
## - 'kolobok': bouncy squash-and-stretch 3-bone round rig.
## - All other heroines: seamless 4-bone Skeleton2D + subdivided Polygon2D skinned mesh
##   (ZERO seam cuts, ZERO duplicate limbs, smooth 60 FPS motion + attack pose swap!).

var hero_slug: String = "rin"
var rig_type: String = "mesh"
var skeleton: Skeleton2D
var anim_player: AnimationPlayer
var bones: Dictionary = {}
var _flame_sprite: Sprite2D
var _mesh_poly: Polygon2D
var _idle_tex: Texture2D
var _atk_tex: Texture2D
var _pelvis_rest: Vector2 = Vector2(224.0, 188.0)
var _has_staff: bool = false
var show_bones: bool = false


static func has_rig(slug: String) -> bool:
	return FileAccess.file_exists("res://assets/sprites/sprite_%s_battle_idle_00.png" % slug)


func setup(slug: String = "rin") -> void:
	hero_slug = slug
	for c in get_children():
		c.queue_free()
	bones.clear()
	_flame_sprite = null
	_mesh_poly = null
	_has_staff = false

	_idle_tex = load("res://assets/sprites/sprite_%s_battle_idle_00.png" % slug) as Texture2D
	_atk_tex = load("res://assets/sprites/sprite_%s_battle_attack_03.png" % slug) as Texture2D
	if _atk_tex == null:
		_atk_tex = _idle_tex

	if slug == "kolobok" and FileAccess.file_exists("res://assets/skeleton/kolobok/rig_meta.json"):
		rig_type = "round"
		_build_round_skeleton(_load_meta("kolobok"))
		_build_round_animations()
	elif slug == "rin" and FileAccess.file_exists("res://assets/skeleton/rin/head.png"):
		rig_type = "cutout"
		_build_rin_skeleton()
		_build_cutout_animations()
	else:
		rig_type = "mesh"
		_build_skinned_mesh_skeleton()
		_build_mesh_animations()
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
	elif rig_type == "mesh":
		links = [["Root", "Legs"], ["Legs", "Torso"], ["Torso", "Head"]]
	else:
		links = [
			["Pelvis", "BackLeg"], ["Pelvis", "FrontLeg"], ["Pelvis", "Skirt"],
			["Pelvis", "Torso"], ["Torso", "Head"], ["Torso", "FrontArm"],
			["Torso", "BackArm"], ["BackArm", "Staff"], ["Staff", "StaffTip"]
		]
	var inv := global_transform.affine_inverse()
	for pair in links:
		if bones.has(pair[0]) and bones.has(pair[1]):
			var p0: Vector2 = inv * (bones[pair[0]] as Bone2D).global_position
			var p1: Vector2 = inv * (bones[pair[1]] as Bone2D).global_position
			draw_line(p0, p1, Color(0.25, 0.95, 1.0, 0.92), 3.0, true)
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
	return load("res://assets/skeleton/%s/%s.png" % [hero_slug, part_name]) as Texture2D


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


# ============================================================================
# 1. SEAMLESS POLYGON2D + SKELETON2D SKINNED MESH (ZERO CUTS / ZERO EXTRA LIMBS)
# ============================================================================
func _build_skinned_mesh_skeleton() -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)

	# 4-bone spine rooted cleanly at feet (224, 408)
	var root := _make_bone("Root", skeleton, Vector2(224.0, 408.0), 0.0, 80.0)
	var legs := _make_bone("Legs", root, Vector2(0.0, -82.0), 0.0, 96.0)
	var torso := _make_bone("Torso", legs, Vector2(0.0, -96.0), 0.0, 96.0)
	_make_bone("Head", torso, Vector2(0.0, -96.0), 0.0, 80.0)

	# Subdivided 6x10 grid mesh (7x11 = 77 vertices) across 448x448 canvas
	var cols := 6
	var rows := 10
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var w_root := PackedFloat32Array()
	var w_legs := PackedFloat32Array()
	var w_torso := PackedFloat32Array()
	var w_head := PackedFloat32Array()

	for r in rows + 1:
		var fy := float(r) / float(rows)
		var y := fy * 448.0
		# Smooth vertical skinning weights (feet anchored to Root, upper body bends smoothly!)
		var wr := clampf((y - 340.0) / 70.0, 0.0, 1.0)
		var wl := clampf(1.0 - absf(y - 305.0) / 85.0, 0.0, 1.0) * (1.0 - wr * 0.7)
		var wt := clampf(1.0 - absf(y - 210.0) / 95.0, 0.0, 1.0)
		var wh := clampf((165.0 - y) / 85.0, 0.0, 1.0)
		var s := wr + wl + wt + wh
		if s <= 0.001:
			wt = 1.0; s = 1.0
		wr /= s; wl /= s; wt /= s; wh /= s
		for c in cols + 1:
			var x := (float(c) / float(cols)) * 448.0
			verts.append(Vector2(x, y))
			uvs.append(Vector2(x, y))
			w_root.append(wr)
			w_legs.append(wl)
			w_torso.append(wt)
			w_head.append(wh)

	var polys: Array = []
	for r in rows:
		for c in cols:
			var i0 := r * (cols + 1) + c
			var i1 := i0 + 1
			var i2 := i0 + (cols + 1)
			var i3 := i2 + 1
			polys.append(PackedInt32Array([i0, i1, i3]))
			polys.append(PackedInt32Array([i0, i3, i2]))

	_mesh_poly = Polygon2D.new()
	_mesh_poly.name = "SkinnedBody"
	_mesh_poly.texture = _idle_tex
	_mesh_poly.polygon = verts
	_mesh_poly.uv = uvs
	_mesh_poly.polygons = polys
	_mesh_poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_mesh_poly)
	_mesh_poly.skeleton = _mesh_poly.get_path_to(skeleton)
	_mesh_poly.add_bone(NodePath("Root"), w_root)
	_mesh_poly.add_bone(NodePath("Root/Legs"), w_legs)
	_mesh_poly.add_bone(NodePath("Root/Legs/Torso"), w_torso)
	_mesh_poly.add_bone(NodePath("Root/Legs/Torso/Head"), w_head)


func _build_mesh_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var lib := AnimationLibrary.new()

	# 1. IDLE (1.6s lively JRPG breathing, hip sway, upper-body bounce, feet planted!)
	var idle := Animation.new()
	idle.length = 1.6
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_rot_track(idle, "Root/Legs", [[0.0, 0.0], [0.4, 3.8], [0.8, 0.0], [1.2, -3.5], [1.6, 0.0]])
	_add_pos_track(idle, "Root/Legs", [[0.0, Vector2(0, -82)], [0.4, Vector2(-3, -76)], [0.8, Vector2(0, -84)], [1.2, Vector2(3, -77)], [1.6, Vector2(0, -82)]])
	_add_rot_track(idle, "Root/Legs/Torso", [[0.0, 0.0], [0.4, -6.5], [0.8, 1.0], [1.2, 5.5], [1.6, 0.0]])
	_add_scale_track(idle, "Root/Legs/Torso", [[0.0, Vector2(1.0, 1.0)], [0.4, Vector2(1.03, 0.96)], [0.8, Vector2(0.98, 1.03)], [1.2, Vector2(1.02, 0.97)], [1.6, Vector2(1.0, 1.0)]])
	_add_rot_track(idle, "Root/Legs/Torso/Head", [[0.0, 0.0], [0.45, 5.5], [0.9, -1.5], [1.3, -4.5], [1.6, 0.0]])
	lib.add_animation("idle", idle)

	# 2. WALK (0.54s energetic running bounce!)
	var walk := Animation.new()
	walk.length = 0.54
	walk.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(walk, "Root", [[0.0, Vector2(224, 408)], [0.13, Vector2(220, 394)], [0.27, Vector2(224, 410)], [0.40, Vector2(228, 394)], [0.54, Vector2(224, 408)]])
	_add_rot_track(walk, "Root/Legs", [[0.0, -4.0], [0.13, -9.0], [0.27, -2.0], [0.40, -9.0], [0.54, -4.0]])
	_add_rot_track(walk, "Root/Legs/Torso", [[0.0, -5.0], [0.13, -8.0], [0.27, -3.0], [0.40, -8.0], [0.54, -5.0]])
	_add_rot_track(walk, "Root/Legs/Torso/Head", [[0.0, 4.0], [0.13, 8.0], [0.27, 2.0], [0.40, 8.0], [0.54, 4.0]])
	lib.add_animation("walk", walk)

	# 3. ATTACK (0.58s dramatic coil back -> explosive forward lunge -> recovery)
	var atk := Animation.new()
	atk.length = 0.58
	atk.loop_mode = Animation.LOOP_NONE
	_add_pos_track(atk, "Root", [[0.0, Vector2(224, 408)], [0.12, Vector2(246, 412)], [0.26, Vector2(188, 396)], [0.44, Vector2(204, 406)], [0.58, Vector2(224, 408)]])
	_add_rot_track(atk, "Root/Legs", [[0.0, 0.0], [0.12, 10.0], [0.26, -12.0], [0.44, -6.0], [0.58, 0.0]])
	_add_rot_track(atk, "Root/Legs/Torso", [[0.0, 0.0], [0.12, 12.0], [0.26, -16.0], [0.44, -8.0], [0.58, 0.0]])
	_add_scale_track(atk, "Root/Legs/Torso", [[0.0, Vector2(1.0, 1.0)], [0.12, Vector2(1.08, 0.92)], [0.26, Vector2(0.95, 1.08)], [0.58, Vector2(1.0, 1.0)]])
	_add_rot_track(atk, "Root/Legs/Torso/Head", [[0.0, 0.0], [0.12, -8.0], [0.26, 10.0], [0.58, 0.0]])
	lib.add_animation("attack", atk)

	# 4. HIT (0.30s sharp recoil)
	var hit := Animation.new()
	hit.length = 0.30
	hit.loop_mode = Animation.LOOP_NONE
	_add_pos_track(hit, "Root", [[0.0, Vector2(224, 408)], [0.09, Vector2(252, 410)], [0.30, Vector2(224, 408)]])
	_add_rot_track(hit, "Root/Legs/Torso", [[0.0, 0.0], [0.09, 16.0], [0.30, 0.0]])
	_add_rot_track(hit, "Root/Legs/Torso/Head", [[0.0, 0.0], [0.10, 14.0], [0.30, 0.0]])
	lib.add_animation("hit", hit)

	# 5. ULT (1.05s leap charge + powerful strike!)
	var ult := Animation.new()
	ult.length = 1.05
	ult.loop_mode = Animation.LOOP_NONE
	_add_pos_track(ult, "Root", [[0.0, Vector2(224, 408)], [0.32, Vector2(232, 376)], [0.62, Vector2(226, 370)], [0.82, Vector2(182, 402)], [1.05, Vector2(224, 408)]])
	_add_rot_track(ult, "Root/Legs", [[0.0, 0.0], [0.32, 8.0], [0.82, -14.0], [1.05, 0.0]])
	_add_rot_track(ult, "Root/Legs/Torso", [[0.0, 0.0], [0.32, 12.0], [0.62, 14.0], [0.82, -18.0], [1.05, 0.0]])
	_add_scale_track(ult, "Root/Legs/Torso", [[0.0, Vector2(1.0, 1.0)], [0.45, Vector2(1.08, 1.08)], [0.82, Vector2(1.12, 0.94)], [1.05, Vector2(1.0, 1.0)]])
	lib.add_animation("ult", ult)

	anim_player.add_animation_library("", lib)
	anim_player.animation_finished.connect(_on_anim_finished)


# ============================================================================
# 2. RIN 10-BONE SEPARATED-PARTS CUT-OUT RIG
# ============================================================================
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


func _build_cutout_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var p0 := _pelvis_rest
	var lib := AnimationLibrary.new()

	var idle := Animation.new()
	idle.length = 1.6
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(idle, "Pelvis", [[0.0, p0], [0.4, p0 + Vector2(-4, 7)], [0.8, p0 + Vector2(0, -2)], [1.2, p0 + Vector2(4, 6)], [1.6, p0]])
	_add_rot_track(idle, "Pelvis/Torso", [[0.0, 0.0], [0.4, 5.5], [0.8, 0.5], [1.2, -4.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/Head", [[0.0, 0.0], [0.45, -8.0], [0.85, 2.0], [1.25, 6.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Skirt", [[0.0, 0.0], [0.45, -7.0], [0.85, 2.0], [1.25, 6.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.4, -12.0], [0.8, 2.5], [1.2, 10.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.4, 14.0], [0.8, -2.5], [1.2, -10.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/FrontLeg", [[0.0, 0.0], [0.4, -5.0], [0.8, 0.5], [1.2, 4.0], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/BackLeg", [[0.0, 0.0], [0.4, 5.5], [0.8, -0.5], [1.2, -4.5], [1.6, 0.0]])
	_add_rot_track(idle, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.4, -31.0], [0.8, -19.0], [1.2, -14.0], [1.6, -22.0]])
	_add_scale_track(idle, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.58, 0.58)], [0.4, Vector2(0.92, 0.92)], [0.8, Vector2(0.54, 0.54)], [1.2, Vector2(0.86, 0.86)], [1.6, Vector2(0.58, 0.58)]])
	lib.add_animation("idle", idle)

	var walk := Animation.new()
	walk.length = 0.56
	walk.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(walk, "Pelvis", [[0.0, p0], [0.14, p0 + Vector2(-4, -9)], [0.28, p0 + Vector2(0, 3)], [0.42, p0 + Vector2(4, -9)], [0.56, p0]])
	_add_rot_track(walk, "Pelvis/Torso", [[0.0, -6.0], [0.14, -10.0], [0.28, -4.0], [0.42, -10.0], [0.56, -6.0]])
	_add_rot_track(walk, "Pelvis/Torso/Head", [[0.0, 4.0], [0.14, 8.0], [0.28, 2.0], [0.42, 8.0], [0.56, 4.0]])
	_add_rot_track(walk, "Pelvis/Skirt", [[0.0, 0.0], [0.14, 9.0], [0.28, -2.0], [0.42, -9.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/FrontLeg", [[0.0, 0.0], [0.14, -18.0], [0.28, 0.0], [0.42, 16.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/BackLeg", [[0.0, 0.0], [0.14, 18.0], [0.28, 0.0], [0.42, -16.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.14, 20.0], [0.28, 0.0], [0.42, -18.0], [0.56, 0.0]])
	_add_rot_track(walk, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.14, -16.0], [0.28, 0.0], [0.42, 20.0], [0.56, 0.0]])
	lib.add_animation("walk", walk)

	var atk := Animation.new()
	atk.length = 0.58
	atk.loop_mode = Animation.LOOP_NONE
	_add_pos_track(atk, "Pelvis", [[0.0, p0], [0.13, p0 + Vector2(18, 8)], [0.28, p0 + Vector2(-32, -6)], [0.44, p0 + Vector2(-16, -2)], [0.58, p0]])
	_add_rot_track(atk, "Pelvis/Torso", [[0.0, 0.0], [0.13, 15.0], [0.28, -20.0], [0.44, -12.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/Head", [[0.0, 0.0], [0.13, -10.0], [0.28, 14.0], [0.44, 6.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Skirt", [[0.0, 0.0], [0.13, -12.0], [0.30, 15.0], [0.46, 6.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.13, 22.0], [0.28, -36.0], [0.44, -20.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.13, -24.0], [0.28, 54.0], [0.44, 34.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/FrontLeg", [[0.0, 0.0], [0.13, 10.0], [0.28, -14.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/BackLeg", [[0.0, 0.0], [0.13, -8.0], [0.28, 16.0], [0.58, 0.0]])
	_add_rot_track(atk, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.13, 14.0], [0.28, -70.0], [0.44, -50.0], [0.58, -22.0]])
	_add_scale_track(atk, "Pelvis/Torso/BackArm/Staff/StaffTip/Spr_flame_fx", [[0.0, Vector2(0.60, 0.60)], [0.13, Vector2(1.15, 1.15)], [0.28, Vector2(1.95, 1.95)], [0.44, Vector2(1.25, 1.25)], [0.58, Vector2(0.60, 0.60)]])
	lib.add_animation("attack", atk)

	var hit := Animation.new()
	hit.length = 0.30
	hit.loop_mode = Animation.LOOP_NONE
	_add_pos_track(hit, "Pelvis", [[0.0, p0], [0.09, p0 + Vector2(24, 6)], [0.30, p0]])
	_add_rot_track(hit, "Pelvis/Torso", [[0.0, 0.0], [0.09, 18.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/Head", [[0.0, 0.0], [0.10, 16.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.09, 28.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.09, -22.0], [0.30, 0.0]])
	_add_rot_track(hit, "Pelvis/Skirt", [[0.0, 0.0], [0.12, -14.0], [0.30, 0.0]])
	lib.add_animation("hit", hit)

	var ult := Animation.new()
	ult.length = 1.05
	ult.loop_mode = Animation.LOOP_NONE
	_add_pos_track(ult, "Pelvis", [[0.0, p0], [0.32, p0 + Vector2(8, -20)], [0.62, p0 + Vector2(4, -24)], [0.82, p0 + Vector2(-30, 4)], [1.05, p0]])
	_add_rot_track(ult, "Pelvis/Torso", [[0.0, 0.0], [0.32, 14.0], [0.62, 16.0], [0.82, -22.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/Head", [[0.0, 0.0], [0.32, -14.0], [0.62, -12.0], [0.82, 14.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/BackArm", [[0.0, 0.0], [0.32, 62.0], [0.62, 68.0], [0.82, 42.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/FrontArm", [[0.0, 0.0], [0.32, -32.0], [0.62, -38.0], [0.82, -28.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Skirt", [[0.0, 0.0], [0.32, -12.0], [0.82, 16.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/FrontLeg", [[0.0, 0.0], [0.32, 12.0], [0.82, -14.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/BackLeg", [[0.0, 0.0], [0.32, -10.0], [0.82, 16.0], [1.05, 0.0]])
	_add_rot_track(ult, "Pelvis/Torso/BackArm/Staff", [[0.0, -22.0], [0.32, -58.0], [0.62, -64.0], [0.82, -78.0], [1.05, -22.0]])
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
	if _mesh_poly != null and _idle_tex != null:
		_mesh_poly.texture = _idle_tex
	if anim_name != &"idle" and anim_name != &"walk" and anim_player != null and anim_player.has_animation("idle"):
		anim_player.play("idle", 0.12)


func play_anim(anim_name: String) -> void:
	if anim_player == null:
		return
	var target := anim_name if anim_player.has_animation(anim_name) else "idle"
	if _mesh_poly != null:
		if target == "attack" or target == "ult":
			_mesh_poly.texture = _atk_tex
		elif target == "idle" or target == "walk":
			_mesh_poly.texture = _idle_tex
	if (target == "idle" or target == "walk") and anim_player.current_animation == target and anim_player.is_playing():
		return
	anim_player.play(target, 0.10)


func get_bone_count() -> int:
	return bones.size()


func get_animation_names() -> PackedStringArray:
	if anim_player == null:
		return PackedStringArray()
	return anim_player.get_animation_list()
