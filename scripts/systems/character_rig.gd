extends Node2D
class_name CharacterRig2D
## 2D Skeletal Rig using Skeleton2D, Bone2D, and AnimationPlayer for smooth
## leg-stride walking, breathing idle, jumping, and full arm+sword attack swings.

signal anim_finished(anim_name: StringName)

@export var arm_rest_offset: float = 0.95

@onready var skeleton: Skeleton2D = $Skeleton2D
@onready var hip_bone: Bone2D = $Skeleton2D/HipBone
@onready var back_leg_bone: Bone2D = $Skeleton2D/HipBone/BackLegBone
@onready var front_leg_bone: Bone2D = $Skeleton2D/HipBone/FrontLegBone
@onready var back_arm_bone: Bone2D = $Skeleton2D/HipBone/BackArmBone
@onready var torso_bone: Bone2D = $Skeleton2D/HipBone/TorsoBone
@onready var head_bone: Bone2D = $Skeleton2D/HipBone/TorsoBone/HeadBone
@onready var front_arm_bone: Bone2D = $Skeleton2D/HipBone/TorsoBone/FrontArmBone

@onready var back_leg_sprite: Sprite2D = $Skeleton2D/HipBone/BackLegBone/BackLegSprite
@onready var front_leg_sprite: Sprite2D = $Skeleton2D/HipBone/FrontLegBone/FrontLegSprite
@onready var back_arm_sprite: Sprite2D = $Skeleton2D/HipBone/BackArmBone/BackArmSprite
@onready var torso_sprite: Sprite2D = $Skeleton2D/HipBone/TorsoBone/TorsoSprite
@onready var head_sprite: Sprite2D = $Skeleton2D/HipBone/TorsoBone/HeadBone/HeadSprite
@onready var front_arm_sprite: Sprite2D = $Skeleton2D/HipBone/TorsoBone/FrontArmBone/FrontArmSprite
@onready var weapon_sprite: Sprite2D = $Skeleton2D/HipBone/TorsoBone/FrontArmBone/WeaponSprite

@onready var anim_player: AnimationPlayer = $AnimationPlayer

var current_anim: StringName = &"idle"
var _base_scale: float = 0.68
var _facing_sign: float = 1.0
var _squash: Vector2 = Vector2.ONE


func _ready() -> void:
	_base_scale = absf(scale.x) if not is_zero_approx(scale.x) else 0.68
	_build_animations()
	if anim_player != null:
		anim_player.animation_finished.connect(_on_anim_player_finished)
	play_anim(&"idle")


func rebuild_animations() -> void:
	if anim_player == null:
		return
	if anim_player.has_animation_library(&""):
		anim_player.remove_animation_library(&"")
	_build_animations()
	play_anim(current_anim, true)


func load_rig_folder(folder_path: String) -> bool:
	if GameManager == null or folder_path.is_empty():
		return false
	var parts := {
		"head": head_sprite,
		"torso": torso_sprite,
		"front_arm": front_arm_sprite,
		"back_arm": back_arm_sprite,
		"front_leg": front_leg_sprite,
		"back_leg": back_leg_sprite,
	}
	var loaded_any := false
	for part_name in parts.keys():
		var sp: Sprite2D = parts[part_name]
		if sp == null:
			continue
		var tex := GameManager.load_texture_safe("%s/%s.png" % [folder_path, part_name])
		if tex != null:
			sp.texture = tex
			loaded_any = true
	return loaded_any


func set_weapon_texture(tex: Texture2D, show_weapon: bool = true) -> void:
	if weapon_sprite == null:
		return
	weapon_sprite.texture = tex
	weapon_sprite.visible = show_weapon and (tex != null)


func set_facing(dir: float) -> void:
	if is_zero_approx(dir):
		return
	_facing_sign = -1.0 if dir < 0.0 else 1.0
	_apply_rig_scale()


func set_squash_stretch(sx: float, sy: float) -> void:
	_squash = Vector2(sx, sy)
	_apply_rig_scale()


func _apply_rig_scale() -> void:
	scale = Vector2(_base_scale * _facing_sign * _squash.x, _base_scale * _squash.y)


