extends SceneTree
## Checks the Ice Patch piece: it's in the draft pool and chaos crates, it
## fits the lane, and in a match a marble sliding over it can't steer (it
## keeps going straight and doesn't slow down), while the same lean on
## plain lane does turn a marble. Pops SLIP! once per visit.
##   godot --headless --fixed-fps 120 --script res://tests/test_ice_patch.gd

const FixedTrack := preload("res://tests/fixed_track.gd")

var game: Node
var ice: IcePatch
var _fails := 0
var _step := 0
var _ticks := 0
var _hold := 0
var _start_speed := 0.0
const SPOT := Vector2(0, -12)
const PLAIN := Vector2(0, -22)
const SPEED := 2.5


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	check("in the draft pool", "ice_patch" in PieceCatalog.ids())
	check("chaos crates can drop one", "ice_patch" in ChaosCrate.pieces())
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Put marble `p` at `spot`, rolling down the lane, leaning hard right.
func launch(p: int, spot: Vector2) -> void:
	var m: Marble = game.marbles[p]
	var f: Transform3D = game.builder.lane_xform(spot, 0.0, 0.32)
	m.global_position = f.origin
	m.linear_velocity = -f.basis.z * SPEED
	m.angular_velocity = Vector3.ZERO
	m.no_steer_time = 0.0
	m.lane_basis = f.basis
	m.lean = Vector2(1, 0)


## How fast marble `p` is moving across the lane at `spot` (and along it).
func sideways(p: int, spot: Vector2) -> float:
	var f: Transform3D = game.builder.lane_xform(spot, 0.0, 0.0)
	return f.basis.x.dot((game.marbles[p] as Marble).linear_velocity)


func along(p: int, spot: Vector2) -> float:
	var f: Transform3D = game.builder.lane_xform(spot, 0.0, 0.0)
	return -f.basis.z.dot((game.marbles[p] as Marble).linear_velocity)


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
				check("at least two marbles", game.marbles.size() >= 2)
				check("ice patch placed", game.builder.place("ice_patch", SPOT, 0.0, 1))   # P2's
				ice = game.builder.last_placed
				check("footprint fits a lane", game.builder.footprint("ice_patch").h.x < 1.5)
				game._prepare_roll()
				game._release_marbles()
				# Keep the game from steering the marbles: the test leans them.
				game.set_physics_process(false)
				_hold = 0
				_step = 1
		1:
			# Let things settle a few frames, then send P1 over the ice and
			# P2 down plain lane, both leaning hard right.
			_hold += 1
			if _hold == 5:
				launch(0, SPOT + Vector2(0, 0.6))
				launch(1, PLAIN)
				_start_speed = SPEED
			if _hold == 5 + 36:
				var m0: Marble = game.marbles[0]
				print("  on ice: sideways %.2f, along %.2f   plain lane: sideways %.2f" % [
						sideways(0, SPOT), along(0, SPOT), sideways(1, PLAIN)])
				check("the ice turns steering off", m0.no_steer_time > 0.0)
				check("leaning does nothing on the ice", absf(sideways(0, SPOT)) < 0.15)
				check("leaning turns a marble on plain lane", sideways(1, PLAIN) > 0.4)
				check("the ice keeps it sliding (no slow-down)", along(0, SPOT) >= _start_speed - 0.1)
				check("SLIP! counted this visit", ice._on.has(m0))
				_hold = 0
				_step = 2
		2:
			# Off the ice: steering comes back once it's slid clear.
			if _hold == 0:
				var m0: Marble = game.marbles[0]
				m0.global_position = game.builder.lane_xform(PLAIN + Vector2(0, -4), 0.0, 0.32).origin
			_hold += 1
			if _hold == 40:
				check("steering comes back off the ice", (game.marbles[0] as Marble).no_steer_time <= 0.0)
				check("the ice forgets marbles that left", not ice._on.has(game.marbles[0]))
				return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
