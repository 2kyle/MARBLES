extends SceneTree
## Checks the PIECE GUIDE (title screen > HOW TO PLAY > PIECE GUIDE): every
## piece you can draft has a tip and turns up once on the page, in the
## right group, with its picture; BACK goes back to HOW TO PLAY, and the
## guide works from the pop-up before a first match too.
##   godot --headless --script res://tests/test_piece_guide.gd

var game: Node
var _t := 0
var _fails := 0
var _step := 0
var _was_seen := false


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_words()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## The words on their own, no game needed.
func _words() -> void:
	var missing := []
	for id in PieceCatalog.ids():
		if PieceGuide.tip(id) == "":
			missing.append(id)
	check("every piece has a tip (missing: %s)" % ", ".join(missing), missing.is_empty())
	var extra := []
	for id in PieceGuide.TIPS:
		if not PieceCatalog.ids().has(id):
			extra.append(id)
	check("no tips for pieces that don't exist (%s)" % ", ".join(extra), extra.is_empty())
	var grouped := 0
	for sec in PieceGuide.SECTIONS:
		grouped += PieceGuide.ids_of(sec.kind).size()
	check("the groups hold every piece", grouped == PieceCatalog.ids().size())
	check("hidden parts (the teleporter exit) aren't listed",
			not PieceGuide.ids_of("piece").has("teleporter_exit"))
	check("track cards are their own group",
			PieceGuide.ids_of("track").has("track_bend") and not PieceGuide.ids_of("piece").has("track_bend"))
	check("the bomb is an item", PieceGuide.ids_of("bomb") == ["bomb"])


func press(text: String) -> void:
	var b := _find_button(game.menu, text)
	check("found a visible %s button" % text, b != null)
	if b:
		b.pressed.emit()


func _find_button(node: Node, text: String) -> Button:
	for c in node.get_children():
		if c is Button and (c as Button).text == text and (c as Button).is_visible_in_tree():
			return c
		var inner := _find_button(c, text)
		if inner:
			return inner
	return null


## Every piece row on the guide page (rows are named after their piece).
func _rows() -> Array:
	var out := []
	_collect(game.menu._pages["pieces"], out)
	return out


func _collect(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is HBoxContainer and PieceCatalog.PIECES.has(String(c.name)):
			out.append(c)
		else:
			_collect(c, out)


func menu_top() -> String:
	return game.menu._stack[-1] if game.menu.is_open() else ""


func _process(_d: float) -> bool:
	_t += 1
	if _t % 3 != 0:
		return false
	_step += 1
	var m: MainMenu = game.menu
	match _step:
		1:
			_was_seen = game.settings.seen_how_to_play
			check("title screen is open", menu_top() == "main")
			press("HOW TO PLAY")
		2:
			check("HOW TO PLAY opens", menu_top() == "howto")
			var next: Button = m._howto_next
			var below := next.get_node_or_null(next.focus_neighbor_bottom)
			check("down from NEXT reaches PIECE GUIDE (keyboard and controller)",
					below is Button and (below as Button).text == "PIECE GUIDE")
			press("PIECE GUIDE")
		3:
			check("PIECE GUIDE opens the guide", menu_top() == "pieces")
			var rows := _rows()
			var names := []
			for r in rows:
				names.append(String(r.name))
			check("one row per piece (%d rows, %d pieces)" % [rows.size(), PieceCatalog.ids().size()],
					rows.size() == PieceCatalog.ids().size())
			var all_there := true
			for id in PieceCatalog.ids():
				if names.count(id) != 1:
					all_there = false
			check("every piece is on the page once", all_there)
			var pics := 0
			for r in rows:
				var bg: Control = r.get_child(0)
				if bg.get_child_count() > 0 and (bg.get_child(0) as TextureRect).texture != null:
					pics += 1
			check("every row has the piece's picture", pics == rows.size())
			var ice: Control = null
			for r in rows:
				if r.name == "ice_patch":
					ice = r
			var words: Array = ice.get_child(1).get_children() if ice else []
			check("a row shows the name, what it does and the tip",
					words.size() == 3 and words[0].text.begins_with("Ice Patch")
					and words[1].text == PieceCatalog.info("ice_patch").about
					and words[2].text == PieceGuide.tip("ice_patch"))
			check("NEW! pieces say so", words.size() == 3 and words[0].text.ends_with("NEW!") == PieceCatalog.is_new("ice_patch"))
			press("BACK")
		4:
			check("BACK goes back to HOW TO PLAY", menu_top() == "howto")
			m.back()
		5:
			check("and BACK again to the title", menu_top() == "main")
			# Before a first match: the guide pops up, and the piece guide
			# opens from it and comes back to it.
			game.auto_how_to_play = true
			game.settings.seen_how_to_play = false
			game._on_play_requested()
		6:
			check("how to play pops up before the first match", menu_top() == "howto")
			press("PIECE GUIDE")
		7:
			check("the piece guide opens over the match", menu_top() == "pieces")
			check("the page isn't built twice", _rows().size() == PieceCatalog.ids().size())
			m.back()
		8:
			check("Esc goes back to the pop-up, not out of it", menu_top() == "howto")
			press("SKIP")
		9:
			check("SKIP still starts the match", not m.is_open() and game.state == game.State.WAITING)
			game.settings.seen_how_to_play = _was_seen
			game.settings.save_to_disk()
			print("\n%s (%d failed)" % ["ALL PASSED" if _fails == 0 else "SOME FAILED", _fails])
			quit(1 if _fails > 0 else 0)
	return false
