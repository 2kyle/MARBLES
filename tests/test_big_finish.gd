extends SceneTree
## Checks the BIG FINISH (Settings > BIG FINISH): in the last frame of a
## match every point counts double, the scoreboard and coins agree, pins
## are still counted as real pins, and it stays out of the DAILY CHALLENGE.
##   godot --headless --fixed-fps 120 --script res://tests/test_big_finish.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved := {}


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for key in ["strike_replay", "too_easy", "golden_pin", "wild_frames", "big_finish"]:
		_saved[key] = game.settings.get(key)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The rule on its own, no game needed.
func _rules() -> void:
	check("only the last frame", Scoring.is_big_finish(5, 5) \
			and not Scoring.is_big_finish(4, 5) and not Scoring.is_big_finish(1, 5))
	check("not with the switch off", not Scoring.is_big_finish(5, 5, false))
	check("not in a one-frame match", not Scoring.is_big_finish(1, 1))
	# P1: 2 pins + 3 race. P2: 1 pin + the gold one's 3.
	var r := Scoring.score_frame(2, [0], [0, 0, 1], -1)
	Scoring.apply_gold(r, 1, 1)
	var before: Array = r.points.duplicate()
	Scoring.apply_big_finish(r)
	check("every point doubled %s to %s" % [before, r.points],
			r.points == [before[0] * 2, before[1] * 2] and before == [5, 4])
	check("the extra is noted", r.double == before)
	check("pins are still the real pins", r.pins == [2, 1])
	for p in 2:
		var sum := 0
		for c in PointsBars.breakdown(r, p):
			sum += c.points
		check("P%d's bar has a DOUBLE chunk and adds up" % (p + 1), sum == r.points[p] \
				and PointsBars.breakdown(r, p).any(func(c): return c.label == "DOUBLE") \
				and not PointsBars.breakdown(r, p).any(func(c): return c.key == "other"))
	r = Scoring.score_frame(2, [], [], -1)
	Scoring.apply_big_finish(r)
	check("nobody arrived: still nothing", r.points == [0, 0])


## Score frame `f` with P1 alone at the pins (so P1 gets the race bonus).
func score(f: int) -> Dictionary:
	game.frame = f
	game._prepare_roll()
	game._release_marbles()
	game.arrival_order.clear()
	game.arrival_order.append(0)
	game._finish_frame()
	return game.last_result


func board() -> String:
	game.hud._fill_board(game)
	return game.hud._board_lines.text


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 60:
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
				check("on by default", GameSettings.new().big_finish)
				for key in ["strike_replay", "too_easy", "golden_pin", "wild_frames"]:
					game.settings.set(key, false)
				game.settings.big_finish = true
				game.frames_per_match = 5
				game.frame = 5
				game._prepare_roll()
				game._start_draft()
				_wait = 5
				_step = 1
		1:
			check("the splash plays as the draft starts", is_instance_valid(game.hud._wild_splash) \
					and game.hud._wild_shown.begins_with("5|"))
			check("the badge says POINTS x2", game.hud._badge.text.contains("POINTS x2"))
			game.totals.fill(0)
			game.frame_points.clear()
			game._reset_match_coins()
			var r := score(4)
			check("frame 4 of 5 is normal", not r.has("double") and r.points[0] == Scoring.RACE_BONUS[0])
			check("the scoreboard says it's coming", board().contains("BIG FINISH"))
			r = score(5)
			var full: int = Scoring.RACE_BONUS[0] * 2
			check("frame 5 counts double", r.points[0] == full)
			check("the match total has it", game.totals[0] == Scoring.RACE_BONUS[0] + full)
			check("it pays coins like any bonus", game.match_bonus[0] == game.totals[0])
			check("the scoreboard line says so", game.hud._frame_summary(game).contains("big finish +3"))
			# Everyone who watches a new match sees the splash again.
			game.frame = 1
			game._prepare_roll()
			game._start_draft()
			_wait = 5
			_step = 2
		2:
			check("a new match can splash again", game.hud._wild_shown == "")
			check("no POINTS x2 in frame 1", not game.hud._badge.text.contains("x2"))
			game.daily_on = true
			check("never in the daily challenge", not game.is_big_finish(5))
			game.daily_on = false
			game.settings.big_finish = false
			check("switched off: a normal last frame", not score(5).has("double"))
			return _done()
	return false


func _done() -> bool:
	for key in _saved:
		game.settings.set(key, _saved[key])
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
