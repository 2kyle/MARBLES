extends SceneTree
## Checks the CROWN BOUNTY (Settings > CROWN BOUNTY): the player in the lead
## wears a crown from frame 2 (nobody while it's tied), a rival whose piece
## traps or knocks them out gets +2, falling off alone pays nobody, and the
## switch and the DAILY CHALLENGE turn it off.
##   godot --headless --fixed-fps 120 --script res://tests/test_crown_bounty.gd

const KEYS := ["strike_replay", "too_easy", "golden_pin", "wild_frames", "big_finish", "crown_bounty"]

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


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Picking and scoring on their own, no game needed.
func _rules() -> void:
	check("the leader wears it", CrownBounty.pick([3, 9, 4], 2) == 1)
	check("not in frame 1", CrownBounty.pick([3, 9, 4], 1) == -1)
	check("tied lead: nobody", CrownBounty.pick([9, 9, 4], 2) == -1)
	check("no points yet: nobody", CrownBounty.pick([0, 0], 2) == -1)
	check("on your own: nobody", CrownBounty.pick([9], 2) == -1)
	check("switched off: nobody", CrownBounty.pick([3, 9], 2, false) == -1)

	var r := Scoring.score_frame(2, [1], [1, 1], -1, [], [1])
	var before: Array = r.points.duplicate()
	check("P2 gets the bounty", Scoring.apply_bounty(r, 1, 1))
	check("+2 for P2 only", r.bounty == [0, 2] and r.points == [before[0], before[1] + 2])
	var sum := 0
	for c in PointsBars.breakdown(r, 1):
		sum += c.points
	check("the bars have a CROWN chunk and add up", sum == r.points[1] \
			and PointsBars.breakdown(r, 1).any(func(c): return c.label == "CROWN"))
	r = Scoring.score_frame(2, [1], [], -1)
	check("nobody's piece: no points", not Scoring.apply_bounty(r, -1, 1) and r.bounty == [0, 0])
	r = Scoring.score_frame(2, [], [], -1)
	check("nobody arrived: still nothing", not Scoring.apply_bounty(r, 0, 0) and r.points == [0, 0])


func start_roll(totals: Array, frame := 2) -> void:
	game.frame = frame
	for p in game.totals.size():
		game.totals[p] = totals[p] if p < totals.size() else 0
	game._prepare_roll()
	game._release_marbles()


## Drop marble `p` below the track (as if it rolled off the edge).
func drop(p: int) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = Vector3(m.global_position.x, game.out_of_bounds_y - 1.0, m.global_position.z)


## P2 reaches the pins and the frame ends.
func finish() -> Dictionary:
	game.arrival_order.clear()
	game.arrival_order.append(1)
	game._finish_frame()
	return game.last_result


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
				for key in KEYS:
					_saved[key] = game.settings.get(key)
					game.settings.set(key, false)
				check("on by default", GameSettings.new().crown_bounty)
				game.settings.crown_bounty = true
				game.auto_how_to_play = false
				game.frames_per_match = 20
				check("at least two players", game.player_count >= 2)
				start_roll([9, 2], 1)
				check("frame 1: no crown", game.crown_player == -1 and not game.marbles[0].crowned)
				start_roll([9, 2])
				check("P1 leads and wears it", game.crown_player == 0 and game.marbles[0].crowned)
				check("only P1", not game.marbles[1].crowned)
				_wait = 5
				_step = 1
		1:
			var m: Marble = game.marbles[0]
			check("the crown floats over the ball", m._crown != null and m._crown.visible \
					and m._crown.global_position.y > m.global_position.y)
			# P2's piece touched it a moment ago, and it falls off: a trap.
			game.traps.touch(0, 1, game._roll_time)
			drop(0)
			_wait = 5
			_step = 2
		2:
			check("trapped: P2 has the bounty", game.bounty_player == 1)
			check("the crown is gone", not game.marbles[0]._crown.visible)
			var before: int = game.totals[1]
			var r := finish()
			check("P2 scores +2 on top of the trap", r.bounty[1] == 2 and r.traps[1] == 1 and r.bounty[0] == 0)
			check("the match total has it", game.totals[1] - before == r.points[1])
			check("it pays coins like any bonus", game.coins_earned[1] == r.points[1])
			check("the scoreboard line says so", game.hud._frame_summary(game).contains("crown +2"))
			# A knockout (gutter cut or trapdoor) counts too.
			start_roll([9, 2])
			game.marbles[0].knock_out(1)
			_wait = 5
			_step = 3
		3:
			check("knocked out: P2 has the bounty", game.bounty_player == 1)
			var r := finish()
			check("+2 on top of the knockout", r.bounty[1] == 2 and r.knockouts[1] == 2)
			# Falling off with nobody's help pays nobody, nor does your own piece.
			start_roll([9, 2])
			drop(0)
			_wait = 5
			_step = 4
		4:
			check("fell off alone: no bounty", game.marbles[0].out and game.bounty_player == -1)
			check("and no points for it", finish().bounty.max() == 0)
			start_roll([9, 2])
			game.marbles[0].knock_out(0)
			_wait = 5
			_step = 5
		5:
			check("your own piece: no bounty", game.bounty_player == -1)
			# Someone who isn't the leader goes out: no bounty either.
			start_roll([9, 2])
			game.marbles[1].knock_out(0)
			_wait = 5
			_step = 6
		6:
			check("not the leader: no bounty", game.marbles[1].out and game.bounty_player == -1)
			# The BIG FINISH doubles it with everything else.
			game.settings.big_finish = true
			start_roll([9, 2], game.frames_per_match - 1)
			game.frame = game.frames_per_match
			game.marbles[0].knock_out(1)
			_wait = 5
			_step = 7
		7:
			game.arrival_order.clear()
			game.arrival_order.append(1)
			var r := Scoring.score_frame(2, [1], [], -1, [1])
			Scoring.apply_bounty(r, game.bounty_player, 1)
			var single: int = r.points[1]
			Scoring.apply_big_finish(r)
			check("the BIG FINISH doubles it", r.points[1] == single * 2 and single >= 4)
			game.daily_on = true
			check("not in the DAILY CHALLENGE", game.crown_for(5) == -1)
			game.daily_on = false
			check("a tie: nobody wears it", _tied())
			game.settings.crown_bounty = false
			start_roll([9, 2])
			check("switched off: no crown", game.crown_player == -1 and not game.marbles[0].crowned)
			return _done()
	return false


func _tied() -> bool:
	start_roll([9, 9])
	return game.crown_player == -1


func _done() -> bool:
	for key in _saved:
		game.settings.set(key, _saved[key])
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
