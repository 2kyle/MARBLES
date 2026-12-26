extends SceneTree
## Checks the Trapdoor piece: its open/shut timing on its own, then in the
## game: a marble sitting on it while it's shut stays in, the doors drop and
## the marble falls in (P2 placed it, so P2 gets the knock-out), a marble
## hopping high over the open doors is safe, an online guest's copy only
## shows the doors (the host decides who falls), and the doors follow the
## roll's clock.
##   godot --headless --fixed-fps 120 --script res://tests/test_trapdoor.gd

const FixedTrack := preload("res://tests/fixed_track.gd")

var game: Node
var door: Trapdoor
var _fails := 0
var _step := 0
var _ticks := 0
var _hold := 0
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
	check("shut at the start of the cycle", Trapdoor.openness(0.0) == 0.0)
	check("still shut while the lamps warn", Trapdoor.openness(Trapdoor.WARN_AT + 0.1) == 0.0)
	check("half open mid-swing", is_equal_approx(Trapdoor.openness(Trapdoor.OPEN_AT + Trapdoor.SWING / 2.0), 0.5))
	check("wide open", Trapdoor.openness(Trapdoor.OPEN_AT + Trapdoor.SWING + 0.05) == 1.0)
	check("shut again at the end", Trapdoor.openness(Trapdoor.PERIOD - 0.001) < 0.01)
	check("in the draft pool", "trapdoor" in PieceCatalog.ids())
	check("chaos crates can drop one", "trapdoor" in ChaosCrate.pieces())


## A roll time when `door` is wide open (or, with open = false, shut).
func time_when(is_open: bool) -> float:
	var want := Trapdoor.OPEN_AT + Trapdoor.SWING + 0.15 if is_open else 0.3
	var off := door.phase_at(0.0)
	return fposmod(want - off, Trapdoor.PERIOD) + Trapdoor.PERIOD


## Hold marble `p` on the trapdoor, `up` metres above the lane.
func hold_on(p: int, up := 0.35) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = game.builder.lane_xform(SPOT, 0.0, up).origin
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
				check("trapdoor placed", game.builder.place("trapdoor", SPOT, 0.0, 1))   # P2's
				door = game.builder.last_placed
				check("footprint fits a lane", game.builder.footprint("trapdoor").h.x < 1.5)
				game._prepare_roll()
				game._release_marbles()
				game._roll_time = time_when(false)
				_hold = 0
				_step = 1
		1:
			# Shut: P1 sits on it and nothing happens.
			hold_on(0)
			_hold += 1
			if _hold >= 20:
				check("doors shut", not door.is_open())
				check("a marble on shut doors stays in", not game.marbles[0].out)
				game._roll_time = time_when(true)
				_hold = 0
				_step = 2
		2:
			# Open: P1 falls in; P2 (if any) hops high over it and is safe.
			hold_on(0)
			if game.marbles.size() > 1:
				hold_on(1, 2.5)
			_hold += 1
			if _hold >= 20:
				var m0: Marble = game.marbles[0]
				check("doors open", door.is_open())
				check("the lamps warn first", door.dangerous())
				check("P1 fell through the trapdoor", m0.out)
				check("P2 gets the knock-out (+2)", m0.knocked_out_by == 1)
				if game.marbles.size() > 1:
					check("hopping high over the hole is safe", not game.marbles[1].out)
				_step = 3
		3:
			# An online guest's copy: doors open, but nobody is knocked out
			# (the host's snapshot says who fell).
			var m1: Marble = game.marbles[game.marbles.size() - 1]
			if not m1.out:
				m1.global_position = game.builder.lane_xform(SPOT, 0.0, 0.35).origin
				Trapdoor.sync(true, game._roll_time, true)
				door._physics_process(0.0)
				check("a guest's trapdoor drops nobody", not m1.out)
			Trapdoor.sync(true, game._roll_time, false)
			# The doors follow the roll clock: jump it and they jump too.
			game._roll_time = time_when(false)
			_hold = 0
			_step = 4
		4:
			_hold += 1
			if _hold >= 3:
				check("doors follow the roll clock", not door.is_open())
				return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
