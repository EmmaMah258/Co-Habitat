
extends RefCounted
class_name GameplayHUD


# ==================================================
# MONEY DISPLAY
# ==================================================

static func update_balance(balance_label: Label) -> void:
	if not is_instance_valid(balance_label):
		return

	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")


# ==================================================
# CLOCK DISPLAY
# ==================================================

static func update_clock(clock_label: Label) -> void:
	if not is_instance_valid(clock_label):
		return

	clock_label.text = GameClock.get_time_string()


# ==================================================
# CUSTOMER NOTIFICATION
# ==================================================

static func update_customer_bell(
	bell_notification: TextureButton,
	is_waiting: bool,
	allow_notification: bool = true
) -> void:

	if not is_instance_valid(bell_notification):
		return

	var tutorial_ready: bool = (
		is_waiting
		and CustomerAlerts.customer_at_counter
	)

	var regular_ready: bool = CustomerLine.front_ready()

	bell_notification.visible = (
		allow_notification
		and (tutorial_ready or regular_ready)
		and CustomerAlerts.notifications_enabled()
	)


static func update_bell_texture(
	bell_notification: TextureButton,
	bell_texture: Texture2D
) -> void:

	if not is_instance_valid(bell_notification):
		return

	bell_notification.texture_normal = bell_texture
	bell_notification.texture_pressed = bell_texture
	bell_notification.texture_hover = bell_texture


# ==================================================
# NAVIGATION
# ==================================================

static func navigate(scene_path: String) -> void:
	SoundPlayer.play_button()
	SceneManager.go_to(scene_path)
	
static func open_notebook() -> void:
	SoundPlayer.play_button()
	SceneManager.open_notebook()
