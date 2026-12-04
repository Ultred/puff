class_name PlankPanel
extends PanelContainer
## A painted board that holds other controls; `piece` picks the plank (plank_wood, plank_red, plank_light, plank_rope).

@export var piece: StringName = &"plank_wood"


func _ready() -> void:
	theme_type_variation = PuffTheme.plank_variation(piece)
