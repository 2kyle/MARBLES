extends SceneTree
## Checks the TOO EASY! rule (Settings > TOO EASY!): when every marble
## reaches the pins and every pin falls, nobody gets the +5 sweep bonus and
## a big TOO EASY! stamp shows. If a marble didn't make it (or a pin is
## still standing), or the switch is off, scoring is normal.
##   godot --headless --fixed-fps 120 --script res://tests/test_too_easy.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved_replay := true
var _saved_too_easy := true
var _saved_gold := true


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_saved_replay = game.settings.strike_replay
	_saved_too_easy = game.settings.too_easy
	game.settings.strike_replay = false   # straight to the result
	_saved_gold = game.settings.golden_pin
	game.settings.golden_pin = false      # (it has its own test)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The rule on its own, no game needed.
func _rules() -> void:
	# Two marbles, both made it, all pins down, P1 swept.
	var r := Scoring.score_frame(2, [0, 1], [0, 0, 1, 0], 0)
	check("normal: the sweeper gets +5", r.sweep[0] == Scoring.SWEEP_BONUS)
	check("rule kicks in", Scoring.apply_too_easy(r, 2, 2, 0))
	check("too easy: no sweep bonus", r.sweep == [0, 0])
	check("too easy: points are just the pins", r.points == [3, 1])
	check("too easy: flagged for the stamp", r.get("too_easy", false))
	check("too easy: the scoreboard says so", r.note.begins_with("TOO EASY!"))

	r = Scoring.score_frame(2, [0], [0, 0, 0, 0], 0)
	check("a marble didn't make it: no rule", not Scoring.apply_too_easy(r, 2, 1, 0))
	check("a marble didn't make it: sweep +5 kept", r.sweep[0] == Scoring.SWEEP_BONUS)
	check("not flagged", not r.get("too_easy", false))

	r = Scoring.score_frame(2, [0, 1], [0, 0, 1], -1)
	check("a pin still standing: no rule", not Scoring.apply_too_easy(r, 2, 2, 1))

	r = Scoring.score_frame(1, [0], [0, 0, 0], 0)
	check("one marble alone: no rule", not Scoring.apply_too_easy(r, 1, 1, 0))
	check("one marble alone: sweep +5 kept", r.points[0] == 3 + Scoring.SWEEP_BONUS)


## Start a roll straight away (no draft or build) on a fresh rack.
func start_roll() -> void:
	game.settings.strike_replay = false   # straight to the result
	game.hud._strike_left = 0.0
	if game.hud._too_easy != null:
		game.hud._too_easy.visible = false
	game._prepare_roll()
	game._release_marbles()


## Knock every pin flat, all credited to P1.
func knock_all_pins() -> void:
	for pin in game.rack.pins:
		pin.credited_to = 0
		var t: Transform3D = pin.global_transform
		pin.global_transform = Transform3D(t.basis.rotated(Vector3.RIGHT, PI / 2), t.origin + Vector3(0, -0.3, 0))
		pin.linear_velocity = Vector3(0, 0, -1)


## Pretend the first `count` marbles reached the pins and P1 swept.
func arrive(count: int) -> void:
	game.arrival_order.clear()
	for p in count:
		game.arrival_order.append(p)
	game.sweep_player = 0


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
				check("on by default", GameSettings.new().too_easy)
				check("at least two marbles", game.player_count >= 2)
				game.settings.too_easy = true
				start_roll()
				_wait = 60
				_step = 1
		1:
			knock_all_pins()
			_wait = 120 * 2   # let the pins notice they're down
			_step = 2
		2:
			check("all pins down", game.rack.standing_count() == 0)
			arrive(game.player_count)
			game._finish_frame()
			var r: Dictionary = game.last_result
			check("game: straight to the scores", game.state == game.State.RESULTS)
			check("game: TOO EASY! flagged", r.get("too_easy", false))
			check("game: nobody gets the sweep bonus", r.sweep.max() == 0)
			check("game: totals have no bonus", game.totals[0] == game.rack.pin_count())
			check("game: TOO EASY! stamp shows", game.hud.too_easy_showing())
			check("game: no STRIKE! banner on top of it",
					game.hud._strike == null or not game.hud._strike.visible)
			check("game: the scores wait for the stamp", game.hud.strike_showing())
			check("game: scoreboard line says TOO EASY!",
					game.hud._frame_summary(game).contains("TOO EASY!"))
			# Not everyone made it: normal scoring.
			start_roll()
			_wait = 60
			_step = 3
		3:
			knock_all_pins()
			_wait = 120 * 2
			_step = 4
		4:
			arrive(game.player_count - 1)
			game._finish_frame()
			var r: Dictionary = game.last_result
			check("one short: not too easy", not r.get("too_easy", false))
			check("one short: sweep +5", r.sweep[0] == Scoring.SWEEP_BONUS)
			check("one short: no stamp", not game.hud.too_easy_showing())
			check("one short: STRIKE! instead", game.hud._strike != null and game.hud._strike.visible)
			# Switched off: everyone made it, but normal scoring.
			game.settings.too_easy = false
			start_roll()
			_wait = 60
			_step = 5
		5:
			knock_all_pins()
			_wait = 120 * 2
			_step = 6
		6:
			arrive(game.player_count)
			game._finish_frame()
			var r: Dictionary = game.last_result
			check("switched off: not too easy", not r.get("too_easy", false))
			check("switched off: sweep +5", r.sweep[0] == Scoring.SWEEP_BONUS)
			check("switched off: no stamp", not game.hud.too_easy_showing())
			return _done()
	return false


func _done() -> bool:
	game.settings.strike_replay = _saved_replay
	game.settings.too_easy = _saved_too_easy
	game.settings.golden_pin = _saved_gold
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
