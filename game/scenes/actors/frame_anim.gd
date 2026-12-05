class_name FrameAnim
extends ArtSprite
## A frame animation cut from an approved sprite sheet, and the one loader for cut frames and pieces: the manifests are
## assets/hazards/anim/anims.json (art/hazard_anims/cut_hazard_anims.py) and assets/cast/puff_anim/anims.json
## (art/sprites/cut_sprites.py) and assets/vfx/anims.json (art/approved/cut_assets.py), each {anim: {frames:
## [{texture, size, pivot}], fps, loop, size, ...pieces}}. A look is {anim: "<group>.<id>", size_px: [w, h] (fits
## the animation's median frame; 0 keeps its shape), flip}. Every frame keeps one scale and hangs on its own
## registered pivot, so the drawing holds still while it moves.

const ANIM_MANIFESTS: Dictionary[String, String] = {
	"hazards": "res://assets/hazards/anim/anims.json",
	"puff": "res://assets/cast/puff_anim/anims.json",
	"vfx": "res://assets/vfx/anims.json",
}

static var _anims: Dictionary = {}

## Frames a second (the manifest's unless a look or play() says otherwise) and whether it starts over at the end.
var fps: float = 0.0
var loop: bool = false
## The frame on show.
var at: int = 0

var _frames: Array = []
var _textures: Array[Texture2D] = []
var _clock: float = 0.0
var _playing: bool = false


## The manifest entry of an animation ("hazards.jelly_swim"): its frames, playback and any cut pieces.
static func anim(id: String) -> Dictionary:
	var parts: PackedStringArray = id.split(".")
	assert(parts.size() == 2 and ANIM_MANIFESTS.has(parts[0]), "no manifest for %s" % id)
	if not _anims.has(parts[0]):
		_anims[parts[0]] = ArtManifest.read(ANIM_MANIFESTS[parts[0]])
	assert((_anims[parts[0]] as Dictionary).has(parts[1]), "no animation %s in %s" % [id, ANIM_MANIFESTS[parts[0]]])
	return _anims[parts[0]][parts[1]]


## True when a manifest holds the animation ("puff.boost").
static func has(id: String) -> bool:
	var parts: PackedStringArray = id.split(".")
	if parts.size() != 2 or not ANIM_MANIFESTS.has(parts[0]) or not FileAccess.file_exists(ANIM_MANIFESTS[parts[0]]):
		return false
	return parts[1] in anim_names(parts[0])


## The animations in one manifest ("puff").
static func anim_names(group: String) -> Array:
	if not _anims.has(group):
		_anims[group] = ArtManifest.read(ANIM_MANIFESTS[group])
	return (_anims[group] as Dictionary).keys()


## A cut piece's texture (a manifest entry with "texture").
static func piece_texture(entry: Dictionary) -> Texture2D:
	return load(String(entry["texture"]))


## A sprite of the look: a player when it names an `anim`, else a cut piece (`art`).
static func sprite_of(look: Dictionary, size: Vector2 = Vector2.ZERO) -> ArtSprite:
	return of(look, size) if look.has("anim") else ArtSprite.make(look, size)


## A player of the look, `size` (logic px) overriding the look's size_px when given; it starts playing when it loops.
static func of(look: Dictionary, size: Vector2 = Vector2.ZERO) -> FrameAnim:
	var entry: Dictionary = anim(String(look["anim"]))
	var player := FrameAnim.new()
	player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	player.centered = false
	player._frames = entry["frames"]
	for frame: Dictionary in player._frames:
		player._textures.append(piece_texture(frame))
	player.fps = float(look.get("fps", entry["fps"] if entry["fps"] != null else 0.0))
	player.loop = bool(entry["loop"])
	var source := Vector2(float(entry["size"][0]), float(entry["size"][1]))
	var want: Vector2 = size if size != Vector2.ZERO else _vec(look.get("size_px", [0, 0]))
	assert(want.x > 0.0 or want.y > 0.0, "%s needs a size" % look["anim"])
	var fit := Vector2(want.x / source.x, want.y / source.y)
	if want.x <= 0.0:
		fit.x = fit.y
	if want.y <= 0.0:
		fit.y = fit.x
	player.shown = source * fit
	player.base = fit * Vector2(-1.0 if look.get("flip", false) else 1.0, 1.0)
	player.scale = player.base
	player.show_frame(0)
	player._playing = player.loop
	return player


func count() -> int:
	return _frames.size()


func show_frame(index: int) -> void:
	at = clampi(index, 0, _frames.size() - 1)
	texture = _textures[at]
	offset = -_vec(_frames[at]["pivot"])


## Plays from `from`; a one-shot stops on its last frame.
func play(from: int = 0) -> void:
	_clock = 0.0
	_playing = true
	show_frame(from)


func is_playing() -> bool:
	return _playing


## Steps the clock; the view calls it each frame (`speed` scales the fps, e.g. a squash that hurries the pulse).
func advance(dt: float, speed: float = 1.0) -> void:
	if not _playing or fps <= 0.0:
		return
	_clock += dt * speed
	var step: float = 1.0 / fps
	while _clock >= step:
		_clock -= step
		if at + 1 < _frames.size():
			show_frame(at + 1)
		elif loop:
			show_frame(0)
		else:
			_playing = false
			return
