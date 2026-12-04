class_name ActorLayer
extends Node2D
## Keeps one view per live core hazard or pickup, made from a kind -> view registry, and drops it when the item leaves.

var _views: Dictionary[RefCounted, ActorView] = {}
var _classes: Dictionary[StringName, GDScript] = {}
var _look_root: String


## `look_root` is the item kind's table in data/placeholders.json ("placeholders.hazards").
func setup(classes: Dictionary[StringName, GDScript], look_root: String) -> void:
	_classes = classes
	_look_root = look_root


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


func clear() -> void:
	for view: ActorView in _views.values():
		view.queue_free()
	_views.clear()


func _make(item: RefCounted) -> ActorView:
	var kind: StringName = item.get(&"kind")
	assert(_classes.has(kind), "no view for %s" % kind)
	var view: ActorView = _classes[kind].new()
	view.setup(item, "%s.%s." % [_look_root, kind])
	add_child(view)
	_views[item] = view
	return view
