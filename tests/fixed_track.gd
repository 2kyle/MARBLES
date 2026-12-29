extends RefCounted
## A plain, always-the-same track for tests that put a piece at a fixed
## spot. Random tracks can have a bend, a gap or a wall right there, and
## then the test fails for no good reason. Not a test itself: tests load it.
##   const FixedTrack := preload("res://tests/fixed_track.gd")
##   FixedTrack.use(game)


## A long straight lane with no gaps, one bend, then the pins.
static func straight() -> Array:
	return [TrackGen.START.duplicate(),
		{"len": 40.0, "turn": 0.0, "grade": 0.25},
		{"len": 14.0, "turn": 60.0, "grade": 0.22},
		TrackGen.FINISH.duplicate()]


## A left bend near the start (a piece 12 m down sits in it), then straight.
static func left_bend() -> Array:
	return [TrackGen.START.duplicate(),
		{"len": 10.0, "turn": 60.0, "grade": 0.22},
		{"len": 25.0, "turn": 0.0, "grade": 0.25},
		TrackGen.FINISH.duplicate()]


## Swap the match that's waiting to start onto this track. Call it on the
## READY? screen, before placing any pieces.
static func use(game: Node, layout := straight()) -> void:
	game.builder.clear()
	game._set_arena("beach", layout, Vector2.ZERO, 6.0)
	game._prepare_roll()
