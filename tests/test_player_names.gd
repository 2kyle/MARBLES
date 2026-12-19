extends SceneTree
## Checks PLAYER NAMES (the NAME tab in the closet): names are tidied (capitals,
## at most 6 letters, no bot names), saved with the profile, picked
## arcade-style in the closet (up/down changes a letter, left/right moves),
## and shown instead of P1 in a local match. Bots keep their usual names.
## Online names (sent round in the lobby) are checked here for doubles, and
## in a real online game by tests/run_net_test.sh. Your real names are put
## back afterwards.
##   godot --headless --fixed-fps 120 --script res://tests/test_player_names.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0
var _saved_names: Array = []


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in Profiles.SEATS:
		_saved_names.append(game.profiles.raw_name(i))
		game.profiles.set_player_name(i, "")


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The tidying on its own, no game needed.
func _rules() -> void:
	check("capitals", Profiles.clean_name("kyle") == "KYLE")
	check("at most 6 letters", Profiles.clean_name("ALEXANDRA") == "ALEXAN")
	check("odd characters dropped", Profiles.clean_name("j@m!e") == "JME")
	check("spaces trimmed and not doubled", Profiles.clean_name("  A   B  ") == "A B")
	check("digits allowed", Profiles.clean_name("ace99") == "ACE99")
	check("bot names refused", Profiles.clean_name("BOT") == "" and Profiles.clean_name("bot2") == "")
	# Online: names come in the lobby; a name an earlier seat has stays P2..
	var net := NetSession.new()
	net.lobby = [{"kind": "host", "name": "P1", "nick": "", "pname": "KYLE"},
			{"kind": "player", "name": "P2", "nick": "Steamy", "pname": "KYLE"},
			{"kind": "player", "name": "P3", "nick": "", "pname": "SAM"},
			{"kind": "bot", "name": "BOT4", "pname": "SAM"}]
	check("online closet names " + str([net.pname_of(0), net.pname_of(1), net.pname_of(2), net.pname_of(3)]),
			[net.pname_of(0), net.pname_of(1), net.pname_of(2), net.pname_of(3)] == ["KYLE", "", "SAM", ""])
	check("a doubled name falls back to the Steam name on the island", net.label_of(1) == "Steamy")
	net.free()
	check("BOTTY is fine", Profiles.clean_name("BOTTY") == "BOTTY")
	var p := Profiles.new()
	check("no name = P1..P4", p.player_name(0) == "P1" and p.player_name(3) == "P4")
	p.set_player_name(2, "sam")
	check("a picked name shows", p.player_name(2) == "SAM" and p.raw_name(2) == "SAM")
	check("other seats untouched", p.player_name(1) == "P2")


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
				_closet()
				_step = 1
				_wait = 30
		1:
			_match_names()
			return _done()
	return false


## Open P1's closet, go to the NAME tab and spell "AB" arcade-style.
func _closet() -> void:
	var closet: Closet = game.closet
	closet.open(0, game.profiles)
	closet.request_move(Vector2i(0, -1))          # up to the tabs
	for i in Closet.NAME_TAB:
		closet.request_move(Vector2i(1, 0))       # along to NAME
	check("NAME tab reached", closet.tab == Closet.NAME_TAB)
	closet.request_move(Vector2i(0, 1))           # into the letter boxes
	check("left the tab row", not closet.on_tabs)
	check("letter boxes shown, cards hidden", closet._name_box.visible and not closet._scroll.visible)
	check("starts blank", closet.name_text().strip_edges() == "")
	closet.request_move(Vector2i(0, -1))          # blank -> A
	check("up makes an A", closet.name_text().begins_with("A"))
	check("saved as you go", game.profiles.raw_name(0) == "A")
	closet.request_confirm()                      # save, next box
	closet.request_move(Vector2i(0, -1))
	closet.request_move(Vector2i(0, -1))          # blank -> A -> B
	check("second letter B", closet.name_text().begins_with("AB"))
	closet.request_move(Vector2i(0, 1))
	closet.request_move(Vector2i(0, -1))          # down then up: still B
	check("down goes back", closet.name_text().begins_with("AB"))
	closet.request_confirm()
	check("name saved", game.profiles.raw_name(0) == "AB")
	check("shown under the marble", closet._item_name.text == "AB")
	var fresh := Profiles.new()
	fresh.load_from_disk()
	check("saved to disk", fresh.raw_name(0) == "AB")
	# Left past the first box goes back to the TRAIL tab.
	for i in Profiles.NAME_LEN + 1:
		if closet.tab != Closet.NAME_TAB:
			break
		closet.request_move(Vector2i(-1, 0))
	check("left past the first box = TRAIL tab", closet.tab == Closet.NAME_TAB - 1 and closet._scroll.visible)
	# Right past the last trail card comes back to NAME, on the first box.
	for i in 40:
		if closet.tab == Closet.NAME_TAB:
			break
		closet.request_move(Vector2i(1, 0))
	check("right from the cards reaches NAME again", closet.tab == Closet.NAME_TAB)
	closet.close()


## In a local match the name replaces P1; bots keep their names.
func _match_names() -> void:
	check("P1 plays at this computer", game.profile_of(0) == 0)
	check("seat shows the picked name", game.seat_name(0) == "AB")
	for p in game.player_count:
		if game.is_bot(p):
			check("bots keep BOT names", game.seat_name(p).begins_with("BOT"))
	game.profiles.set_player_name(0, "")
	check("blank name = P1 again", game.seat_name(0) == "P1")


func _done() -> bool:
	for i in Profiles.SEATS:
		game.profiles.set_player_name(i, _saved_names[i] if i < _saved_names.size() else "")
	game.profiles.save_to_disk()
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
