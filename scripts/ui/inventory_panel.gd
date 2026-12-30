extends Control
## Inventory panel synchronized with GameManager.inventory.

signal closed

const ITEM_LABELS: Dictionary = {
	"coin": "Gold Coin — Currency of the realm",
	"gem": "Crystal Gem — Rare cave treasure",
	"ancient_relic": "Ancient Relic — Secret temple artifact",
	"ancient_key": "Ancient Key — Opens the Mystery Box",
	"wooden_sword": "Wooden Sword — Royal Chola blade",
	"royal_sword": "Royal Chola Sword — Empowered Boss-slayer blade (+2 DMG)",
	"throwing_knife": "Throwing Knife — Straight throw (5 DMG)",
}

@onready var items_list: VBoxContainer = $Panel/VBox/Scroll/ItemsList
@onready var empty_label: Label = $Panel/VBox/EmptyLabel
@onready var close_btn: Button = $Panel/VBox/CloseBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(_on_close)
	if GameManager != null:
		GameManager.inventory_changed.connect(_on_inventory_changed)
	refresh_items()


func refresh_items() -> void:
	if items_list == null:
		return
	for child in items_list.get_children():
		child.queue_free()

	var inv: Dictionary = GameManager.inventory if GameManager != null else {}
	empty_label.visible = inv.is_empty()

	for item_id in inv.keys():
		var qty: int = int(inv[item_id])
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 11)
		var desc: String = String(ITEM_LABELS.get(item_id, str(item_id).capitalize()))
		row.text = "• %s   x%d" % [desc, qty]
		items_list.add_child(row)


func open_panel() -> void:
	refresh_items()
	visible = true
	close_btn.grab_focus()


func _on_inventory_changed(_inv: Dictionary) -> void:
	if visible:
		refresh_items()


func _on_close() -> void:
	if AudioManager != null:
		AudioManager.play_ui_back()
	visible = false
	closed.emit()
