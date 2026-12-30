extends Area2D
## Dark energy projectile fired by the BossEnemy during Phase 2.

@export var speed: float = 165.0
@export var damage: int = 1
@export var lifetime: float = 3.0

var direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("boss_projectiles")
	body_entered.connect(_on_body_entered)
	var timer := get_tree().create_timer(lifetime)
	timer.timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, global_position)
		queue_free()
	elif body is StaticBody2D or body is TileMapLayer:
		queue_free()
