extends SceneTree
## Checks the Boxing Glove piece: its punch timing on its own, then in the
## game: a marble in front of the glove at rest is left alone, the glove
## winds up and punches it across the lane (the way the piece points) with
## the placer's piece counted as touching it (for TRAPPED!), each punch hits
## a marble only once, an online guest's copy only shows the punch (the host
## decides who gets hit), and the glove follows the roll's clock.
##   godot --headless --fixed-fps 120 --script res://tests/test_boxing_glove.gd

const FixedTrack := preload("res://tests/fixed_track.gd")

var game: Node
var glove: BoxingGlove
var _fails := 0
var _step := 0
var _ticks := 0
var _hold := 0
var _best := 0.0
var _toucher := -1
const SPOT := Vector2(0, -12)


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _rules() -> void:
	check("at rest at the start of the cycle", BoxingGlove.reach(0.0) == 0.0)
	check("pulls back while winding up", BoxingGlove.reach(BoxingGlove.PUNCH_AT - 0.01) < -0.1)
	check("not punching while it winds up", not BoxingGlove.punching(BoxingGlove.WIND_AT + 0.1))
	check("full stretch after the punch", BoxingGlove.reach(BoxingGlove.PUNCH_AT + BoxingGlove.PUNCH_TIME + 0.05) == 1.0)
	check("punching right after PUNCH_AT", BoxingGlove.punching(BoxingGlove.PUNCH_AT + 0.02))
	check("back in at the end", BoxingGlove.reach(BoxingGlove.PERIOD - 0.001) < 0.02)
	check("in the draft pool", "boxing_glove" in PieceCatalog.ids())
	check("chaos crates can drop one", "boxing_glove" in ChaosCrate.pieces())
	check("aimed (the build arrow shows the punch)", PieceCatalog.aimed("boxing_glove"))


## A roll time when `glove` is at cycle time `ph`.
func time_at(ph: float) -> float:
	return fposmod(ph - glove.phase_at(0.0), BoxingGlove.PERIOD) + BoxingGlove.PERIOD


## Where a marble sits in the glove's path: `ahead` metres from the
## piece's middle, the way it punches.
func in_path(ahead := 0.2) -> Vector3:
	var at: Vector3 = glove.global_position + glove.punch_dir() * ahead
	return at + glove.global_basis.y.normalized() * 0.35


func hold(p: int, at: Vector3) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = at
	m.linear_velocity = Vector3.ZERO


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 60:
		check("finished in time", false)
		return _done()
	match _step:
		0:
			if game.state == game.State.MENU:
				game._on_play_requested()
			if game.state == game.State.WAITING:
				game.auto_how_to_play = false
				game.settings.strike_replay = false
				game.frames_per_match = 1
				FixedTrack.use(game)
				check("at least two players", game.player_count >= 2)
				check("glove placed", game.builder.place("boxing_glove", SPOT, 0.0, 1))   # P2's
				glove = game.builder.last_placed
				var fp: Dictionary = game.builder.footprint("boxing_glove")
				check("footprint covers the punch", fp.h.y > 1.0)
				check("footprint fits a lane", fp.h.y < 1.6 and fp.h.x < 0.8)
				var across: Vector3 = game.track.world_frame_at(game.track.distance_of(glove.global_position)).basis.x
				check("punches across the lane", absf(glove.punch_dir().dot(across)) > 0.95)
				game._prepare_roll()
				game._release_marbles()
				game._roll_time = time_at(0.2)
				_hold = 0
				_step = 1
		1:
			# At rest: P1 sits in front of the glove and isn't hit.
			hold(0, in_path())
			_hold += 1
			if _hold == 10:
				_toucher = game._piece_owner_touching(game.marbles[0])
			if _hold >= 20:
				var m0: Marble = game.marbles[0]
				check("glove at rest", not glove.dangerous())
				check("a marble in front of a resting glove isn't hit", m0.linear_velocity.length() < 1.0)
				check("P1 counts as touching P2's piece (for TRAPPED!)", _toucher == 1)
				game._roll_time = time_at(BoxingGlove.PUNCH_AT - 0.1)
				hold(0, in_path())
				_hold = 0
				_best = 0.0
				_step = 2
		2:
			# The punch: P1 flies off the way the glove points.
			var m0: Marble = game.marbles[0]
			_best = maxf(_best, m0.linear_velocity.dot(glove.punch_dir()))
			if _hold == 2:
				check("lamp warns before the punch", glove.dangerous())
			_hold += 1
			if _hold >= 40:
				check("P1 got punched across (%.1f m/s)" % _best, _best > 5.0)
				# Put P1 back in the path while the glove is still out: one
				# punch hits a marble only once.
				hold(0, in_path(0.9))
				_hold = 0
				_step = 3
		3:
			_hold += 1
			if _hold >= 3:
				check("one punch hits a marble only once", game.marbles[0].linear_velocity.length() < 3.0)
				_step = 4
		4:
			# An online guest's copy: sit the last marble in the path while
			# the glove rests, then jump to the punch as a guest would.
			var m1: Marble = game.marbles[game.marbles.size() - 1]
			if _hold == 0:
				game._roll_time = time_at(0.3)
			hold(game.marbles.size() - 1, in_path())
			_hold += 1
			if _hold >= 6:
				glove._punched.clear()
				game._roll_time = time_at(BoxingGlove.PUNCH_AT + 0.05)
				Trapdoor.sync(true, game._roll_time, true)
				glove._physics_process(0.0)
				check("a guest's glove punches nobody", m1.linear_velocity.length() < 1.0)
				# The same moment on the host does hit (so the check above means something).
				Trapdoor.sync(true, game._roll_time, false)
				glove._physics_process(0.0)
				check("the host's glove does", m1.linear_velocity.dot(glove.punch_dir()) > 5.0)
				# The glove follows the roll clock: jump it and the glove jumps.
				game._roll_time = time_at(0.3)
				_hold = 0
				_step = 5
		5:
			_hold += 1
			if _hold >= 3:
				check("glove follows the roll clock", not glove.dangerous())
				return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