func play_anim(anim_name: StringName, force: bool = false) -> void:
	if anim_player == null:
		return
	if anim_name == &"move":
		anim_name = &"walk"
	if not anim_player.has_animation(anim_name):
		anim_name = &"idle"
	if current_anim == anim_name and anim_player.is_playing() and not force:
		return
	current_anim = anim_name
	if anim_name != &"death" and hip_bone != null:
		hip_bone.rotation = 0.0
	anim_player.play(anim_name)


func _on_anim_player_finished(anim_name: StringName) -> void:
	anim_finished.emit(anim_name)


func _build_animations() -> void:
	if anim_player == null:
		return
	var lib := AnimationLibrary.new()

	# Helper path constants relative to AnimationPlayer's root (CharacterRig)
	var p_hip := "Skeleton2D/HipBone"
	var p_bleg := "Skeleton2D/HipBone/BackLegBone"
	var p_fleg := "Skeleton2D/HipBone/FrontLegBone"
	var p_barm := "Skeleton2D/HipBone/BackArmBone"
	var p_torso := "Skeleton2D/HipBone/TorsoBone"
	var p_head := "Skeleton2D/HipBone/TorsoBone/HeadBone"
	var p_farm := "Skeleton2D/HipBone/TorsoBone/FrontArmBone"

	# 1. IDLE (breathing, arm lowered to natural forward guard)
	var idle := Animation.new()
	idle.length = 1.2
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_track(idle, p_hip + ":position", [0.0, 0.6, 1.2], [Vector2(0, -28), Vector2(0, -29.5), Vector2(0, -28)])
	_add_track(idle, p_hip + ":rotation", [0.0, 1.2], [0.0, 0.0])
	_add_track(idle, p_torso + ":rotation", [0.0, 0.6, 1.2], [0.0, 0.03, 0.0])
	_add_track(idle, p_farm + ":rotation", [0.0, 0.6, 1.2], [0.55, 0.48, 0.55])
	_add_track(idle, p_barm + ":rotation", [0.0, 0.6, 1.2], [0.0, 0.06, 0.0])
	_add_track(idle, p_fleg + ":rotation", [0.0, 1.2], [0.0, 0.0])
	_add_track(idle, p_bleg + ":rotation", [0.0, 1.2], [0.0, 0.0])
	_add_track(idle, p_head + ":rotation", [0.0, 0.6, 1.2], [0.0, -0.03, 0.0])
	lib.add_animation(&"idle", idle)

	# 2. WALK (clear alternating leg stride + arm counter-swing)
	var walk := Animation.new()
	walk.length = 0.56
	walk.loop_mode = Animation.LOOP_LINEAR
	_add_track(walk, p_hip + ":position", [0.0, 0.14, 0.28, 0.42, 0.56], [Vector2(0, -28), Vector2(0, -31), Vector2(0, -28), Vector2(0, -31), Vector2(0, -28)])
	_add_track(walk, p_hip + ":rotation", [0.0, 0.56], [0.0, 0.0])
	_add_track(walk, p_fleg + ":rotation", [0.0, 0.14, 0.28, 0.42, 0.56], [0.58, 0.0, -0.58, 0.0, 0.58])
	_add_track(walk, p_bleg + ":rotation", [0.0, 0.14, 0.28, 0.42, 0.56], [-0.58, 0.0, 0.58, 0.0, -0.58])
	_add_track(walk, p_farm + ":rotation", [0.0, 0.14, 0.28, 0.42, 0.56], [0.35, 0.55, 0.72, 0.55, 0.35])
	_add_track(walk, p_barm + ":rotation", [0.0, 0.14, 0.28, 0.42, 0.56], [0.32, 0.0, -0.32, 0.0, 0.32])
	_add_track(walk, p_torso + ":rotation", [0.0, 0.28, 0.56], [0.08, 0.12, 0.08])
	_add_track(walk, p_head + ":rotation", [0.0, 0.56], [-0.05, -0.05])
	lib.add_animation(&"walk", walk)

	# 3. RUN (faster, wider leg stride + forward lean)
	var run := Animation.new()
	run.length = 0.38
	run.loop_mode = Animation.LOOP_LINEAR
	_add_track(run, p_hip + ":position", [0.0, 0.095, 0.19, 0.285, 0.38], [Vector2(0, -27), Vector2(0, -32), Vector2(0, -27), Vector2(0, -32), Vector2(0, -27)])
	_add_track(run, p_hip + ":rotation", [0.0, 0.38], [0.0, 0.0])
	_add_track(run, p_fleg + ":rotation", [0.0, 0.095, 0.19, 0.285, 0.38], [0.85, 0.0, -0.85, 0.0, 0.85])
	_add_track(run, p_bleg + ":rotation", [0.0, 0.095, 0.19, 0.285, 0.38], [-0.85, 0.0, 0.85, 0.0, -0.85])
	_add_track(run, p_farm + ":rotation", [0.0, 0.095, 0.19, 0.285, 0.38], [0.25, 0.55, 0.82, 0.55, 0.25])
	_add_track(run, p_barm + ":rotation", [0.0, 0.095, 0.19, 0.285, 0.38], [0.5, 0.0, -0.5, 0.0, 0.5])
	_add_track(run, p_torso + ":rotation", [0.0, 0.19, 0.38], [0.18, 0.22, 0.18])
	_add_track(run, p_head + ":rotation", [0.0, 0.38], [-0.12, -0.12])
	lib.add_animation(&"run", run)

	# 4. JUMP
	var jmp := Animation.new()
	jmp.length = 0.25
	jmp.loop_mode = Animation.LOOP_NONE
	_add_track(jmp, p_hip + ":position", [0.0, 0.25], [Vector2(0, -28), Vector2(0, -30)])
	_add_track(jmp, p_hip + ":rotation", [0.0, 0.25], [0.0, 0.0])
	_add_track(jmp, p_fleg + ":rotation", [0.0, 0.25], [0.45, 0.55])
	_add_track(jmp, p_bleg + ":rotation", [0.0, 0.25], [-0.35, -0.45])
	_add_track(jmp, p_farm + ":rotation", [0.0, 0.25], [0.35, 0.25])
	_add_track(jmp, p_torso + ":rotation", [0.0, 0.25], [-0.08, -0.1])
	lib.add_animation(&"jump", jmp)

	# 5. DOUBLE JUMP (upright high-jump boost, no upside-down flip)
	var dj := Animation.new()
	dj.length = 0.28
	dj.loop_mode = Animation.LOOP_NONE
	_add_track(dj, p_hip + ":rotation", [0.0, 0.28], [0.0, 0.0])
	_add_track(dj, p_hip + ":position", [0.0, 0.14, 0.28], [Vector2(0, -28), Vector2(0, -32), Vector2(0, -29)])
	_add_track(dj, p_fleg + ":rotation", [0.0, 0.14, 0.28], [0.65, 0.85, 0.45])
	_add_track(dj, p_bleg + ":rotation", [0.0, 0.14, 0.28], [-0.55, -0.7, -0.35])
	_add_track(dj, p_farm + ":rotation", [0.0, 0.14, 0.28], [0.45, 0.1, 0.4])
	_add_track(dj, p_torso + ":rotation", [0.0, 0.28], [-0.05, 0.0])
	lib.add_animation(&"double_jump", dj)

	# 6. FALL
	var fall := Animation.new()
	fall.length = 0.3
	fall.loop_mode = Animation.LOOP_LINEAR
	_add_track(fall, p_hip + ":rotation", [0.0, 0.3], [0.0, 0.0])
	_add_track(fall, p_fleg + ":rotation", [0.0, 0.15, 0.3], [0.25, 0.35, 0.25])
	_add_track(fall, p_bleg + ":rotation", [0.0, 0.15, 0.3], [-0.25, -0.15, -0.25])
	_add_track(fall, p_farm + ":rotation", [0.0, 0.15, 0.3], [0.3, 0.22, 0.3])
	_add_track(fall, p_torso + ":rotation", [0.0, 0.3], [0.08, 0.08])
	lib.add_animation(&"fall", fall)

	# 7. LAND (deep kneeling impact absorption -> smooth rise)
	var land := Animation.new()
	land.length = 0.24
	land.loop_mode = Animation.LOOP_NONE
	_add_track(land, p_hip + ":position", [0.0, 0.09, 0.24], [Vector2(0, -24), Vector2(0, -17), Vector2(0, -28)])
	_add_track(land, p_hip + ":rotation", [0.0, 0.24], [0.0, 0.0])
	_add_track(land, p_torso + ":rotation", [0.0, 0.09, 0.24], [0.24, 0.32, 0.0])
	_add_track(land, p_head + ":rotation", [0.0, 0.09, 0.24], [-0.14, -0.18, 0.0])
	_add_track(land, p_fleg + ":rotation", [0.0, 0.09, 0.24], [0.58, 0.78, 0.0])
	_add_track(land, p_bleg + ":rotation", [0.0, 0.09, 0.24], [-0.52, -0.72, 0.0])
	_add_track(land, p_farm + ":rotation", [0.0, 0.09, 0.24], [0.75, 0.9, 0.55])
	_add_track(land, p_barm + ":rotation", [0.0, 0.09, 0.24], [-0.35, -0.45, 0.0])
	lib.add_animation(&"land", land)

	# 8. ATTACK (overhead wind-up -> strong forward sword slash -> natural guard)
	var atk := Animation.new()
	atk.length = 0.28
	atk.loop_mode = Animation.LOOP_NONE
	_add_track(atk, p_hip + ":rotation", [0.0, 0.28], [0.0, 0.0])
	_add_track(atk, p_farm + ":rotation", [0.0, 0.07, 0.16, 0.28], [-0.55, -0.75, 1.05, 0.55])
	_add_track(atk, p_barm + ":rotation", [0.0, 0.07, 0.16, 0.28], [0.4, 0.5, -0.4, 0.0])
	_add_track(atk, p_torso + ":rotation", [0.0, 0.07, 0.16, 0.28], [-0.12, -0.16, 0.22, 0.0])
	_add_track(atk, p_head + ":rotation", [0.0, 0.16, 0.28], [0.06, -0.1, 0.0])
	_add_track(atk, p_fleg + ":rotation", [0.0, 0.16, 0.28], [0.15, 0.45, 0.0])
	_add_track(atk, p_bleg + ":rotation", [0.0, 0.16, 0.28], [-0.15, -0.45, 0.0])
	_add_track(atk, p_hip + ":position", [0.0, 0.16, 0.28], [Vector2(0, -28), Vector2(3, -26), Vector2(0, -28)])
	lib.add_animation(&"attack", atk)

	# 9. CAST (alias for attack)
	lib.add_animation(&"cast", atk.duplicate())

	# 10. HURT
	var hurt := Animation.new()
	hurt.length = 0.22
	hurt.loop_mode = Animation.LOOP_NONE
	_add_track(hurt, p_torso + ":rotation", [0.0, 0.1, 0.22], [-0.25, -0.32, 0.0])
	_add_track(hurt, p_head + ":rotation", [0.0, 0.1, 0.22], [-0.2, -0.25, 0.0])
	_add_track(hurt, p_farm + ":rotation", [0.0, 0.22], [-0.8, 0.0])
	lib.add_animation(&"hurt", hurt)

	# 11. DEATH
	var death := Animation.new()
	death.length = 0.45
	death.loop_mode = Animation.LOOP_NONE
	_add_track(death, p_hip + ":rotation", [0.0, 0.25, 0.45], [0.0, -1.2, -1.55])
	_add_track(death, p_hip + ":position", [0.0, 0.45], [Vector2(0, -28), Vector2(-10, -8)])
	_add_track(death, p_farm + ":rotation", [0.0, 0.45], [0.0, 0.8])
	_add_track(death, p_fleg + ":rotation", [0.0, 0.45], [0.0, 0.3])
	lib.add_animation(&"death", death)

	anim_player.add_animation_library(&"", lib)


func _add_track(anim: Animation, node_path: String, times: Array, values: Array) -> void:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(node_path))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	for i in range(times.size()):
		anim.track_insert_key(idx, float(times[i]), values[i])
