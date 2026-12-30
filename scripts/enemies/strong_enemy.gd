extends EnemyBase
## Strong Enemy: armored brute with high HP, knockback resistance, and heavy slam attacks.


func _perform_attack() -> void:
	velocity.x = _facing * 40.0
	if _is_player_valid() and global_position.distance_to(_target_player.global_position) <= attack_range + 10.0:
		if _target_player.has_method("take_damage"):
			_target_player.take_damage(attack_damage, global_position)
