class_name UiTokens
extends RefCounted
## The Painted Planks tokens from data/theme.json: colours, type, sizes, motion. Nothing else in the UI holds a literal.

const TuningScript := preload("res://autoload/tuning.gd")

static var _data: TuningData
static var _fonts: Dictionary = {}


static func data() -> TuningData:
	if _data == null:
		_data = TuningScript.load_all()
	return _data


static func num(path: String) -> float:
	return data().num("theme." + path)


static func list(path: String) -> Array:
	return data().list("theme." + path)


static func text(path: String) -> String:
	return data().text("theme." + path)


static func color(name: StringName) -> Color:
	return Color.html(text("colors." + name))


static func size(name: StringName) -> float:
	return num("sizes." + name)


static func motion(name: StringName) -> float:
	return num("motion." + name)


static func type_size(name: StringName) -> int:
	return int(num("type." + name))


static func outline(name: StringName) -> int:
	return int(num("outline." + name))


static func hud(name: StringName) -> float:
	return num("hud." + name)


static func margins(path: String) -> Vector4:
	var m: Array = list(path)
	return Vector4(m[0], m[1], m[2], m[3])


## A face from the tokens (Titan One for display, Fredoka at a weight for body and bold), loaded once.
static func font(kind: StringName) -> Font:
	if not _fonts.has(kind):
		var variation := FontVariation.new()
		variation.base_font = load(text("fonts.%s.file" % kind))
		if data().has("theme.fonts.%s.wght" % kind):
			var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
			variation.variation_opentype = {tag: num("fonts.%s.wght" % kind)}
		_fonts[kind] = variation
	return _fonts[kind]
