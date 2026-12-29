extends SceneTree
## Checks that the Cannon, CROWN BOUNTY and HAUNT work together: haunting
## the leader off the track pays the bounty, a leader shot off by a cannon
## does too, and a haunt can't shove a marble that's sitting in a cannon.
##   godot --headless --fixed-fps 120 --script res://tests/test_builds_together.gd

## The same plain straight track every time, so the pieces always fit.
const TRACK := [{"len": 40.0, "turn": 0.0, "grade": 0.25}, {"len": 14.0, "turn": 60.0, "grade": 0.22}]
const POST := Vector2(0, -12)
const CANNON := Vector2(0, -22)
const KEYS := ["strike_replay", "wild_frames", "crown_bounty", "haunt"]

var game: Node
var cannon: Cannon
var _saved := {}
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## P2 leads and wears the crown. P1 and P3 chase.
func start_roll() -> void:
	game.frame = 2
	for p in game.totals.size():
		game.totals[p] = 9 if p == 1 else 2
	game._prepare_roll()
	game._release_marbles()


## Marble `p` standing at `pos`, `side` metres to the right of it.
func put(p: int, pos: Vector2, side := 0.0) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = game.builder.lane_xform(pos + Vector2(side, 0), 0.0, 0.35).origin
	m.linear_velocity = Vector3.ZERO


## Drop marble `p` below the track (as if it rolled off the edge).
func drop(p: int) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = Vector3(m.global_position.x, game.out_of_bounds_y - 1.0, m.global_position.z)


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 40:
		check("finished in time (stuck on step %d)" % _step, false)
		return _done()
	if _step == 2:
		put(1, POST, 1.0)   # hold the leader by P1's bumper post
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			if game.state == game.State.MENU:
				for key in KEYS:
					_saved[key] = game.settings.get(key)
				game.auto_how_to_play = false
				game.settings.strike_replay = false
				game.settings.wild_frames = false
				game.settings.crown_bounty = true
				game.settings.haunt = true
				game.settings.player_count = 3
				game.settings.bot_count = 0
				game._on_play_requested()
			elif game.state == game.State.WAITING:
				var layout := [TrackGen.START.duplicate()] + TRACK.duplicate(true) + [TrackGen.FINISH.duplicate()]
				game.builder.clear()
				game._set_arena("beach", layout, Vector2.ZERO, 6.0)
				check("P1's post and cannon placed", game.builder.place("bumper_post", POST, 0.0, 0)
						and game.builder.place("cannon", CANNON, 90.0, 0))
				cannon = game.builder.last_placed
				start_roll()
				check("P2 leads and wears the crown", game.crown_player == 1)
				_step = 1
		1:
			drop(0)
			_step = 2
			_wait = int((Haunt.WAIT + 0.2) * 120)
		2:
			check("P1 can haunt", game.can_haunt(0))
			game._hop_latch[0] = true
			_step = 3
			_wait = 5
		3:
			check("P1's haunt is used", not game.can_haunt(0))
			drop(1)
			_step = 4
			_wait = 5
		4:
			check("haunted off the track: TRAPPED! for P1", game.marbles[1].trapped_by == 0)
			check("and the CROWN BOUNTY too", game.bounty_player == 0)
			# Next frame: the leader rolls into P1's cannon, aimed off the side.
			start_roll()
			put(1, CANNON, 0.0)
			_step = 5
		5:
			if cannon._loaded == game.marbles[1]:
				check("no haunting a marble that's in a cannon",
						Haunt.targets(0, game.marbles, game.builder.placed).all(
						func(t): return t.marble != game.marbles[1]))
				_step = 6
		6:
			if game.marbles[1].out:
				_step = 7
				_wait = 3
		7:
			check("shot off by a cannon: TRAPPED! for its owner", game.marbles[1].trapped_by == 0)
			check("and the CROWN BOUNTY", game.bounty_player == 0)
			return _done()
	return false


func _done() -> bool:
	for key in _saved:
		game.settings.set(key, _saved[key])
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
