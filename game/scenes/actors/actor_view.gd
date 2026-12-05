class_name ActorView
extends Node2D
## The view of one core hazard or pickup: its cut art (ArtSprite children) and any warning drawn under it, from
## data/views.json, placed at anchor() and shifted by the run's scroll. Motion is code only: bob, sway, squash, turn.

const POINTS := 24

## The core hazard or pickup it shows.
var item: RefCounted
## What the screen shows across, for markers pinned to its edges.
var view_width: float = 0.0
## Seconds this view has been shown, for its bob and sway.
var clock: float = 0.0
## Puff's centre and shown radius in this view's parent space, set by the layer each frame (what a pickup shies from).
var puff_at: Vector2 = Vector2.INF
var puff_r: float = 0.0

var _path: String
var _fx: FxSpawner
var _squash: Spring
var _phase_offset: float


## `effects` takes the view's one-shots (a pickup's sparkles, a splash); null leaves them out.
func setup(core_item: RefCounted, look_path: String, effects: FxSpawner) -> void:
	item = core_item
	_path = look_path
	_fx = effects
	# Views of one kind bob out of step with each other.
	_phase_offset = fposmod(float(get_instance_id()) * 0.618, TAU)
	if has_look("z"):
		z_index = int(look("z"))
	_build()


func show_at(scroll: float, width: float) -> void:
	var dt: float = get_process_delta_time()
	view_width = width
	clock += dt
	if _squash != null:
		_squash.step(dt)
	position = anchor() - Vector2(scroll, 0.0)
	_animate(dt)
	queue_redraw()


## The item's world position (x includes distance).
func anchor() -> Vector2:
	assert(false, "%s says where it sits" % get_script().resource_path)
	return Vector2.ZERO


## Adds its sprites once; each kind's view overrides it.
func _build() -> void:
	pass


## Moves its sprites for this frame.
func _animate(_dt: float) -> void:
	pass


## A sprite of the look under `key` in this kind's table (data/views.json).
func add_art(key: String = "body", size: Vector2 = Vector2.ZERO) -> ArtSprite:
	return add_art_of(Tuning.data.table(_path + key), size)


## A sprite of a look given as a table.
func add_art_of(look_table: Dictionary, size: Vector2 = Vector2.ZERO) -> ArtSprite:
	var sprite: ArtSprite = FrameAnim.sprite_of(look_table, size)
	# Warnings (_draw) stay on top of the art.
	sprite.show_behind_parent = true
	add_child(sprite)
	return sprite


## A world position in this view's own space.
func local(world: Vector2) -> Vector2:
	return world - anchor()


## Whether it shows a warning now; hazards say when.
func warning() -> bool:
	return false


## Whether it drops a contact shadow on the sand (data contact_shadow): only things that read as touching the sand.
func casts_shadow() -> bool:
	return has_look("contact_shadow") and Tuning.data.flag(_path + "contact_shadow")


## The screen box its visible art covers (an empty Rect2 when none shows), for shadows and occluder fades.
func art_box() -> Rect2:
	var box := Rect2()
	var nodes: Array[Node] = get_children()
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		var item := node as CanvasItem
		if item == null or not item.is_visible_in_tree():
			continue
		nodes.append_array(node.get_children())
		var rect := Rect2()
		if item is Sprite2D:
			rect = DepthPieces.screen_rect(item as Sprite2D)
		elif item is Control:
			rect = (item as Control).get_global_rect()
		if rect.has_area():
			box = rect if not box.has_area() else box.merge(rect)
	return box


## A screen x in this view's own space (markers at the edges).
func local_x(screen_x: float) -> float:
	return screen_x - position.x


func look(key: String) -> float:
	return Tuning.data.num(_path + key)


func has_look(key: String) -> bool:
	return Tuning.data.has(_path + key)


func tint(key: String, alpha: float = 1.0) -> Color:
	var color: Color = UiTokens.color(StringName(Tuning.data.text(_path + key)))
	color.a *= alpha
	return color


func ink() -> Color:
	return UiTokens.color(StringName(Tuning.data.text("views.ink")))


func outline() -> float:
	return Tuning.data.num("views.outline_px")


## A gentle up-and-down (data bob_px, bob_hz), out of step with others of its kind: their own phase and, with
## hz_spread, their own speed (a share either way).
func bob() -> Vector2:
	if not has_look("bob_px"):
		return Vector2.ZERO
	return Vector2(0.0, sin(clock * TAU * look("bob_hz") * rate("hz_spread") + _phase_offset) * look("bob_px"))


## This view's own speed factor: 1 +- the look's `spread_key` share, fixed for the view (and different per key).
func rate(spread_key: String) -> float:
	if not has_look(spread_key):
		return 1.0
	var luck: float = fposmod((_phase_offset + float(spread_key.hash() % 1000)) * 7.31, 1.0)
	return 1.0 + look(spread_key) * (luck * 2.0 - 1.0)


## A gentle sway in radians (data sway_deg, sway_hz).
func sway() -> float:
	if not has_look("sway_deg"):
		return 0.0
	return deg_to_rad(look("sway_deg")) * sin(clock * TAU * look("sway_hz") + _phase_offset)


## Kicks a squash (data views.squash): flat and wide, then springing back past round.
func kick_squash() -> void:
	if _squash == null:
		_squash = Spring.new(Tuning.data.table("views.squash"), 1.0)
	_squash.kick(-Tuning.data.num("views.squash.kick"))


## The squash as a stretch for pose(): wider as it gets flatter.
func squash() -> Vector2:
	if _squash == null:
		return Vector2.ONE
	return Vector2(2.0 - _squash.value, _squash.value)


## Hands a one-shot effect (data/fx.json "on") to the spawner at a world position.
func burst(trigger: String, world: Vector2) -> void:
	if _fx != null:
		_fx.trigger(trigger, world)


## A pulsing "!" sign: the warning that something is coming from off screen; drawn on `on` (this view by default).
func draw_marker(at: Vector2, on: CanvasItem = self) -> void:
	var size: float = Tuning.data.num("views.marker.size_px")
	var pulse: float = 1.0 + 0.15 * sin(clock * Tuning.data.num("views.marker.pulse_per_s"))
	var r: float = size * pulse
	var mark: Color = UiTokens.color(StringName(Tuning.data.text("views.marker.ink")))
	on.draw_circle(at, r, UiTokens.color(StringName(Tuning.data.text("views.marker.color"))))
	on.draw_arc(at, r, 0.0, TAU, POINTS, ink(), outline(), true)
	on.draw_rect(Rect2(at + Vector2(-r * 0.12, -r * 0.6), Vector2(r * 0.24, r * 0.75)), mark)
	on.draw_circle(at + Vector2(0.0, r * 0.45), r * 0.13, mark)


func marker_edge() -> float:
	return Tuning.data.num("views.marker.edge_px")
