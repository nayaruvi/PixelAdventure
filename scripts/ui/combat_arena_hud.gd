extends CanvasLayer
## Live HUD for the Milestone 3 Combat Test Arena.

@export var player_path: NodePath
@export var boss_path: NodePath

@onready var status_label: Label = $TopBar/StatusLabel
@onready var boss_bar: ProgressBar = $BossBar

var _player: PlayerController
var _boss: EnemyBase
var _spawn_pos: Vector2 = Vector2(80, 260)


func _ready() -> void:
	if GameManager != null:
		GameManager.start_new_game(1)
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
		if _player != null:
			_spawn_pos = _player.global_position
	if not boss_path.is_empty():
		_boss = get_node_or_null(boss_path) as EnemyBase
		if _boss != null and boss_bar != null:
			boss_bar.max_value = _boss.max_health
			boss_bar.value = _boss.current_health
			_boss.health_changed.connect(_on_boss_hp_changed)
			_boss.died.connect(func(_e): boss_bar.visible = false)


func _process(_delta: float) -> void:
	if status_label == null or GameManager == null:
		return
	var cp_str: String = "Active" if GameManager.has_checkpoint else "None"
	status_label.text = (
		"HP: %d/%d | Coins: %d | Gems: %d | Relics: %d | Score: %d | Checkpoint: %s   [R] Respawn"
		% [
			GameManager.current_health,
			GameManager.max_health,
			GameManager.coins,
			GameManager.gems,
			GameManager.special_items,
			GameManager.score,
			cp_str,
		]
	)


func _on_boss_hp_changed(cur: int, max_hp: int) -> void:
	if boss_bar != null:
		boss_bar.max_value = max_hp
		boss_bar.value = cur


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and _player != null:
		var target_pos: Vector2 = GameManager.checkpoint_position if (GameManager != null and GameManager.has_checkpoint) else _spawn_pos
		_player.respawn(target_pos)
