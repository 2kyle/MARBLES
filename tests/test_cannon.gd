extends SceneTree
## Checks the Cannon piece: it's in the draft pool and chaos crates, it
## fits the lane, swallows a marble that rolls into it, holds it for the
## fuse, then fires it the way it points (a sideways one clears the wall
## and earns TRAPPED!). One marble at a time, one shot each per frame, and
## a guest's copy never grabs marbles itself.
##   godot --headless --fixed-fps 120 --script res://tests/test_cannon.gd

var game: Node
var ahead: Cannon   # points down the lane
var side: Cannon    # points across it
var _fails := 0
var _step := 0
var _ticks := 0
var _hold := 0
var _start_d := 0.0
var _top := 0.0
const SPOT := Vector2(0, -8)
const SIDE_SPOT := Vector2(0, -20)


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	check("in the draft pool", "cannon" in PieceCatalog.ids())
	check("chaos crates can drop one", "cannon" in ChaosCrate.pieces())
	check("its floor arrow shows the aim", PieceCatalog.aimed("cannon"))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Put marble `p` just behind `spot`, rolling down the lane at it.
func launch(p: int, spot: Vector2, back := 1.6) -> void:
	var m: Marble = game.marbles[p]
	var f: Transform3D = game.builder.lane_xform(spot + Vector2(0, back), 0.0, 0.32)
	m.global_position = f.origin
	m.linear_velocity = -f.basis.z * 3.0
	m.angular_velocity = Vector3.ZERO


## Park marble `p` out of the way, back by the start.
func park(p: int) -> void:
	launch(p, Vector2(0, -2), 0.0)
	(game.marbles[p] as Marble).freeze = true


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 40:
		check("finished in time (step %d)" % _step, false)
		return _done()
	var a: Marble = game.marbles[0] if game.marbles.size() > 0 else null
	match _step:
		0:
			if game.state == game.State.MENU:
				game._on_play_requested()
			if game.state == game.State.WAITING:
				game.auto_how_to_play = false
				game.settings.strike_replay = false
				check("placed, aimed down the lane", game.builder.place("cannon", SPOT, 0.0, 1))   # P2's
				ahead = game.builder.last_placed
				check("placed, aimed across it", game.builder.place("cannon", SIDE_SPOT, 90.0, 1))
				side = game.builder.last_placed
				game._prepare_roll()
				game._release_marbles()
				_step = 1
		1:
			_hold += 1
			if _hold == 3:
				park(1)
				launch(0, SPOT)
			if _hold > 3 and ahead._loaded == a:
				check("swallows a marble that rolls in", true)
				check("the marble sits in the barrel", a.freeze and a.global_position.distance_to(ahead.seat()) < 0.05)
				# A second marble arrives while it's busy.
				(game.marbles[1] as Marble).freeze = false
				launch(1, SPOT)
				_hold = 0
				_step = 2
		2:
			_hold += 1
			if _hold == 40:
				check("still fizzing part way through the fuse", ahead._loaded == a and a.freeze)
				check("holds one marble at a time", not ahead._fired.has(game.marbles[1]))
				park(1)
			if ahead._loaded == null:
				check("fires when the fuse runs out", absf(_hold / 120.0 - Cannon.FUSE_TIME) < 0.05)
				var v := a.linear_velocity
				check("fired the way it points", not a.freeze and v.normalized().dot(ahead.shot().normalized()) > 0.99)
				check("fired hard", v.length() > 8.0)
				_start_d = game.track.distance_of(a.global_position)
				_top = 0.0
				_hold = 0
				_step = 3
		3:
			_hold += 1
			var d: float = game.track.distance_of(a.global_position)
			_top = maxf(_top, a.global_position.y - game.track.world_frame_at(d).origin.y)
			if _hold == 90:
				print("  flew %.1f m down the lane, %.1f m up" % [d - _start_d, _top])
				check("a flying shortcut", d - _start_d > 4.0 and _top > 1.2)
				# Same marble again: this time it's just an obstacle.
				launch(0, SPOT)
				_hold = 0
				_step = 4
		4:
			_hold += 1
			if _hold == 60:
				check("one shot per marble per frame", ahead._loaded == null and not a.freeze)
				launch(0, SIDE_SPOT)
				_hold = 0
				_step = 5
		5:
			if a.out:
				check("aimed sideways, it clears the wall", true)
				check("P2 gets the TRAPPED! point", a.trapped_by == 1)
				# A guest's copy leaves the marbles to the host.
				Trapdoor.sync(true, 1.0, true)
				game.set_physics_process(false)
				var b: Marble = game.marbles[1]
				b.freeze = false
				launch(1, SPOT)
				_hold = 0
				_step = 6
		6:
			_hold += 1
			var b: Marble = game.marbles[1]
			if _hold == 60:
				check("a guest's cannon doesn't grab marbles", not b.freeze and ahead._loaded == null)
				# The host puts one in the barrel...
				b.freeze = true
				b.global_position = ahead.seat()
			if _hold == 130:
				check("a guest sees the fuse fizz", ahead._loaded == b)
				b.global_position = ahead.seat() + ahead.shot() * 0.2
			if _hold == 140:
				check("a guest sees the BOOM!", ahead._loaded == null and ahead._kick > 0.0)
				Trapdoor.sync(false, 0.0, false)
				_hold = 0
				_step = 7
		7:
			_hold += 1
			if _hold == 3:
				check("everyone gets a new go next frame", ahead._fired.is_empty() and side._fired.is_empty())
				return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
