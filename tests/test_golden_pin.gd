extends SceneTree
## Checks the GOLDEN PIN (Settings > GOLDEN PIN): one pin a frame is gold
## (never the front one, the same one for the same track), whoever knocks it
## down gets +3, it works with GIANT PINS, and the switch turns it off.
##   godot --headless --fixed-fps 120 --script res://tests/test_golden_pin.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved := {}
var _fell := []


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for key in ["strike_replay", "too_easy", "golden_pin"]:
		_saved[key] = game.settings.get(key)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Picking and scoring on their own, no game needed.
func _rules() -> void:
	var seen := {}
	var in_range := true
	for f in 200:
		var i := GoldenPin.pick(1234, f, 28)
		seen[i] = true
		in_range = in_range and i >= 1 and i < 28
	check("always a pin in the rack, never the front one", in_range)
	check("it moves around (%d different pins)" % seen.size(), seen.size() > 15)
	check("same track and frame, same pin", GoldenPin.pick(77, 4, 28) == GoldenPin.pick(77, 4, 28))
	check("switched off: none", GoldenPin.pick(77, 4, 28, false) == -1)

	var r := Scoring.score_frame(2, [0], [0, 0, 1], -1)
	var before: Array = r.points.duplicate()
	check("P2 gets it", Scoring.apply_gold(r, 1, 1))
	check("+3 for P2 only", r.gold == [0, 3] and r.points == [before[0], before[1] + 3])
	check("pins are still counted as pins", r.pins == [2, 1])
	var sum := 0
	for c in PointsBars.breakdown(r, 1):
		sum += c.points
	check("the bars have a GOLD chunk and add up", sum == r.points[1] \
			and PointsBars.breakdown(r, 1).any(func(c): return c.label == "GOLD"))
	r = Scoring.score_frame(2, [0], [0], -1)
	check("nobody hit it: no points", not Scoring.apply_gold(r, -1, 1) and r.gold == [0, 0])
	r = Scoring.score_frame(2, [], [], -1)
	check("nobody arrived: still nothing", not Scoring.apply_gold(r, 0, 0) and r.points == [0, 0])


func golden_pins() -> Array:
	return game.rack.pins.filter(func(p): return p.golden)


func start_roll() -> void:
	game._prepare_roll()
	game._release_marbles()


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 90:
		check("finished in time", false)
		return _done()
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			if game.state == game.State.MENU:
				game._on_play_requested()
			if game.state == game.State.WAITING:
				game.auto_how_to_play = false
				game.frames_per_match = 20
				check("on by default", GameSettings.new().golden_pin)
				game.settings.golden_pin = true
				game.settings.strike_replay = false
				game.settings.too_easy = false
				game.rack.gold_fell.connect(func(id, _at): _fell.append(id))
				start_roll()
				check("one golden pin in the rack", golden_pins().size() == 1)
				check("it's the one that was picked", game.rack.pins[game.rack.golden].golden)
				var pin: Pin = golden_pins()[0]
				check("painted gold", (pin.get_node("Looks/Body") as MeshInstance3D).material_override == GoldenPin.material())
				check("+3 floats over it", pin._gold_tag != null and pin._gold_tag.visible)
				_wait = 60
				_step = 1
		1:
			# P2 knocks just the golden pin down.
			var pin: Pin = golden_pins()[0]
			check("nobody has it yet", game.rack.gold_credit() == -1)
			for p in game.rack.pins:
				p.freeze = p != pin
				p.collision_layer = 0
			pin.credited_to = 1
			pin.global_transform = Transform3D(pin.global_basis.rotated(Vector3.RIGHT, PI / 2), pin.global_position)
			_wait = 30
			_step = 2
		2:
			check("the rack says P2 got it", _fell == [1] and game.rack.gold_credit() == 1)
			check("the +3 tag is gone", not golden_pins()[0]._gold_tag.visible)
			game.arrival_order.clear()
			game.arrival_order.append(1)
			var before: int = game.totals[1]
			game._finish_frame()
			var r: Dictionary = game.last_result
			check("the frame gives P2 +3 " + str(r.points), r.gold[1] == GoldenPin.WORTH and r.gold[0] == 0)
			check("the match total has it", game.totals[1] - before == r.points[1])
			check("it pays coins like any bonus", game.coins_earned[1] == r.points[1])
			check("the scoreboard line says so", game.hud._frame_summary(game).contains("gold pin +3"))
			# GIANT PINS (frame 3 may bend any rule, so ask the rack itself).
			game.rack.giant = true
			game.rack.golden = GoldenPin.pick(5, 3, game.rack.next_count())
			game.rack.reset()
			check("GIANT PINS: one golden pin too", game.rack.pin_count() == 10 and golden_pins().size() == 1)
			game.settings.golden_pin = false
			start_roll()
			check("switched off: no golden pin", golden_pins().is_empty())
			return _done()
	return false


func _done() -> bool:
	for key in _saved:
		game.settings.set(key, _saved[key])
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
