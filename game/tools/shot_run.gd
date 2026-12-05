class_name ShotRun
extends SceneTree
## Base of the screenshot probes that stage the real run: it reads the command-line tag, starts the run scene, counts
## frames and offers still() and film(). A probe overrides _step() (called once per frame after the run exists) and
## sets `out`, the output folder relative to game/ (e.g. "../build/world/").

var out: String = "../build/feel/"
## The first user argument (after `--`) when given, else "after"; every argument is in `args`.
var tag: String = "after"
var args: PackedStringArray
var run: Node
var frame: int = 0


func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	if not args.is_empty():
		tag = args[0]
	_setup()


func _process(_delta: float) -> bool:
	if run == null:
		run = ShotUtil.start_run(root)
		return false
	frame += 1
	_step()
	return false


## Before the run exists: parse extra arguments, fill `out`.
func _setup() -> void:
	pass


## Once per frame, `frame` counting from 1 after the run scene was added.
func _step() -> void:
	pass


## Saves the screen when `frame == at`, as `name`.
func still(at: int, name: String) -> void:
	if frame == at:
		ShotUtil.shot(root, out, name)


## Saves every `every`th frame from `from` for `count` shots, named `name_format % index` (index from 0).
func film(from: int, count: int, every: int, name_format: String) -> void:
	if frame >= from and frame < from + count * every and (frame - from) % every == 0:
		ShotUtil.shot(root, out, name_format % ((frame - from) / every))
