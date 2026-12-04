extends Node2D
## Depth and atmosphere test (docs/research/depth-and-atmosphere.md, build step 1): the shallows far layer, test-only
## props (assets/depth_test/) on parallax layers scrolled by a scripted distance, Puff's rig on a scripted swim and a
## few hazards for scale. Keys 1-9 toggle each effect, 0 all of them. Numbers in data/depth.json.
## godot --path game --resolution 1280x720 res://tools/depth_test.tscn
## `-- --shots` saves build/depth/*.png and frame times (tools/depth_shots.gd) and quits.

const RIG := preload("res://scenes/actors/puff/puff_rig.tscn")
const VIGNETTE := preload("res://scenes/world/vignette.gdshader")
const SHOTS := preload("res://tools/depth_shots.gd")
const TuningScript := preload("res://autoload/tuning.gd")
const STEP := 1.0 / 60.0
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

## Effect id -> shown.
var on: Dictionary = {}
var depth: Dictionary
## Seconds of scripted run.
var t: float = 0.0
var distance: float = 0.0
## True while tools/depth_shots.gd steps the scene itself.
var driven: bool = false
var back := DepthStack.new()
var front := DepthStack.new()
var shadows := ContactShadows.new()
var vignette := ColorRect.new()
var legend := Label.new()

var _data: TuningData = TuningScript.load_all()
var _model: PuffModel
var _rig: PuffRig
var _hazards: Array[Sprite2D] = []
var _boost: float = 0.0
var _frame_us: Array[int] = []
var _last_us: int = 0


func _ready() -> void:
	depth = _data.table("depth")
	for effect: Dictionary in depth["effects"]:
		on[String(effect["id"])] = true
	var art := DepthArt.new(String(depth["manifest"]))
	back.build(depth["layers"], art, depth)
	add_child(back)
	shadows.setup(depth["shadow"])
	add_child(shadows)
	var play := Node2D.new()
	add_child(play)
	for h: Dictionary in depth["play"]["hazards"]:
		var s: Sprite2D = art.sprite(String(h["name"]), float(h["width_px"]))
		_hazards.append(s)
		play.add_child(s)
	_model = PuffModel.new(_data, false)
	_model.floor_y = _data.num("field.floor_y")
	_rig = RIG.instantiate()
	play.add_child(_rig)
	_rig.start(_model)
	front.build(depth["front"], art, depth)
	add_child(front)
	_add_overlay()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_last_us = Time.get_ticks_usec()
	if OS.get_cmdline_user_args().has("--shots"):
		driven = true
		await SHOTS.new().run(self)
		get_tree().quit(0)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	_frame_us.append(now - _last_us)
	_last_us = now
	var keep: int = int(float(depth["readout"]["average_s"]) * Engine.get_frames_per_second())
	while _frame_us.size() > maxi(keep, 1):
		_frame_us.pop_front()
	if not driven:
		tick(true)
	_show_legend()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_0:
		set_all(not on.values().has(true))
	var i: int = KEYS.find(key.keycode)
	if i >= 0:
		var id: String = depth["effects"][i]["id"]
		on[id] = not on[id]


func set_all(shown: bool) -> void:
	for id: String in on:
		on[id] = shown


