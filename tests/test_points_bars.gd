extends SceneTree
## Checks POINTS BREAKDOWN BARS: each player's chunks (pins, sweep, race,
## knock-out, traps) add up to their frame score for a few frames (a
## strike, traps, first to the pins, nobody made it), and in the game the
## scoreboard builds the bars after a frame without errors, with every
## chunk's words fitting inside it.
##   godot --headless --fixed-fps 120 --script res://tests/test_points_bars.gd

var game: Node
var _fails := 0
var _t := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Every player's chunks add up to their frame points.
func _sums_ok(r: Dictionary, players: int) -> bool:
	for p in players:
		var sum := 0
		for c in PointsBars.breakdown(r, p):
			sum += c.points
		if sum != r.points[p]:
			print("    P%d chunks %d, points %d" % [p + 1, sum, r.points[p]])
			return false
	return true


func _keys(r: Dictionary, p: int) -> Array:
	return PointsBars.breakdown(r, p).map(func(c): return c.key)


func _rules() -> void:
	# A strike: P1 knocks all 10 pins down (and the last one), arrives first.
	var strike := Scoring.score_frame(2, [0, 1], [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0)
	check("strike: chunks add up", _sums_ok(strike, 2))
	check("strike: P1 has pins and sweep", _keys(strike, 0) == ["pins", "sweep"])
	check("strike: P2 has no chunks", _keys(strike, 1).is_empty())

	# First to the pins, with P2 trapping two marbles and a knock-out.
	var race := Scoring.score_frame(3, [2, 0], [0, 2, 2, -1], -1, [1], [1, 1])
	check("race and traps: chunks add up", _sums_ok(race, 3))
	check("first to the pins gets a RACE chunk", "race" in _keys(race, 2))
	var p2 := PointsBars.breakdown(race, 1)
	check("P2 has KO and TRAP chunks", p2.map(func(c): return c.key) == ["knockouts", "traps"])
	check("P2's trap chunk is +2", p2[1].points == 2 * Scoring.TRAP_BONUS)
	check("chunk words", PointsBars.chunk_text(p2[1]) == "TRAP +2"
			and PointsBars.chunk_text(PointsBars.breakdown(race, 2)[0]) == "PINS 2")

	# Nobody made it: no chunks at all.
	var none := Scoring.score_frame(2, [], [], -1, [], [1])
	check("nobody made it: chunks add up", _sums_ok(none, 2))
	check("nobody made it: no chunks", _keys(none, 0).is_empty() and _keys(none, 1).is_empty())

	# A rule that changes a bonus without telling the bars still adds up
	# (the difference shows as a BONUS chunk).
	var odd := strike.duplicate(true)
	odd.points[0] += 4
	check("extra points still add up", _sums_ok(odd, 2) and "other" in _keys(odd, 0))
	# A rule that zeroes the sweep bonus just loses that chunk.
	var easy := strike.duplicate(true)
	easy.points[0] -= easy.sweep[0]
	easy.sweep[0] = 0
	check("a zeroed bonus has no chunk", _keys(easy, 0) == ["pins"] and _sums_ok(easy, 2))
	check("an empty result has no chunks", PointsBars.breakdown({}, 0).is_empty())


func _process(_d: float) -> bool:
	_t += 1
	if _t == 5:
		game.settings.player_count = 4
		game.settings.bot_count = 3
		game._setup_local_seats()
		game._new_match()
		game.menu.close()
	if _t == 10:
		# A big frame: lots of chunks for everyone, so the bars get crowded.
		game.frame = 1
		game.arrival_order = [3, 1, 0]
		game.sweep_player = 3
		game.last_result = Scoring.score_frame(4, [3, 1, 0],
				[3, 3, 3, 3, 3, 3, 3, 3, 1, 0], 3, [0, 2], [2, 2, 2])
		game.frame_points = [game.last_result.points.duplicate()]
		game.totals = game.last_result.points.duplicate()
		game.state = game.State.RESULTS
	if _t == 400:
		var hud: Hud = game.hud
		var bars: PointsBars = hud._points_bars
		check("the board is up", hud._board.visible)
		check("the bars are showing", bars.is_visible_in_tree())
		for p in 4:
			var boxes := bars.chunk_boxes(p)
			var want := PointsBars.breakdown(game.last_result, p).size()
			check("P%d has %d chunks" % [p + 1, want], boxes.size() == want)
		check("P4 (strike, race, sweep) has 3 chunks", bars.chunk_boxes(3).size() == 3)
		check("pixels per point is set", bars.unit() > 0.0)
		# Words fit in their chunks, chunks don't overlap and stay in the bar.
		var fits := true
		for p in 4:
			var row: Dictionary = bars._rows[p]
			var track: Control = row.track
			var right := 0.0
			for c in row.chunks:
				var box: Control = c.box
				var label: Label = c.label
				if box.position.x < right - 0.5:
					fits = false
					print("    P%d chunk overlaps the one before" % (p + 1))
				right = box.position.x + box.size.x
				if right > track.size.x + 1.0:
					fits = false
					print("    P%d bar spills out of its track" % (p + 1))
				var font := label.get_theme_font("font")
				var w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						label.get_theme_font_size("font_size")).x
				if w > box.size.x:
					fits = false
					print("    P%d '%s' is wider than its chunk" % [p + 1, label.text])
		check("chunks and words fit", fits)
		var p4: Array = bars._rows[3].chunks
		check("chunk labels are showing", p4[0].label.text != "" and p4[0].label.modulate.a > 0.9)
		check("the board total is in", (bars._rows[3].total as Label).text == "+%d" % game.last_result.points[3])
		# Online guests just get last_result; a new one rebuilds the bars.
		var next := Scoring.score_frame(4, [0], [0, 0], -1)
		game.frame_points.append(next.points.duplicate())
		game.last_result = next
		game.frame = 2
	if _t == 420:
		var bars: PointsBars = game.hud._points_bars
		check("a new frame result rebuilds the bars", bars.chunk_boxes(0).size() == 2
				and bars.chunk_boxes(3).is_empty())
		print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	return false
