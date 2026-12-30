extends Control
## Cinematic studio production reveal for Nayaruvi.
## Displays the HD Nayaruvi logo with an ambient aura, diagonal specular sheen,
## expanding gold accent rule, and "NAYARUVI PRESENTS" reveal before Main Menu.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"

@onready var aura_glow: TextureRect = $AuraGlow
@onready var particles: CPUParticles2D = $AmbientMotes
@onready var logo_container: Control = $CenterStage/VBox/LogoSlot
@onready var logo_rect: TextureRect = $CenterStage/VBox/LogoSlot/LogoRect
@onready var logo_flash: TextureRect = $CenterStage/VBox/LogoSlot/LogoFlash
@onready var divider_line: ColorRect = $CenterStage/VBox/DividerSlot/DividerLine
@onready var studio_label: Label = $CenterStage/VBox/StudioLabel
@onready var presents_label: Label = $CenterStage/VBox/PresentsLabel
@onready var skip_hint: Label = $SkipHint
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var splash_audio: AudioStreamPlayer = $SplashAudio

var _transitioning: bool = false
var _sequence_tween: Tween = null
var _audio_tween: Tween = null
var _pulse_time: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	_prepare_initial_state()
	await get_tree().process_frame
	if is_inside_tree() and not _transitioning:
		_start_splash_audio()
		_play_reveal_sequence()


func _prepare_initial_state() -> void:
	# Ensure crisp HD filtering even when project default is Nearest for pixel art.
	logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo_flash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	logo_container.pivot_offset = logo_container.custom_minimum_size * 0.5
	logo_container.scale = Vector2(1.26, 1.26)
	logo_rect.modulate.a = 0.0

	logo_flash.modulate = Color(1.0, 0.96, 0.85, 0.0)
	_set_sheen(-0.45)

	aura_glow.modulate.a = 0.0
	aura_glow.pivot_offset = Vector2(220.0, 220.0)
	aura_glow.scale = Vector2(0.75, 0.75)

	divider_line.pivot_offset = Vector2(90.0, 1.0)
	divider_line.scale = Vector2(0.0, 1.0)
	divider_line.modulate.a = 0.0

	studio_label.modulate.a = 0.0
	presents_label.modulate.a = 0.0
	skip_hint.modulate.a = 0.0

	fade_overlay.color = Color(0.015, 0.018, 0.03, 1.0)
	fade_overlay.visible = true

	if particles != null:
		particles.emitting = true


func _play_reveal_sequence() -> void:
	_sequence_tween = create_tween()
	_sequence_tween.set_parallel(true)

	# 1. Fade in from black (0.0s -> 0.45s)
	_sequence_tween.tween_property(fade_overlay, "color:a", 0.0, 0.45)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# 2. Ambient radial aura bloom (0.15s -> 1.4s)
	_sequence_tween.tween_property(aura_glow, "modulate:a", 0.85, 1.25)\
		.set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sequence_tween.tween_property(aura_glow, "scale", Vector2(1.05, 1.05), 1.6)\
		.set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 3. HD Logo cinematic settle & fade-in (0.25s -> 1.25s)
	_sequence_tween.tween_property(logo_rect, "modulate:a", 1.0, 0.85)\
		.set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sequence_tween.tween_property(logo_container, "scale", Vector2.ONE, 1.0)\
		.set_delay(0.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	# Subtle impact halo flash when logo settles (0.85s -> 1.45s)
	_sequence_tween.tween_property(logo_flash, "modulate:a", 0.32, 0.18)\
		.set_delay(0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sequence_tween.tween_property(logo_flash, "modulate:a", 0.0, 0.55)\
		.set_delay(1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# 4. Diagonal specular light sweep across the logo (0.95s -> 1.80s)
	_sequence_tween.tween_method(_set_sheen, -0.45, 1.45, 0.85)\
		.set_delay(0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# 5. Expanding gold accent divider below the logo (1.15s -> 1.75s)
	_sequence_tween.tween_property(divider_line, "modulate:a", 1.0, 0.35)\
		.set_delay(1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sequence_tween.tween_property(divider_line, "scale:x", 1.0, 0.6)\
		.set_delay(1.15).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	# 6. "NAYARUVI" studio title reveal (1.35s -> 2.0s)
	_sequence_tween.tween_property(studio_label, "modulate:a", 1.0, 0.65)\
		.set_delay(1.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 7. "PRESENTS" subtitle reveal (1.65s -> 2.25s)
	_sequence_tween.tween_property(presents_label, "modulate:a", 1.0, 0.6)\
		.set_delay(1.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Subtle skip hint appears (1.2s -> 1.8s)
	_sequence_tween.tween_property(skip_hint, "modulate:a", 0.38, 0.6)\
		.set_delay(1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# 8. Hold & cinematic fade out to main menu (synced with audio length)
	var track_len: float = splash_audio.stream.get_length() if (splash_audio != null and splash_audio.stream != null) else 0.0
	var exit_delay: float = maxf(3.65, track_len - 0.55) if track_len > 0.0 else 3.65
	_sequence_tween.tween_callback(_begin_exit_transition).set_delay(exit_delay)


func _process(delta: float) -> void:
	_pulse_time += delta
	if not _transitioning and aura_glow != null and aura_glow.modulate.a > 0.2:
		var breath: float = 1.03 + sin(_pulse_time * 1.8) * 0.03
		aura_glow.scale = Vector2(breath, breath)


func _set_sheen(value: float) -> void:
	if logo_rect != null and logo_rect.material is ShaderMaterial:
		(logo_rect.material as ShaderMaterial).set_shader_parameter("sheen_progress", value)


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_skip_to_menu()
	elif event is InputEventMouseButton and event.pressed:
		_skip_to_menu()
	elif event is InputEventScreenTouch and event.pressed:
		_skip_to_menu()


func _start_splash_audio() -> void:
	if splash_audio == null or splash_audio.stream == null:
		return
	splash_audio.volume_db = -45.0
	splash_audio.play()

	var track_len: float = splash_audio.stream.get_length()
	var fade_out_duration: float = 0.75
	var fade_out_delay: float = maxf(1.0, track_len - fade_out_duration) if track_len > 0.0 else 2.85

	_audio_tween = create_tween()
	_audio_tween.tween_property(splash_audio, "volume_db", 0.0, 0.50)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_audio_tween.tween_property(splash_audio, "volume_db", -60.0, fade_out_duration)\
		.set_delay(maxf(0.0, fade_out_delay - 0.50))\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _skip_to_menu() -> void:
	if _transitioning:
		return
	if _sequence_tween != null and _sequence_tween.is_valid():
		_sequence_tween.kill()
	_begin_exit_transition(0.32)


func _begin_exit_transition(duration: float = 0.65) -> void:
	if _transitioning:
		return
	_transitioning = true

	if _audio_tween != null and _audio_tween.is_valid():
		_audio_tween.kill()

	var exit_tween := create_tween()
	exit_tween.set_parallel(true)
	exit_tween.tween_property(fade_overlay, "color:a", 1.0, duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	exit_tween.tween_property(skip_hint, "modulate:a", 0.0, duration * 0.5)
	if splash_audio != null and splash_audio.playing:
		exit_tween.tween_property(splash_audio, "volume_db", -60.0, duration)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	exit_tween.chain().tween_callback(func():
		if splash_audio != null and splash_audio.playing:
			splash_audio.stop()
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	)
