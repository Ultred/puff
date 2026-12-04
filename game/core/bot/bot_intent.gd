class_name BotIntent
extends RefCounted
## What one hazard asks of the bot this step: how soon it matters, what the puff thumb should do and where to be.

enum Want { NONE, BIG, SMALL, BOOST }

## Seconds until it matters; the soonest intent with an opinion wins.
var eta: float = INF
var want: Want = Want.NONE
## The height to swim to, or NAN for no opinion.
var y: float = NAN


func _init(eta_s: float, wanted: Want, at_y: float = NAN) -> void:
	eta = eta_s
	want = wanted
	y = at_y
