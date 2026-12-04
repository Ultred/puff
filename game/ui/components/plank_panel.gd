class_name PlankPanel
extends PanelContainer
## A painted board that holds other controls: `piece` picks the kit plank (panel or sign), `scale_token` how small
## it is drawn (art.scale, art.hud_scale, art.small_scale), `inside_nails` keeps the content between its nailed ends.

@export var piece: StringName = &"panel"
@export var scale_token: StringName = &"scale"
@export var inside_nails: bool = false


func _ready() -> void:
	add_theme_stylebox_override(&"panel", PuffTheme.plank_box(piece, scale_token, inside_nails))
