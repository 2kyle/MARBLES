extends SceneTree
## Checks the SKEE-JUMP extras: a perfect 300 pays 30 coins, is saved as
## the player's best and unlocks PERFECT 300; a worse game later doesn't
## replace the best; the HIGH SCORES board lists each player's best game,
## best first (top 4 only); and a 0 says SHORT! or OVER! by where it landed.
## Then it rolls a real ball off the kicker, to check the machine still
## scores marbles on its own. Your saved coins and scores are put back after.
##   godot --headless --fixed-fps 120 --script res://tests/test_skee_jump.gd

var game: Node
var _fails := 0
var _t := 0
var _saved: Array = []
var _real_balls := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	Achievements.reset()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _process(_d: float) -> bool:
	_t += 1
	if _t == 3:
		# Keep this computer's save as it was (put back in _done).
		for seat in game.profiles.seats:
			_saved.append(seat.duplicate(true))
			seat.skee_best = 0
		game.settings.player_count = 2
		game._enter_hub()
	if _t == 10:
		_games()
	if _t == 12:
		_roll_real_ball()
	if _t > 12 and (_real_balls > 0 or _t > 120 * 8):
		check("a real ball rolled off the kicker gets scored", _real_balls > 0)
		return _done()
	return false


func _games() -> void:
	var skee: SkeeJump = game.hub.sports.skee
	var p1: Marble = game.hub.marbles[0]
	var p2: Marble = game.hub.marbles[1]
	var prof := game.profiles as Profiles
	check("the HIGH SCORES board starts empty", skee.scores_text().contains("Roll a game"))

	# P1: three balls in the 100 strip.
	var coins := prof.coins(0)
	for k in 3:
		skee._score(p1, 3.6)
	check("a perfect game pays 30 coins", prof.coins(0) == coins + 30)
	check("it's saved as P1's best", prof.skee_best(0) == 300)
	check("it unlocks PERFECT 300", Achievements.has("PERFECT_300"))
	check("the HIGH SCORES board shows it", skee.scores_text().contains("1. P1  300"))
	check("the machine's BEST shows it", skee._board.text.contains("BEST 300"))

	# P2: a 30, a 50 and one that falls short.
	for past in [2.2, 2.9, 0.2]:
		skee._score(p2, past)
	check("P2's 80 is saved", prof.skee_best(1) == 80)
	check("P2 is second on the board", skee.scores_text().contains("2. P2  80"))
	check("an 80 isn't PERFECT", prof.skee_best(1) < SkeeJump.PERFECT)

	# P1 again, worse: the best stays.
	for k in 3:
		skee._score(p1, 1.0)
	check("a worse game doesn't replace the best", prof.skee_best(0) == 300)

	# The board keeps the best four, best first.
	skee.show_scores([["A", 40], ["B", 250], ["C", 0], ["D", 90], ["E", 10], ["F", 120]])
	var text := skee.scores_text()
	check("board sorts best first", text.find("1. B  250") >= 0 and text.find("2. F  120") > text.find("1. B"))
	check("board lists only the top 4", text.contains("4. A  40") and not text.contains("E  10"))
	check("players with no game yet are left off", not text.contains("C  0"))

	# SHORT! or OVER! for a 0.
	check("landing before the bands is SHORT", skee._short_landing(skee.to_global(Vector3(SkeeJump.KICK_TO - 0.3, 0, 0))))
	check("landing in the back net is OVER", not skee._short_landing(skee.to_global(Vector3(SkeeJump.KICK_TO - 4.2, 0, 0))))


func _roll_real_ball() -> void:
	var skee: SkeeJump = game.hub.sports.skee
	var m: Marble = game.hub.marbles[0]
	skee.ball_scored.connect(func(_p, _pts, _b, _s, _at): _real_balls += 1)
	m.global_position = skee.start_point() + skee.global_basis.x * -3.0
	m.linear_velocity = -skee.global_basis.x * 8.0
	m.angular_velocity = Vector3.ZERO


func _done() -> bool:
	for i in _saved.size():
		game.profiles.seats[i] = _saved[i]
	game.profiles.save_to_disk()
	Achievements.reset()
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
