class_name SafeArea
extends MarginContainer
## Keeps its children inside the phone's safe area (notch, rounded corners) plus the token edge, in design px.

@export var edge_token: StringName = &"edge"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var edge: float = UiTokens.hud(edge_token)
	var inset := Vector4.ZERO
	if OS.has_feature("mobile"):
		var screen: Vector2 = Vector2(DisplayServer.screen_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var k: float = get_viewport_rect().size.x / screen.x
		inset = Vector4(safe.position.x, safe.position.y, screen.x - safe.end.x, screen.y - safe.end.y) * k
	add_theme_constant_override(&"margin_left", int(edge + inset.x))
	add_theme_constant_override(&"margin_top", int(edge + inset.y))
	add_theme_constant_override(&"margin_right", int(edge + inset.z))
	add_theme_constant_override(&"margin_bottom", int(edge + inset.w))
