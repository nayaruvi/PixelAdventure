extends Node2D
## Chola-era carved granite & bronze pillar oil lamp (Deepa Stambha) with
## real 2D lighting (PointLight2D), additive lantern bloom, and subtle organic flicker.

@onready var point_light: PointLight2D = get_node_or_null("PointLight2D")
@onready var lantern_bloom: Sprite2D = get_node_or_null("LanternBloom")
@onready var light_cone: Sprite2D = get_node_or_null("LightCone")
@onready var ground_pool: Sprite2D = get_node_or_null("GroundPool")

var _phase: float = 0.0
var _base_energy: float = 0.6


func _ready() -> void:
	_phase = randf() * TAU
	if point_light != null:
		_base_energy = point_light.energy


func _process(delta: float) -> void:
	_phase += delta
	var wave: float = sin(_phase * 2.8) * 0.03 + sin(_phase * 6.4) * 0.015
	if point_light != null:
		point_light.energy = _base_energy + wave
	if lantern_bloom != null:
		lantern_bloom.modulate.a = 0.28 + wave * 0.6
	if light_cone != null:
		light_cone.modulate.a = 0.10 + wave * 0.35
	if ground_pool != null:
		ground_pool.modulate.a = 0.16 + wave * 0.35
