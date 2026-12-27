extends SceneTree
## Checks bots steer round pieces they spot, and that bots who didn't spot
## one back out and go round instead of sitting there until they're rescued.
##   godot --headless --fixed-fps 120 --script res://tests/test_bot_dodge.gd

## A long straight lane, one bend, then the pins, so nothing else is in
## the way of the piece.
const LANE := [{"len": 40.0, "turn": 0.0, "grade": 0.25},
		{"len": 14.0, "turn": 60.0, "grade": 0.22}]
## [piece, across, angle]: pieces that used to trap bots.
const TRAPS := [["angled_rail", -1.0, 0.0], ["curve", 0.0, 90.0],
		["drop_step", -0.7, 180.0], ["pop_bumper", 0.0, 0.0]]
const PAST := 18.0   # metres down the track that count as "got past it"

var game: Node
var _fails := 0
var _ticks := 0
var _case := -1
var _done := {}      # player -> true once past the piece (or out)
var _last_time := {} # player -> Marble.best_time, to notice a rescue
var _rescues := 0
var _past := 0


func _initialize() -> void:
	# Keep test achievements out of the real save file.
	Achievements.save_path = "user://test_achievements.cfg"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks < 3:
		return false
	if _ticks == 3:
		game.settings.player_count = 1
		game.settings.bot_count = 3
		game.settings.bot_level = 1
		game.settings.wild_frames = false
		game._on_play_requested()
		game.seat_kinds[0] = game.Seat.BOT
		game.bots[0] = game._new_bot(0)
		for p in 4:
			game.bots[p]._rng.seed = 100 + p
		game._set_arena("beach", [TrackGen.START.duplicate()] + LANE + [TrackGen.FINISH.duplicate()],
				Vector2.ZERO, 6.0)
		_check_clear_way()
		_next_case()
		return false
	if game.state != game.State.ROLLING:
		return _ticks > 120 * 200 and _finish()
	for m: Marble in game.marbles:
		var p := m.player_id
		# Nobody spots the piece, so they all have to get themselves out.
		for piece in game.builder.placed:
			game.bots[p]._spotted[piece.node] = false
		if _done.has(p):
			continue
		if m.best_time > _last_time.get(p, 0.0) + game.rescue_time - 1.0:
			_rescues += 1
			print("      P%d had to be rescued from %s" % [p + 1, TRAPS[_case]])
		_last_time[p] = m.best_time
		if m.out:
			_done[p] = true
		elif game.track.distance_of(m.global_position) > PAST:
			_done[p] = true
			_past += 1
	if _done.size() == 4:
		if _case + 1 >= TRAPS.size():
			return _finish()
		_next_case()
	return false


## Put one piece on the lane; returns its entry in builder.placed.
func _put(id: String, across: float, angle: float) -> Dictionary:
	var b: CourseBuilder = game.builder
	b.clear()
	var spot = b.nearest_free(id, b.clamp_piece(id, Vector2(across, -10.0), angle), angle)
	if spot == null or not b.place(id, spot, angle, -1):
		check("%s fits on the test lane" % id, false)
		return {}
	return b.placed[0]


func _next_case() -> void:
	_case += 1
	_done.clear()
	_last_time.clear()
	var c: Array = TRAPS[_case]
	_put(c[0], c[1], c[2])
	game.frame = 1
	game._prepare_roll()
	game._start_countdown()
	game._countdown = 0.05


func _check_clear_way() -> void:
	var bot: MarbleBot = game.bots[1]
	game.builder.clear()
	check("an empty lane: aim for the middle", bot._clear_way(game, 4.0, 14.0, 0.8) == 0.0)
	var post := _put("bumper_post", 0.0, 0.0)
	bot._spotted = {post.node: true}
	var right := bot._clear_way(game, 6.0, 14.0, 0.2)
	var left := bot._clear_way(game, 6.0, 14.0, -0.2)
	check("a post it spotted: round the near side (%.1f and %.1f)" % [left, right], right > 0.4 and left < -0.4)
	check("the way round stays on the lane", maxf(absf(left), absf(right)) < game.track.half_width_at(10.0) - 0.3)
	bot._spotted = {post.node: false}
	check("a post it missed: straight on", bot._clear_way(game, 6.0, 14.0, 0.2) == 0.0)
	check("a post it already passed doesn't matter", bot._clear_way(game, 13.0, 20.0, 0.2, true) == 0.0)
	check("a ramp facing the right way is worth rolling over", not bot._in_the_way(_put("ramp_jump", 0.0, 0.0)))
	check("a ramp turned round is a wall", bot._in_the_way(_put("ramp_jump", 0.0, 180.0)))
	check("a booster isn't in the way", not bot._in_the_way(_put("booster_pad", 0.0, 0.0)))
	var better := true
	for i in range(1, MarbleBot.SKILLS.size()):
		better = better and MarbleBot.SKILLS[i].spot > MarbleBot.SKILLS[i - 1].spot
	check("better bots spot more pieces", better)
	check("even EXPERT can miss one", MarbleBot.SKILLS[-1].spot < 1.0)


func _finish() -> bool:
	check("every piece was tried", _case + 1 == TRAPS.size())
	check("bots got past the pieces they bumped into (%d of 16)" % _past, _past >= 14)
	check("hardly any had to be rescued (%d of 16)" % _rescues, _rescues <= 1)
	print("All bot dodge tests passed" if _fails == 0 else "%d bot dodge test(s) FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
