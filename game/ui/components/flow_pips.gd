class_name FlowPips
extends HBoxContainer
## FLOW as bubbles, not a number: the "FLOW" label, then one painted bubble per level (the six drawings flow_1..6:
## empty, half, full, squash, FEVER glow, burst). Nothing jumps between drawings: a pip that fills goes half, squash,
## full with an overshoot and then bobs gently, out of step with the rest; a pip that empties deflates (full, half,
## empty) with a sigh squash, the top one first; reaching FEVER flashes every pip to the glow drawing, bursts droplets
## from each, and the glow keeps pulsing until FEVER ends. Numbers: data/theme.json "flow_life".

@export var pip_token: StringName = &"pip"

var _faces: Array[TextureRect] = []
var _bursts: Array[TextureRect] = []
var _textures: Array[Texture2D] = []
var _side: float = 0.0
## Per pip: 0 at rest, 1 filling, 2 emptying; the time into it (negative while it waits its turn); the drawing on show.
var _mode: Array[int] = []
var _t: Array[float] = []
var _cell: Array[int] = []
var _level: int = 0
var _fever: bool = false
var _fever_t: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", int(UiTokens.size(&"gap_tight")))
	var label := Label.new()
	label.theme_type_variation = &"HudLabel"
	label.text = Tuning.data.text("strings.hud.flow_label")
	add_child(label)
	_side = UiTokens.size(pip_token)
	for n: int in 6:
		_textures.append(UiArt.texture(StringName("flow_%d" % (n + 1)), UiTokens.num("flow_life.ref_px") / _side))
	for i: int in int(UiTokens.hud(&"flow_pips")):
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(_side, _side)
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var burst: TextureRect = _rect(slot)
		burst.texture = _textures[5]
		burst.size = _textures[5].get_size()
		burst.pivot_offset = burst.size * 0.5
		burst.position = (Vector2(_side, _side) - burst.size) * 0.5
		burst.visible = false
		_bursts.append(burst)
		_faces.append(_rect(slot))
		add_child(slot)
		_mode.append(0)
		_t.append(0.0)
		_cell.append(-1)
		_set_cell(i, 1)


func set_level(level: int, fever: bool) -> void:
	if level == _level and fever == _fever:
		return
	var gain: Dictionary = UiTokens.data().table("theme")["flow_life"]["gain"]
	var loss: Dictionary = UiTokens.data().table("theme")["flow_life"]["loss"]
	var top: int = mini(level, _faces.size())
	for i: int in range(_level, top):
		_start(i, 1, -float(i - _level) * float(gain["stagger_s"]))
	for i: int in range(top, mini(_level, _faces.size())):
		_start(i, 2, -float(_level - 1 - i) * float(loss["stagger_s"]))
	if fever and not _fever:
		_fever_t = 0.0
	_level = level
	_fever = fever


func _process(delta: float) -> void:
	_clock += delta
	_fever_t += delta
	for i: int in _faces.size():
		_step(i, delta)
		_burst(i)


func _start(i: int, mode: int, delay: float) -> void:
	_mode[i] = mode
	_t[i] = delay


func _step(i: int, delta: float) -> void:
	var cfg: Dictionary = UiTokens.data().table("theme")["flow_life"]
	var lit: bool = i < _level
	var scale := Vector2.ONE
	var cell: int = 3 if lit else 1
	_t[i] += delta
	if _mode[i] == 1:
		cell = 1
		var half: float = float(cfg["gain"]["half_s"])
		var squash: float = float(cfg["gain"]["squash_s"])
		if _t[i] >= 0.0:
			var u: float = (_t[i] - half - squash) / float(cfg["gain"]["settle_s"])
			if _t[i] < half:
				cell = 2
				scale = Vector2.ONE * lerpf(float(cfg["gain"]["from_scale"]), 1.0, _t[i] / half)
			elif u < 0.0:
				cell = 4
			elif u < 1.0:
				cell = 3
				scale = Vector2.ONE * (1.0 + float(cfg["gain"]["pop"]) * (1.0 - u) * (1.0 - u) * sin(TAU * 1.25 * u))
			else:
				_mode[i] = 0
				cell = 3
	elif _mode[i] == 2:
		cell = 3
		var half: float = float(cfg["loss"]["half_s"])
		var sigh: float = float(cfg["loss"]["sigh_s"])
		var squeeze := Vector2(float(cfg["loss"]["sigh"][0]), float(cfg["loss"]["sigh"][1]))
		if _t[i] >= 0.0:
			if _t[i] < half:
				cell = 2
				scale = Vector2.ONE.lerp(squeeze, _t[i] / half)
			elif _t[i] < half + sigh:
				cell = 1
				scale = squeeze.lerp(Vector2.ONE, (_t[i] - half) / sigh)
			else:
				_mode[i] = 0
				cell = 1
	var bob: float = 0.0
	if _fever:
		cell = 5
		var pulse: float = sin(TAU * _clock * float(cfg["fever"]["pulse_hz"]) + float(i))
		scale = Vector2.ONE * (1.0 + float(cfg["fever"]["pulse"]) * pulse)
	if cell == 3:
		var wave: float = TAU * _clock * float(cfg["bob"]["hz"]) + float(i) * float(cfg["bob"]["phase"])
		bob = -float(cfg["bob"]["px"]) * (0.5 - 0.5 * cos(wave))
	_set_cell(i, cell)
	var face: TextureRect = _faces[i]
	face.scale = scale
	face.position.y = roundf((_side - face.size.y) * 0.5 + bob)
	face.modulate.a = 1.0
	if _fever and _fever_t < float(cfg["fever"]["flash_s"]):
		face.modulate.a = 0.55 + 0.45 * absf(sin(_fever_t * TAU * float(cfg["fever"]["flash_hz"])))


## The burst of droplets that flies out of each pip as FEVER starts, then fades.
func _burst(i: int) -> void:
	var cfg: Dictionary = UiTokens.data().table("theme")["flow_life"]["fever"]
	var u: float = (_fever_t - float(cfg["flash_s"])) / float(cfg["burst_s"])
	var burst: TextureRect = _bursts[i]
	burst.visible = _fever and u >= 0.0 and u < 1.0
	if burst.visible:
		burst.scale = Vector2.ONE * lerpf(float(cfg["burst_scale"][0]), float(cfg["burst_scale"][1]), u)
		burst.modulate.a = 1.0 - u


## Puts drawing `cell` (1..6) on pip i, centred in its slot and at its own size, with the glassy ones see-through.
func _set_cell(i: int, cell: int) -> void:
	if _cell[i] == cell:
		return
	_cell[i] = cell
	var face: TextureRect = _faces[i]
	face.texture = _textures[cell - 1]
	face.size = face.texture.get_size()
	face.pivot_offset = face.size * 0.5
	face.position.x = roundf((_side - face.size.x) * 0.5)
	face.self_modulate.a = UiTokens.num("flow_life.cell_alpha_%d" % cell) if cell < 3 else 1.0


func _rect(slot: Control) -> TextureRect:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(rect)
	return rect
