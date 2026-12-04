extends Node2D
## The run: steps the RunState on a fixed clock from the held thumbs, drains its events into cues, then draws.

var _world: RunState
var _clock: RunClock
var _puff_x: float
var _last_centre: Vector2
var _tile_width: float
var _surface_y: float
var _charge_full: float

@onready var _input: ThumbInput = $ThumbInput
@onready var _puff: PuffRig = $Puff
@onready var _bubbles: BubbleLayer = $Bubbles
@onready var _seabed: SeabedLayer = $Seabed
@onready var _hazards: ActorLayer = $Hazards
@onready var _pickups: ActorLayer = $Pickups
@onready var _ring: WarnRing = $WarnRing
@onready var _layers: Array[Node] = [$FarReef, $NearReef]
@onready var _events: RunEvents = $RunEvents
@onready var _fx: FxSpawner = $Fx
@onready var _hud: Hud = $Hud
@onready var _over: TapPrompt = $Prompts/Over
@onready var _paused: TapPrompt = $Prompts/Paused


func _ready() -> void:
	var data: TuningData = Tuning.data
	_clock = RunClock.new(data)
	_puff_x = data.num("field.puff_x")
	_tile_width = data.num("field.width")
	_surface_y = data.num("field.surface_y")
	_charge_full = data.num("puff.mega.charge_full")
	for layer: ReefLayer in _layers:
		layer.floor_y = data.num("field.floor_y")
	_fx.setup(_puff, $FxBack as Node2D)
	_hazards.setup(HazardViews.classes(), "views.hazards", _fx)
	_pickups.setup(PickupViews.classes(), "views.pickups", _fx)
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()
	_events.setup(_puff)
	_events.ended.connect(_end)
	_events.status_popped.connect(_pop_status)
	_events.happened.connect(_fx.on_event)
	_hud.pause_pressed.connect(_pause)
	_hud.low_o2_changed.connect(_ring.set_active)
	_over.tapped.connect(_start)
	_paused.tapped.connect(_resume)
	_start()


# A wide phone shows more than the design width (stretch aspect expand), so the sea is sized from what is visible.
func _fit_view() -> void:
	var visible_size: Vector2 = get_viewport().get_visible_rect().size
	($Water as ColorRect).size = visible_size
	($Surface as Line2D).points = PackedVector2Array(
		[Vector2(0, _surface_y), Vector2(visible_size.x, _surface_y)]
	)
	for layer: ReefLayer in _layers:
		layer.tile_width = maxf(_tile_width, visible_size.x)
		layer.queue_redraw()


func _start() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_world = RunState.new(Tuning.data, rng.randi())
	_clock.reset()
	_last_centre = _world.model.centre()
	_puff.start(_world.model)
	_hazards.clear()
	_pickups.clear()
	_fx.clear()
	_over.hide()


# The clock runs from _process (not _physics_process) so the step count and the draw blend come from one place.
func _process(delta: float) -> void:
	for _i: int in _clock.advance(delta):
		if _world.is_over():
			break
		_last_centre = _world.model.centre()
		_world.step(_input.swim, _input.puff, _clock.step_s)
	_events.drain(_world.drain_events())
	var blend: float = 1.0 if _world.is_over() else _clock.blend()
	_show(_last_centre.lerp(_world.model.centre(), blend), blend, delta)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_pause()


func _show(centre: Vector2, blend: float, delta: float) -> void:
	var model: PuffModel = _world.model
	var scroll: float = centre.x - _puff_x
	_puff.position = Vector2(_puff_x, centre.y)
	_puff.show_puff(model, _input.swim, delta)
	_bubbles.show_stream(_world.stream, scroll, blend)
	_seabed.show_floor(_world.field.seabed, scroll)
	_hazards.show_items(_world.field.hazards, scroll)
	_pickups.show_items(_world.pickups.pickups, scroll)
	_fx.show_at(scroll, delta)
	for layer: ReefLayer in _layers:
		layer.scroll_to(scroll)
	_ring.place(_puff.position, model.size.radius)
	var mega: float = model.mega.share() if model.mega.is_active() else model.mega.charge / _charge_full
	_hud.show_state({
		"o2": model.oxygen.level / model.oxygen.capacity,
		"mega": mega,
		"flow": model.flow.level,
		"fever": model.flow.is_fever(),
		"score": _world.score.value(model.distance),
		"distance": _world.score.metres(model.distance),
		"pearls": _world.stats.count(RunStats.PEARLS),
	})


func _pop_status(key: String) -> void:
	# The shown radius includes Mega's growth, so the word clears Puff at every size.
	_hud.pop_status(key, _puff.position, _puff.motion.r)


func _end(cause: StringName) -> void:
	var stats: RunStats = _world.stats
	var summary: String = Tuning.data.text("strings.over.summary") % [
		UiFormat.whole(_world.score.value(_world.model.distance)), UiFormat.whole(stats.distance_m),
		stats.count(RunStats.PEARLS), stats.count(RunStats.BONKS), stats.count(RunStats.DODGES),
		stats.count(RunStats.ESCAPES), stats.count(RunStats.MEGAS),
	]
	_over.open(Tuning.data.text("strings.over." + cause) + "\n" + summary)


func _pause() -> void:
	if _world.is_over() or get_tree().paused:
		return
	get_tree().paused = true
	_paused.open(Tuning.data.text("strings.pause.line"))


func _resume() -> void:
	get_tree().paused = false
