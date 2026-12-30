extends Control
class_name TouchControls
## On-screen touch controls for mobile/Android devices.
## Dispatches real InputEventAction events so all keyboard/controller InputMap actions
## (including _unhandled_input interactions like 'interact') work identically on touchscreens.

@onready var left_btn: Button = $LeftPad/LeftBtn
@onready var right_btn: Button = $LeftPad/RightBtn
@onready var jump_btn: Button = $RightPad/JumpBtn
@onready var attack_btn: Button = $RightPad/AttackBtn
@onready var knife_btn: Button = get_node_or_null("RightPad/KnifeBtn") as Button
@onready var interact_btn: Button = $RightPad/InteractBtn

var _pressed_actions: Dictionary = {}
var _interact_highlighted: bool = false


func _ready() -> void:
	visible = true
	_bind_action_button(left_btn, &"move_left")
	_bind_action_button(right_btn, &"move_right")
	_bind_action_button(jump_btn, &"jump")
	_bind_action_button(attack_btn, &"attack")
	_bind_action_button(knife_btn, &"throw_knife")
	_bind_action_button(interact_btn, &"interact")

	if GameManager != null:
		GameManager.interactable_proximity_changed.connect(_on_interactable_proximity_changed)
		GameManager.inventory_changed.connect(_on_inventory_changed)
		_on_interactable_proximity_changed(GameManager.interactable_in_range)
		_refresh_knife_button()


func set_force_visible(show_controls: bool) -> void:
	visible = show_controls


func _bind_action_button(btn: Button, action_name: StringName) -> void:
	if btn == null:
		return
	btn.focus_mode = Control.FOCUS_NONE
	btn.button_down.connect(func(): _on_btn_down(btn, action_name))
	btn.button_up.connect(func(): _on_btn_up(btn, action_name))


func _on_btn_down(btn: Button, action_name: StringName) -> void:
	if bool(_pressed_actions.get(action_name, false)):
		return
	_pressed_actions[action_name] = true
	btn.modulate = Color(1.25, 1.15, 0.65, 1.0)
	_dispatch_action(action_name, true)


func _on_btn_up(btn: Button, action_name: StringName) -> void:
	if not bool(_pressed_actions.get(action_name, false)):
		return
	_pressed_actions[action_name] = false
	if btn == interact_btn and _interact_highlighted:
		btn.modulate = Color(1.0, 0.92, 0.45, 0.95)
	else:
		btn.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_dispatch_action(action_name, false)


func _dispatch_action(action_name: StringName, is_pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = is_pressed
	Input.parse_input_event(ev)


func _on_interactable_proximity_changed(in_range: bool) -> void:
	_interact_highlighted = in_range
	if interact_btn == null:
		return
	interact_btn.visible = in_range
	if in_range:
		interact_btn.modulate = Color(1.0, 0.92, 0.45, 1.0)
	elif not bool(_pressed_actions.get(&"interact", false)):
		interact_btn.modulate = Color(1.0, 1.0, 1.0, 0.72)


func _on_inventory_changed(_inv: Dictionary) -> void:
	_refresh_knife_button()


func _refresh_knife_button() -> void:
	if knife_btn == null or GameManager == null:
		return
	knife_btn.visible = int(GameManager.inventory.get("throwing_knife", 0)) > 0
