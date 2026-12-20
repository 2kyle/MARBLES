extends SceneTree
## Checks the PIECES page (PLAY > PIECES): switched-off pieces never turn up
## in a draft crate or a chaos crate, at least one track card still comes
## when any are on, switching everything off plays with everything, the
## choice is saved, the page's ON/OFF rows work, and the daily challenge
## ignores it. Your real choice is put back afterwards.
##   godot --headless --fixed-fps 120 --script res://tests/test_piece_picker.gd

var game: Node
var _fails := 0
var _step := 0
var _ticks := 0
var _saved_off: Array = []


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The crate rules on their own, no game needed.
func _rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var all := PieceCatalog.ids()
	# Everything off but the spinner and the S-Bend.
	var off := all.filter(func(id): return id not in ["spinner", "track_sbend"])
	check("S-Bend is a track card", PieceCatalog.is_track("track_sbend"))
	var only_two := true
	var had_track := true
	for i in 200:
		var crate := PieceCatalog.random_crate(4, rng, true, off)
		for id in crate:
			only_two = only_two and id in ["spinner", "track_sbend"]
		had_track = had_track and crate.has("track_sbend")
	check("only the pieces left on turn up", only_two)
	check("still always a track card", had_track)
	# One piece switched off never shows, the rest still do.
	var seen := {}
	var spinner_seen := false
	for i in 400:
		for id in PieceCatalog.random_crate(4, rng, true, ["spinner"]):
			seen[id] = true
			spinner_seen = spinner_seen or id == "spinner"
	check("a switched-off piece never shows", not spinner_seen)
	check("the others still show (%d of %d)" % [seen.size(), all.size() - 1], seen.size() >= all.size() - 3)
	# Every track card off: crates come without one, no crash.
	var no_tracks := all.filter(func(id): return PieceCatalog.is_track(id))
	var any_track := false
	for i in 100:
		for id in PieceCatalog.random_crate(4, rng, true, no_tracks):
			any_track = any_track or PieceCatalog.is_track(id)
	check("all track cards off = none in the crate", not any_track)
	# Everything off: plays with everything rather than an empty crate.
	var crate := PieceCatalog.random_crate(4, rng, true, all)
	check("all off still deals a full crate", crate.size() == 4)
	check("allowed() with all off = everything", PieceCatalog.allowed(all).size() == all.size())
	# Without track cards allowed (no track yet) and only a track card on.
	crate = PieceCatalog.random_crate(4, rng, false, all.filter(func(id): return id != "track_sbend"))
	check("only a track card on, before there's a track: still a crate", crate.size() == 4 and not crate.has("track_sbend"))
	# Chaos crate: never a switched-off piece, none at all if every one is.
	var chaos_ok := true
	for f in range(2, 60):
		var plan := ChaosCrate.roll(1234, f, true, 1.0, ["spinner", "bumper_post"])
		chaos_ok = chaos_ok and not plan.is_empty() and not plan.id in ["spinner", "bumper_post"]
	check("chaos crate skips switched-off pieces", chaos_ok)
	check("chaos crate with every piece off: no crate", ChaosCrate.roll(1234, 3, true, 1.0, ChaosCrate.pieces()).is_empty())
	# Settings remember it.
	var s := GameSettings.new()
	check("everything on to start", s.pieces_off.is_empty() and s.piece_on("spinner"))
	s.set_piece_on("spinner", false)
	s.set_piece_on("spinner", false)
	check("switched off once", s.pieces_off == ["spinner"] and not s.piece_on("spinner"))
	s.set_piece_on("spinner", true)
	check("back on", s.pieces_off.is_empty())


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 60:
		check("finished in time", false)
		return _done()
	match _step:
		0:
			if game.menu != null and game.settings != null and game.state == game.State.MENU:
				_saved_off = game.settings.pieces_off.duplicate()
				game.settings.pieces_off.clear()
				_page()
				_step = 1
		1:
			game._on_play_requested()
			game.auto_how_to_play = false
			_step = 2
		2:
			if game.state == game.State.WAITING:
				_match()
				return _done()
	return false


## The PIECES page: one ON/OFF row per piece, saved as you go.
func _page() -> void:
	var menu: MainMenu = game.menu
	menu._push("play")
	var play_box: Control = menu._pages["play"].get_child(0).get_child(0)
	var pick: Button = null
	for c in play_box.get_children():
		if c is Button and c.text.begins_with("PIECES"):
			pick = c
	check("PIECES button on the PLAY page", pick != null)
	pick.pressed.emit()
	check("PIECES page open", menu._pages["piece_picker"].visible)
	var box: Control = menu._pages["piece_picker"].get_child(0).get_child(0)
	var rows := []
	for c in box.get_children():
		if c is MainMenu.Stepper:
			rows.append(c)
	check("a row for every piece (%d)" % rows.size(), rows.size() == PieceCatalog.ids().size())
	var spinner_row: MainMenu.Stepper = null
	for r in rows:
		if r.caption == "SPINNER":
			spinner_row = r
	check("SPINNER row starts ON", spinner_row != null and spinner_row.index == 0)
	spinner_row.step(1)
	check("switched off in settings", not game.settings.piece_on("spinner"))
	var fresh := GameSettings.new()
	fresh.load_from_disk()
	check("saved to disk", not fresh.piece_on("spinner"))
	check("count says one is off", _has_text(box, "%d OF %d ON" % [rows.size() - 1, rows.size()]))
	menu.back()
	check("back on the PLAY page, button shows 1 OFF", menu._pages["play"].visible and pick.text.ends_with("1 OFF"))
	pick.pressed.emit()
	for c in box.get_children():
		if c is Button and c.text == "ALL ON":
			c.pressed.emit()
	check("ALL ON switches everything back", game.settings.pieces_off.is_empty() and spinner_row.index == 0)
	menu.open_main()


## A real match deals crates without switched-off pieces; the daily
## challenge ignores the page.
func _match() -> void:
	var keep := ["bumper_post", "track_sbend"]
	game.settings.pieces_off = PieceCatalog.ids().filter(func(id): return not id in keep)
	var ok := true
	for i in 20:
		game._start_draft()
		for id in game.draft_build.crate:
			ok = ok and id in keep
	check("match crates only hold pieces left on", ok)
	check("pieces_off() follows settings", game.pieces_off().size() == PieceCatalog.ids().size() - 2)
	game.daily_on = true
	check("daily challenge ignores the page", game.pieces_off().is_empty())
	game.daily_on = false


func _has_text(node: Node, text: String) -> bool:
	if node is Label and node.text.begins_with(text):
		return true
	for c in node.get_children():
		if _has_text(c, text):
			return true
	return false


func _done() -> bool:
	if game and game.settings:
		game.settings.pieces_off = _saved_off
		game.settings.save_to_disk()
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
