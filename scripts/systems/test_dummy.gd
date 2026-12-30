extends StaticBody2D
## Training dummy for testing player melee hitbox, single-hit-per-attack, and direction flipping.

var hit_count: int = 0
@onready var visual: ColorRect = $Visual
@onready var label: Label = $HitLabel


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	hit_count += 1
	if label != null:
		label.text = "Hits: %d" % hit_count
	if visual != null:
		visual.color = Color(1.0, 0.35, 0.35, 1.0)
		var tw := create_tween()
		tw.tween_property(visual, "color", Color(0.85, 0.65, 0.25, 1.0), 0.18)
	var dir: float = signf(global_position.x - source_position.x)
	if not is_zero_approx(dir):
		var tw2 := create_tween()
		var orig_x: float = visual.position.x
		tw2.tween_property(visual, "position:x", orig_x + dir * 4.0, 0.06)
		tw2.tween_property(visual, "position:x", orig_x, 0.10)
