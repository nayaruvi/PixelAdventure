extends EnemyBase
## Ground Patrol Enemy: disciplined guard that patrols platforms and performs spear thrusts.


func _perform_attack() -> void:
	velocity.x = _facing * chase_speed * 0.9
	if _is_player_valid() and global_position.distance_to(_target_player.global_position) <= attack_range + 8.0:
		if _target_player.has_method("take_damage"):
			_target_player.take_damage(attack_damage, global_position)
