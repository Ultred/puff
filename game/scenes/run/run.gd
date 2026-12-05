extends Node2D
## The run: steps the RunState on a fixed clock from the held thumbs, drains its events into cues, then draws.

var _world: RunState
var _clock: RunClock
var _puff_x: float
var _last_centre: Vector2
var _boost_full: float
var _feel: SpeedFeel
var _collect := PickupCollect.new()

@onready var _input: ThumbInput = $ThumbInput
@onready var _puff: PuffRig = $Play/Puff
@onready var _bubbles: BubbleLayer = $Play/Bubbles
@onready var _sea: SeaWorld = $Play/World
@onready var _hazards: ActorLayer = $Play/Hazards
@onready var _pickups: ActorLayer = $Play/Pickups
@onready var _alarm: AlarmVignette = $Alarm
@onready var _events: RunEvents = $RunEvents
@onready var _fx: FxSpawner = $Play/Fx
@onready var _play: Node2D = $Play
@onready var _streaks: EdgeStreaks = $Play/EdgeStreaks
@onready var _hud: Hud = $Hud
@onready var _over: TapPrompt = $Prompts/Over
@onready var _paused: TapPrompt = $Prompts/Paused


func _ready() -> void:
	var data: TuningData = Tuning.data
	_clock = RunClock.new(data)
	_puff_x = data.num("field.puff_x")
	var depth: Dictionary = data.table("depth")
	_boost_full = float(depth["camera"]["boost_full"])
	_feel = SpeedFeel.new(data)
	var field := Vector2(data.num("field.width"), data.num("field.height"))
	_sea.build(depth, $Play/WorldFront, field, depth["run_off"])
	_streaks.setup(data, field)
	_fx.setup(_puff, $Play/FxBack as Node2D)
	_hazards.setup(HazardViews.classes(), "views.hazards", _fx)
	_pickups.setup(PickupViews.classes(), "views.pickups", _fx)
	_bubbles.setup(_fx)
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()
	_events.setup(_puff)
	_events.ended.connect(_end)
	_events.shaken.connect(_feel.pulse)
	_events.status_popped.connect(_pop_status)
	_events.happened.connect(_fx.on_event)
	_hud.pause_pressed.connect(_pause)
	_hud.low_o2_changed.connect(_alarm.set_active)
	_collect.setup(_hud)
	add_child(_collect)
	_pickups.taken.connect(_collect.on_taken)
	_pickups.popped.connect(_collect.on_popped)
	_bubbles.swallowed.connect(_pulse_air)
	_over.tapped.connect(_start)
	_paused.tapped.connect(_resume)
	_start()


# A wide phone shows more than the design width (stretch aspect expand), so the sea is sized from what is visible.
func _fit_view() -> void:
	var visible_size: Vector2 = get_viewport().get_visible_rect().size
	($Water as ColorRect).size = visible_size
	_alarm.size = visible_size
	_sea.fit(visible_size)
	_streaks.fit(visible_size)


## The run's state, for the screenshot probes in tools/.
func world() -> RunState:
	return _world


func _start() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_world = RunState.new(Tuning.data, rng.randi())
	_clock.reset()
	_feel.reset()
	_last_centre = _world.model.centre()
	_sea.set_floor(_world.field.seabed)
	_puff.start(_world.model)
	_hazards.clear()
	_pickups.clear()
	_fx.clear()
	_hud.clear_flights()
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
	_puff.speed_feel = _feel.value
	_puff.show_puff(model, _input.swim, delta)
	_bubbles.show_stream(_world.stream, scroll, blend, delta)
	_hazards.show_items(_world.field.hazards, scroll)
	_pickups.set_puff(_puff.position, _puff.motion.r)
	_pickups.show_items(_world.pickups.pickups, scroll)
	_fx.show_at(scroll, delta)
	_feel.advance(model.flow.is_fever(), model.mega.is_active(), _boost_share(model), delta)
	_play.position = _feel.shake_offset()
	_streaks.show_at(_feel.value, delta)
	_show_world(model, scroll, delta)
	var mega: float = model.mega.share() if model.mega.is_active() else model.mega.charge.share()
	_hud.show_state({
		"o2": model.oxygen.level / model.oxygen.capacity,
		"mega": mega,
		"mega_ready": model.mega.charge.is_ready() and not model.mega.is_active(),
		"boost": _boost_share(model),
		"flow": model.flow.level,
		"fever": model.flow.is_fever(),
		"score": _world.score.value(model.distance),
		"distance": _world.score.metres(model.distance),
		"pearls": _world.stats.count(RunStats.PEARLS),
	})


# The painted world follows the run: shadows under Puff and the hazards, occluders fading over Puff and warnings.
func _show_world(model: PuffModel, scroll: float, delta: float) -> void:
	var r: float = _puff.motion.r
	var casters: Array[Vector3] = [Vector3(_puff.position.x, _puff.position.y + r, r * 2.0)]
	for box: Rect2 in _hazards.art_boxes(false, true):
		casters.append(Vector3(box.get_center().x, box.end.y, box.size.x))
	var targets: Array[Rect2] = [Rect2(_puff.position - Vector2.ONE * r, Vector2.ONE * r * 2.0)]
	targets.append_array(_hazards.art_boxes(true))
	_sea.show_at(scroll, _boost_share(model), _puff.position.y, casters, targets, model.time, delta, _feel.value)


# Only boosts count (the background zooms, the HUD water sloshes), not the run's slow speed-up.
func _boost_share(model: PuffModel) -> float:
	return (model.speed / model.ramp.at(model.distance) - 1.0) / (_boost_full - 1.0)


func _pulse_air(_count: int) -> void:
	_hud.pulse_air()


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