## One 60 Hz step of the scripted run; advance false redraws the same moment (for screenshots).
func tick(advance: bool) -> void:
	var script: Dictionary = depth["script"]
	var held: bool = _swim_held(script)
	if advance:
		t += STEP
		var boosting: bool = fmod(t, float(script["boost_every_s"])) < float(script["boost_s"])
		_boost = move_toward(_boost, 1.0 if boosting else 0.0, float(script["boost_ease"]) * STEP)
		var mult: float = lerpf(1.0, float(script["boost_speed"]), _boost)
		distance += float(script["run_speed"]) * mult * STEP
		_model.oxygen.refill()
		_model.step(held, false, STEP)
		for event: Dictionary in _model.drain_events():
			_rig.react(event)
		_rig.show_puff(_model, held, STEP)
	var puff := Vector2(float(depth["play"]["puff_x"]), _model.swim.y)
	_rig.position = puff
	var r: float = _rig.motion.r
	var casters: Array[Vector3] = [Vector3(puff.x, puff.y + r, r * 2.0)]
	_place_hazards(casters)
	back.show_at(distance, _boost, puff.y, t, on)
	front.show_at(distance, _boost, puff.y, t, on)
	var fade: Dictionary = depth["occluder_fade"]
	front.fade_over(Rect2(puff - Vector2.ONE * r, Vector2.ONE * r * 2.0).grow(float(fade["pad_px"])), fade, STEP)
	shadows.visible = on["shadows"]
	shadows.show_under(casters)
	vignette.visible = on["vignette"]


## Mean frame time (ms) over the last average_s, and the viewport's measured render times (cpu, gpu) in ms.
func frame_times() -> Vector3:
	var total: int = 0
	for us: int in _frame_us:
		total += us
	var mean: float = float(total) / maxf(float(_frame_us.size()), 1.0) / 1000.0
	var rid: RID = get_viewport().get_viewport_rid()
	var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(rid)
	return Vector3(mean, cpu, RenderingServer.viewport_get_measured_render_time_gpu(rid))


# Swim held for the first hold_s of each period, cycling through the lists, so Puff rises and sinks on a set path.
func _swim_held(script: Dictionary) -> bool:
	var periods: Array = script["swim_period_s"]
	var holds: Array = script["swim_hold_s"]
	var cycle: float = 0.0
	for p: Variant in periods:
		cycle += float(p)
	var at: float = fmod(t, cycle)
	for i: int in periods.size():
		if at < float(periods[i]):
			return at < float(holds[i])
		at -= float(periods[i])
	return false


func _place_hazards(casters: Array[Vector3]) -> void:
	var period: float = float(depth["play"]["period"])
	var list: Array = depth["play"]["hazards"]
	for i: int in list.size():
		var h: Dictionary = list[i]
		var s: Sprite2D = _hazards[i]
		var below: float = (float(s.texture.get_height()) + s.offset.y) * s.scale.y
		var x: float = fposmod(float(h["x"]) - distance + 200.0, period) - 200.0
		var y: float = float(h["bottom_y"]) - below if h.has("bottom_y") else float(h["y"])
		s.position = Vector2(x, y)
		casters.append(Vector3(x, y + below, float(h["width_px"])))


func _add_overlay() -> void:
	var cfg: Dictionary = depth["vignette"]
	var mat := ShaderMaterial.new()
	mat.shader = VIGNETTE
	mat.set_shader_parameter(&"strength", float(cfg["strength"]))
	mat.set_shader_parameter(&"inner", float(cfg["inner"]))
	mat.set_shader_parameter(&"outer", float(cfg["outer"]))
	mat.set_shader_parameter(&"hud_share", float(cfg["hud_px"]) / _data.num("field.height"))
	vignette.material = mat
	vignette.size = Vector2(_data.num("field.width"), _data.num("field.height"))
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var look := LabelSettings.new()
	look.font_size = 11
	look.outline_size = 4
	look.outline_color = Color(0, 0, 0, 0.8)
	legend.label_settings = look
	legend.position = Vector2(8, 6)
	ui.add_child(legend)


func _show_legend() -> void:
	var lines: PackedStringArray = []
	for i: int in depth["effects"].size():
		var effect: Dictionary = depth["effects"][i]
		lines.append("%d [%s] %s" % [i + 1, "x" if on[effect["id"]] else " ", effect["label"]])
	var ms: Vector3 = frame_times()
	lines.append("0 all on/off   frame %.2f ms   render cpu %.2f ms  gpu %.2f ms" % [ms.x, ms.y, ms.z])
	legend.text = "\n".join(lines)
