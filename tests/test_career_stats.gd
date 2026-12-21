extends SceneTree
## Checks CAREER STATS (the STATS page on the title screen): each seat's
## lifetime totals add up after every frame (frames, pins, strikes, falls)
## and at the end of a match (matches, wins, best match score), they save
## with the profile, and the STATS page shows them with the leader in gold.
## Your real stats are put back afterwards.
##   godot --headless --fixed-fps 120 --script res://tests/test_career_stats.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved_replay := true
var _saved_stats: Array = []
var _saved_history: Array = []
var _before := {}


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_saved_replay = game.settings.strike_replay
	for i in Profiles.SEATS:
		_saved_stats.append(game.profiles.seats[i].stats.duplicate())
	_saved_history = game.profiles.history.duplicate(true)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The counting on its own, no game needed.
func _rules() -> void:
	var p := Profiles.new()
	check("a new seat starts at zero", p.stat(0, "pins") == 0 and p.stat(3, "wins") == 0)
	p.add_stat(1, "pins", 7)
	p.add_stat(1, "pins", 3)
	p.add_stat(1, "strikes")
	check("numbers add up", p.stat(1, "pins") == 10 and p.stat(1, "strikes") == 1)
	check("other seats untouched", p.stat(0, "pins") == 0)
	p.add_stat(2, "matches")
	check("first match is always a best", p.record_match_score(2, 0) and p.stat(2, "best_match") == 0)
	p.add_stat(2, "matches")
	check("a higher score is a new best", p.record_match_score(2, 40) and p.stat(2, "best_match") == 40)
	p.add_stat(2, "matches")
	check("a lower score is not", not p.record_match_score(2, 25) and p.stat(2, "best_match") == 40)
	var keys := []
	for st in Profiles.STATS:
		keys.append(st.key)
	check("the page lists matches, wins, pins and strikes",
			keys.has("matches") and keys.has("wins") and keys.has("pins") and keys.has("strikes"))


## Start a roll straight away (no draft or build) on a fresh rack.
func start_roll() -> void:
	game.settings.strike_replay = false   # straight to the result
	game.hud._strike_left = 0.0
	game._prepare_roll()
	game._release_marbles()


## Knock every pin flat, all credited to P1.
func knock_all_pins() -> void:
	for pin in game.rack.pins:
		pin.credited_to = 0
		var t: Transform3D = pin.global_transform
		pin.global_transform = Transform3D(t.basis.rotated(Vector3.RIGHT, PI / 2), t.origin + Vector3(0, -0.3, 0))
		pin.linear_velocity = Vector3(0, 0, -1)


func snapshot() -> void:
	_before = game.profiles.seats[0].stats.duplicate()


func grew(key: String) -> int:
	return game.profiles.stat(0, key) - int(_before.get(key, 0))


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
				check("P1 plays at this computer", game.profile_of(0) == 0)
				start_roll()
				_wait = 60
				_step = 1
		1:
			knock_all_pins()
			_wait = 120 * 2   # let the pins notice they're down
			_step = 2
		2:
			snapshot()
			game.arrival_order.clear()
			game.arrival_order.append(0)
			game.sweep_player = 0
			var striker: int = game.strike_player()
			game._finish_frame()
			check("mid-match frame: scores shown", game.state == game.State.RESULTS)
			check("frames +1", grew("frames") == 1)
			check("pins added", grew("pins") == game.last_result.pins[0] and grew("pins") > 0)
			check("strike counted", grew("strikes") == (1 if striker == 0 else 0))
			check("no match counted yet", grew("matches") == 0)
			var fresh := Profiles.new()
			fresh.load_from_disk()
			check("saved to disk", fresh.stat(0, "frames") == game.profiles.stat(0, "frames"))
			# The last frame of the match.
			game.frames_per_match = game.frame
			start_roll()
			_wait = 60
			_step = 3
		3:
			knock_all_pins()
			_wait = 120 * 2
			_step = 4
		4:
			snapshot()
			game.arrival_order.clear()
			game.arrival_order.append(0)
			game.sweep_player = 0
			game._finish_frame()
			check("match over", game.state in [game.State.MATCH_OVER, game.State.AWARDS])
			check("matches +1", grew("matches") == 1)
			var won: bool = game.player_count > 1 and game.totals[0] == game.totals.max() \
					and game.totals.count(game.totals.max()) == 1
			check("win counted when P1 is clear on top", grew("wins") == (1 if won else 0))
			check("best match at least this score", game.profiles.stat(0, "best_match") >= game.totals[0])
			_page()
			return _done()
	return false


## The STATS page: a header row, then one row per stat; leaders in gold.
func _page() -> void:
	var menu: MainMenu = game.menu
	var opener: Button = null
	for b in menu._pages["achievements"].find_children("*", "Button", true, false):
		if (b as Button).text == "CAREER STATS":
			opener = b
	check("ACHIEVEMENTS page has a CAREER STATS button", opener != null)
	if opener:
		opener.pressed.emit()
	else:
		menu._push("stats")
	var panel: Control = menu._pages["stats"]
	check("STATS page opens", panel.visible)
	var grid: GridContainer = panel.find_children("*", "GridContainer", true, false)[0]
	var cols := grid.columns
	check("a column per seat", cols == 1 + Profiles.SEATS)
	check("a row per stat", grid.get_child_count() == cols * (1 + Profiles.STATS.size()))
	var row := 1 + Profiles.STATS.find(Profiles.STATS.filter(func(s): return s.key == "frames")[0])
	var cell: Label = grid.get_child(row * cols + 1)
	check("P1's frames on the page", cell.text == str(game.profiles.stat(0, "frames")))
	var best := 0
	for i in Profiles.SEATS:
		best = maxi(best, game.profiles.stat(i, "frames"))
	var gold := cell.get_theme_color("font_color") == MainMenu.GOLD
	check("leader is gold", gold == (game.profiles.stat(0, "frames") == best))
	menu.back()


func _done() -> bool:
	game.settings.strike_replay = _saved_replay
	for i in Profiles.SEATS:
		game.profiles.seats[i].stats = _saved_stats[i]
	game.profiles.history = _saved_history
	game.profiles.save_to_disk()
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
