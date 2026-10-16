extends Control

@onready var balance_label: Label = $BalanceLabel

@onready var bell_notification: TextureButton = $BellNotification

@onready var notebook_background: TextureRect = $Background

var bell_texture: Texture2D = preload("res://assets/ui/bell.png")


const NOTEBOOK_PAGES = [
	preload("res://assets/notes/page1.png"),
	preload("res://assets/notes/page2.png"),
	preload("res://assets/notes/page3.png"),
	preload("res://assets/notes/page4.png"),
	preload("res://assets/notes/page5.png"),
	preload("res://assets/notes/page6.png"),
	preload("res://assets/notes/page7.png"),
	preload("res://assets/notes/page8.png"),
	preload("res://assets/notes/page9.png"),
	preload("res://assets/notes/page10.png")
]

var current_page: int = 0

func _ready() -> void:
	CustomerAlerts.waiting_changed.connect(_on_customer_waiting_changed)
	GameClock.time_changed.connect(_on_time_changed)
	update_balance_label()
	update_bell_appearance()
	_on_customer_waiting_changed(CustomerAlerts.customer_waiting)


func _on_customer_waiting_changed(is_waiting: bool) -> void:
	bell_notification.visible = is_waiting and CustomerAlerts.notifications_enabled()


func _on_time_changed() -> void:
	update_bell_appearance()


func update_bell_appearance() -> void:
	bell_notification.texture_normal = bell_texture
	bell_notification.texture_pressed = bell_texture
	bell_notification.texture_hover = bell_texture


func _on_bell_notification_pressed() -> void:
	SceneManager.go_to("res://store.tscn")

func _on_pause_button_pressed() -> void:
	SceneManager.go_to("res://pause.tscn")

func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")
	
func _on_shop_button_pressed() -> void:
	SceneManager.go_to("res://store.tscn")
	
func _on_habitat_button_pressed() -> void:
	SceneManager.go_to("res://habitat.tscn")

func _on_next_day_button_pressed() -> void:
	GameClock.summary_day = GameClock.get_day()
	SceneManager.go_to("res://end_of_day.tscn")

func update_balance_label() -> void:
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")
	


func show_current_page() -> void:
	notebook_background.texture = NOTEBOOK_PAGES[current_page]


func _on_right_page_pressed() -> void:
	if current_page < NOTEBOOK_PAGES.size() - 1:
		current_page += 1
		show_current_page()
	else:
		SceneManager.go_to("res://notebook.tscn")


func _on_left_page_pressed() -> void:
	if current_page > 0:
		current_page -= 1
		show_current_page()
	else:
		SceneManager.go_to("res://notebook.tscn")

func _on_pause_button_mouse_entered() -> void:
	$PauseHover.show()
func _on_pause_button_mouse_exited() -> void:
	$PauseHover.hide()
func _on_settings_button_mouse_entered() -> void:
	$SettingsHover.show()
func _on_settings_button_mouse_exited() -> void:
	$SettingsHover.hide()
func _on_shop_button_mouse_entered() -> void:
	$ShopHover.show()
func _on_shop_button_mouse_exited() -> void:
	$ShopHover.hide()
func _on_habitat_button_mouse_entered() -> void:
	$HabitatHover.show()
func _on_habitat_button_mouse_exited() -> void:
	$HabitatHover.hide()
func _on_notes_button_mouse_entered() -> void:
	$NotesHover.show()
func _on_notes_button_mouse_exited() -> void:
	$NotesHover.hide()
