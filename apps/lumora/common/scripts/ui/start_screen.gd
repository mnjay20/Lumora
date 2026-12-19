extends Control
## Start screen UI controller with Start button and bottom Login/Register tab container.

signal settings_requested()
signal login_submitted(identifier: String, password: String)
signal register_submitted(username: String, email: String, password: String)

@onready var start_button: TextureButton = %StartJourneyButton
@onready var top_settings_button: TextureButton = %TopSettingsButton
@onready var auth_container: VBoxContainer = %AuthContainer
@onready var status_label: Label = %StatusLabel

@onready var login_form: VBoxContainer = %LoginForm
@onready var login_identity: LineEdit = %LoginIdentityInput
@onready var login_password: LineEdit = %LoginPasswordInput
@onready var login_enter: Button = %LoginEnterButton
@onready var login_tab: Button = %LoginTabButton

@onready var register_form: VBoxContainer = %RegisterForm
@onready var reg_username: LineEdit = %RegisterUsernameInput
@onready var reg_email: LineEdit = %RegisterEmailInput
@onready var reg_password: LineEdit = %RegisterPasswordInput
@onready var reg_confirm: LineEdit = %RegisterConfirmInput
@onready var terms_checkbox: CheckBox = %TermsCheckBox
@onready var register_enter: Button = %RegisterEnterButton
@onready var register_tab: Button = %RegisterTabButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	top_settings_button.pressed.connect(settings_requested.emit)
	login_tab.pressed.connect(_set_auth_tab.bind(true))
	register_tab.pressed.connect(_set_auth_tab.bind(false))
	login_enter.pressed.connect(_submit_login)
	register_enter.pressed.connect(_submit_register)

	for btn: TextureButton in [start_button, top_settings_button]:
		btn.mouse_entered.connect(func() -> void: btn.modulate = Color(1.08, 1.08, 1.08, 1.0))
		btn.mouse_exited.connect(func() -> void: btn.modulate = Color.WHITE)


func _on_start_pressed() -> void:
	start_button.visible = false
	auth_container.visible = true
	_set_auth_tab(true)


func _set_auth_tab(is_login: bool) -> void:
	login_form.visible = is_login
	register_form.visible = not is_login
	login_tab.button_pressed = is_login
	register_tab.button_pressed = not is_login
	status_label.visible = false


func _submit_login() -> void:
	var identifier: String = login_identity.text.strip_edges()
	var password: String = login_password.text
	if identifier.is_empty() or password.is_empty():
		_show_error("Please enter your username/email and password.")
		return
	status_label.visible = false
	login_submitted.emit(identifier, password)


func _submit_register() -> void:
	var username: String = reg_username.text.strip_edges()
	var email: String = reg_email.text.strip_edges()
	var password: String = reg_password.text
	var confirm: String = reg_confirm.text

	if username.is_empty() or email.is_empty() or password.is_empty():
		_show_error("Please fill in all registration fields.")
		return
	if password != confirm:
		_show_error("Passwords do not match.")
		return
	if not terms_checkbox.button_pressed:
		_show_error("You must agree to the Terms & Conditions.")
		return

	status_label.visible = false
	register_submitted.emit(username, email, password)


func _show_error(message: String) -> void:
	status_label.text = message
	status_label.visible = true
