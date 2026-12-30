extends Node
## Verifies StoryCutscene chapters 1, 2, and 3 and captures rendered screenshots.

const ARTIFACT_DIR: String = "C:/Users/MANIKANDAN/.gemini/antigravity/brain/61f6f9a1-2fbd-4b84-a27c-dc8c7d8c7cc9"
var _failures: int = 0


func _ready() -> void:
	print("=== STORY CUTSCENES TEST START ===")
	await _verify_chapter(1, "cutscene_ch1.png", "cutscene_ch1_pandya.png")
	await _verify_chapter(2, "cutscene_ch2_cave.png", "")
	await _verify_chapter(3, "", "")

	AudioManager.stop_all()
	await get_tree().process_frame
	print("=== STORY CUTSCENES TEST END (failures=%d) ===" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _capture(filename: String) -> void:
	if filename.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ARTIFACT_DIR + "/" + filename)


func _verify_chapter(ch_id: int, shot1: String, shot2: String) -> void:
	GameManager.pending_cutscene_id = ch_id
	var cs := (load("res://scenes/menus/story_cutscene.tscn") as PackedScene).instantiate() as StoryCutscene
	add_child(cs)
	await get_tree().create_timer(0.75).timeout
	cs._on_next_pressed() # Reveal full text if still typing
	await get_tree().process_frame

	_assert(cs._target_level == ch_id, "Chapter %d targets Level %d" % [ch_id, ch_id])
	_assert(not cs.body_label.text.is_empty(), "Chapter %d slide 1 has story text" % ch_id)
	await _capture(shot1)

	if ch_id == 1:
		cs._on_next_pressed() # Advance to slide 2 (Pandya ambush)
		await get_tree().create_timer(0.75).timeout
		cs._on_next_pressed()
		await get_tree().process_frame
		_assert("Pandya" in cs.body_label.text, "Chapter 1 slide 2 introduces Pandya ambush")
		await _capture(shot2)

	cs.queue_free()
	await get_tree().process_frame
