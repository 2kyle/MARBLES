extends SceneTree
## Checks RECENT MATCHES (CAREER STATS > RECENT MATCHES): finished matches
## are noted newest first with everyone's name, colour and score in
## finishing order, only the last Profiles.HISTORY_MAX are kept, they save
## with the profiles, and the page shows a row for each with the winner in
## gold. Your real list is put back afterwards.
##   godot --headless --fixed-fps 120 --script res://tests/test_recent_matches.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved_replay := true
var _saved_stats: Array = []
var _saved_history: Array = []


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_saved_replay = game.settings.strike_replay
	for i in Profiles.SEATS:
		_saved_stats.append(game.profiles.seats[i].stats.duplicate())


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _pl(n: String, score: int, bot := false) -> Dictionary:
	return {"name": n, "score": score, "color": "ff0000", "bot": bot, "me": not bot}


## The list on its own, no game needed.
func _rules() -> void:
	var p := Profiles.new()
	check("starts empty", p.history.is_empty())
	p.record_history([_pl("AL", 10), _pl("BOT", 30, true), _pl("CY", 20)], 5, "local", 1000)
	var e: Dictionary = p.history[0]
	check("players in finishing order",
			e.players.map(func(x): return x.name) == ["BOT", "CY", "AL"])
	check("frames and kind kept", e.frames == 5 and e.kind == "local" and e.t == 1000)
	check("clear winner is first", Profiles.history_winner(e) == 0)
	p.record_history([_pl("AL", 12), _pl("CY", 12)], 3, "online", 2000)
	check("newest first", p.history[0].t == 2000)
	check("a tie has no winner", Profiles.history_winner(p.history[0]) == -1)
	check("ties keep seat order", p.history[0].players[0].name == "AL")
	p.record_history([_pl("AL", 50)], 3, "daily", 2500)
	check("a solo game has no winner", Profiles.history_winner(p.history[0]) == -1)
	for i in Profiles.HISTORY_MAX + 3:
		p.record_history([_pl("AL", i), _pl("CY", 0)], 3, "local", 3000 + i)
	check("only the last %d kept" % Profiles.HISTORY_MAX, p.history.size() == Profiles.HISTORY_MAX)
	check("the oldest dropped off", p.history[-1].t == 3000 + 3)
	# 2026-12-21 21:05 (stored as this computer's clock time).
	var t := int(Time.get_unix_time_from_datetime_string("2026-12-21T21:05:00"))
	check("date reads DEC 21  9:05 PM", Profiles.history_when({"t": t}) == "DEC 21  9:05 PM")
	t = int(Time.get_unix_time_from_datetime_string("2026-01-02T00:07:00"))
	check("midnight reads 12:07 AM", Profiles.history_when({"t": t}) == "JAN 2  12:07 AM")


## Start a roll straight away (no draft or build) on a fresh rack.
func start_roll() -> void:
	game.settings.strike_replay = false
	game.hud._strike_left = 0.0
	game._prepare_roll()
	game._release_marbles()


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
				_saved_history = game.profiles.history.duplicate(true)
				game._on_play_requested()
			if game.state == game.State.WAITING:
				game.auto_how_to_play = false
				game.frames_per_match = 1
				start_roll()
				_wait = 60
				_step = 1
		1:
			var before: int = game.profiles.history.size()
			game.arrival_order.clear()
			game.arrival_order.append(0)
			game._finish_frame()
			check("match over", game.state in [game.State.MATCH_OVER, game.State.AWARDS])
			var h: Array = game.profiles.history
			check("the match was noted", h.size() == mini(before + 1, Profiles.HISTORY_MAX))
			var e: Dictionary = h[0]
			check("everyone is in it", e.players.size() == game.player_count)
			check("frames noted", e.frames == 1)
			check("a local match", e.kind == "local")
			var names: Array = e.players.map(func(x): return x.name)
			var scores: Array = e.players.map(func(x): return x.score)
			check("P1 is there by name", names.has(game.seat_name(0)))
			var sorted := scores.duplicate()
			sorted.sort()
			sorted.reverse()
			check("scores high to low", scores == sorted)
			check("scores match the totals", scores.max() == game.totals.max())
			var me: Array = e.players.filter(func(x): return x.me)
			check("P1 marked as playing here", me.size() >= 1 and me[0].name == game.seat_name(0))
			var bots: Array = e.players.filter(func(x): return x.bot)
			check("bots marked as bots", bots.size() == game.player_count - game.settings.player_count)
			var fresh := Profiles.new()
			fresh.load_from_disk()
			check("saved to disk", fresh.history.size() == h.size() and fresh.history[0].t == e.t)
			_page()
			return _done()
	return false


## The page: one row per match, a chip per player, winner's score gold.
func _page() -> void:
	var menu: MainMenu = game.menu
	menu.open_main()
	menu._push("stats")
	var opener: Button = null
	for b in menu._pages["stats"].find_children("*", "Button", true, false):
		if (b as Button).text == "RECENT MATCHES":
			opener = b
	check("CAREER STATS has a RECENT MATCHES button", opener != null)
	if opener:
		opener.pressed.emit()
	else:
		menu._push("history")
	var panel: Control = menu._pages["history"]
	check("RECENT MATCHES opens", panel.visible)
	var list: VBoxContainer = panel.find_children("*", "VBoxContainer", true, false).filter(
			func(v): return v.get_parent() is ScrollContainer and v.get_parent() != panel.get_child(0))[0]
	check("a row per match", list.get_child_count() == game.profiles.history.size())
	var row: Control = list.get_child(0)
	var e: Dictionary = game.profiles.history[0]
	check("a chip per player", row.get_child_count() == 1 + e.players.size())
	var first_score: Label = row.get_child(1).get_child(1)
	var won := Profiles.history_winner(e) == 0
	check("winner's score is gold", (first_score.get_theme_color("font_color") == MainMenu.GOLD) == won)
	check("winner says WIN", first_score.text.ends_with("WIN") == won)
	# An empty list says so.
	game.profiles.history = []
	menu.back()
	menu._push("history")
	check("empty list says so", list.get_child_count() == 1 and list.get_child(0) is Label)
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
