extends Node2D
## The run: steps Puff and the bubbles on a fixed clock from the held thumbs, drains events, then draws.

var _model: PuffModel
var _stream: BubbleStream
var _clock: RunClock
var _floor_y: float
var _puff_x: float
var _last_centre: Vector2
var _tile_width: float
var _surface_y: float

@onready var _input: ThumbInput = $ThumbInput
@onready var _puff: PuffPlaceholder = $Puff
@onready var _bubbles: BubbleLayer = $Bubbles
@onready var _layers: Array[Node] = [$FarReef, $NearReef]
@onready var _events: RunEvents = $RunEvents
@onready var _hud: PlaceholderHud = $Hud/Stats
@onready var _over: RestartPrompt = $Hud/Over


func _ready() -> void:
	var data: TuningData = Tuning.data
	_clock = RunClock.new(data)
	_floor_y = data.num("field.floor_y")
	_puff_x = data.num("field.puff_x")
	_tile_width = data.num("field.width")
	for layer: ReefLayer in _layers:
		layer.floor_y = _floor_y
	_surface_y = data.num("field.surface_y")
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()
	_events.setup(_puff)
	_events.ended.connect(_over.show_end)
	_over.restart.connect(_start)
	_start()


# A wide phone shows more than the design width (stretch aspect expand), so the sea is sized from what is visible.
func _fit_view() -> void:
	var visible_size: Vector2 = get_viewport().get_visible_rect().size
	($Water as ColorRect).size = visible_size
	var sea_floor := $SeaFloor as ColorRect
	sea_floor.position.y = _floor_y
	sea_floor.size = Vector2(visible_size.x, maxf(0.0, visible_size.y - _floor_y))
	($Surface as Line2D).points = PackedVector2Array(
		[Vector2(0, _surface_y), Vector2(visible_size.x, _surface_y)]
	)
	for layer: ReefLayer in _layers:
		layer.tile_width = maxf(_tile_width, visible_size.x)
		layer.queue_redraw()


func _start() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_model = PuffModel.new(Tuning.data)
	_stream = BubbleStream.new(Tuning.data, rng)
	_stream.advance(_model.distance)
	_clock.reset()
	_last_centre = _model.centre()
	_puff.clear_cues()
	_over.hide()


# The clock runs from _process (not _physics_process) so the step count and the draw blend come from one place.
func _process(delta: float) -> void:
	for _i: int in _clock.advance(delta):
		if _model.is_over:
			break
		_step()
	_events.drain(_model.drain_events())
	var blend: float = 1.0 if _model.is_over else _clock.blend()
	_show(_last_centre.lerp(_model.centre(), blend), blend)


func _step() -> void:
	_last_centre = _model.centre()
	_stream.mark_step()
	_model.floor_y = _floor_y
	_model.step(_input.swim, _input.puff, _clock.step_s)
	_stream.advance(_model.distance)
	_stream.remove(_model.gulp_bubbles(_stream.positions, _stream.radii, _clock.step_s))


func _show(centre: Vector2, blend: float) -> void:
	var scroll: float = centre.x - _puff_x
	_puff.position = Vector2(_puff_x, centre.y)
	_puff.show_puff(_model)
	_bubbles.show_stream(_stream, scroll, blend)
	for layer: ReefLayer in _layers:
		layer.scroll_to(scroll)
	_hud.show_puff(_model)
