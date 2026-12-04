class_name ActorLayer
extends Node2D
## Keeps one view per live core hazard or pickup, made from a kind -> view registry, and drops it when the item leaves.

var _views: Dictionary[RefCounted, ActorView] = {}
var _classes: Dictionary[StringName, GDScript] = {}
var _look_root: String
var _fx: FxSpawner


## `look_root` is the item kind's table in data/views.json ("views.hazards"); `fx` takes the views' one-shot effects.
func setup(classes: Dictionary[StringName, GDScript], look_root: String, fx: FxSpawner) -> void:
	_classes = classes
	_look_root = look_root
	_fx = fx


## `items` are Hazard or Pickup objects (each has a `kind`); `scroll` is the world x at the screen's left edge.
func show_items(items: Array, scroll: float) -> void:
	var width: float = get_viewport_rect().size.x
	var seen: Dictionary[RefCounted, bool] = {}
	for item: RefCounted in items:
		seen[item] = true
		var view: ActorView = _views.get(item)
		if view == null:
			view = _make(item)
		view.show_at(scroll, width)
	for item: RefCounted in _views.keys():
		if not seen.has(item):
			_views[item].queue_free()
			_views.erase(item)


## The screen boxes of the shown views' art; warning_only keeps the views warning now, shadows_only the views that
## drop a contact shadow.
func art_boxes(warning_only: bool = false, shadows_only: bool = false) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for view: ActorView in _views.values():
		if (warning_only and not view.warning()) or (shadows_only and not view.casts_shadow()):
			continue
		var box: Rect2 = view.art_box()
		if box.has_area():
			boxes.append(box)
	return boxes


func clear() -> void:
	for view: ActorView in _views.values():
		view.queue_free()
	_views.clear()


func _make(item: RefCounted) -> ActorView:
	var kind: StringName = item.get(&"kind")
	assert(_classes.has(kind), "no view for %s" % kind)
	var view: ActorView = _classes[kind].new()
	add_child(view)
	view.setup(item, "%s.%s." % [_look_root, kind], _fx)
	_views[item] = view
	return view
