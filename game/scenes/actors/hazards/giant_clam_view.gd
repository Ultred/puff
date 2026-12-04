class_name GiantClamView
extends HazardView
## The giant clam: the cut clam squashed flat as its gap closes (there are no separate shells to part), darkened once
## smashed; while it closes, a dashed line leads to the pearl inside.

var clam: GiantClam:
	get:
		return item as GiantClam

var _body: ArtSprite


func _build() -> void:
	_body = add_art()


func _animate(_dt: float) -> void:
	var shells: float = look("shells_px")
	_body.pose(Vector2(1.0, (clam.gap + shells) / (clam.num("open_gap") + shells)))
	_body.modulate = Color.WHITE.darkened(look("smashed_dark")) if clam.smashed else Color.WHITE


func _draw() -> void:
	if not clam.closing or hazard.phase == Hazard.Phase.DONE:
		return
	var dash: float = look("dash_px")
	var x: float = -look("line_px")
	while x < 0.0:
		draw_line(Vector2(x, 0.0), Vector2(minf(x + dash, 0.0), 0.0), tint("line"), outline() * 1.5, true)
		x += dash * 2.0
