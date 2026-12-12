extends SceneTree
## Checks QUICK REACTIONS (scripts/reactions.gd): each player's react key
## and right-stick flicks exist, a press pops a picture bubble (pressing
## again shows the next picture), the bubble sits over the draft pointer,
## the build cursor or the marble, bubbles side by side don't cover each
## other, they go away by themselves, and the keys do nothing outside the
## draft, build and roll.
##   godot --headless --fixed-fps 120 --script res://tests/test_reactions.gd

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_bindings()
	_bubbles_alone()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Keys and controller flicks.
func _bindings() -> void:
	Controls.setup()
	for p in 4:
		var act := Controls.action_name(p, "react")
		check("P%d has a react action" % (p + 1), InputMap.has_action(act))
		var key := InputEventKey.new()
		key.physical_keycode = Controls.REACT_KEYS[p]
		check("P%d react key is %s" % [p + 1, Controls.react_key_name(p)], InputMap.action_has_event(act, key))
		for r in Controls.PAD_REACT:
			check("P%d can flick for %s" % [p + 1, r[0]], InputMap.has_action(Controls.action_name(p, r[0])))
	# No react key is already used for something else.
	for k in Controls.REACT_KEYS:
		for p in Controls.PLAYER_KEYS.size():
			check("react key %d isn't one of P%d's keys" % [k, p + 1], not Controls.PLAYER_KEYS[p].has(k))
		for action in Controls.GAME_KEYS:
			check("react key %d isn't the %s key" % [k, action], not Controls.GAME_KEYS[action].has(k))
	check("online guests send react presses", NetSession.BUTTONS.has("react") and NetSession.BUTTONS.has("react_3"))


## The bubble on its own, no game needed.
func _bubbles_alone() -> void:
	var r := Reactions.new()
	root.add_child(r)
	check("nothing showing at first", r.showing(0) == -1)
	check("first press: the first picture", r.next_reaction(0, Color.RED) == Reactions.LAUGH)
	check("second press: the next picture", r.next_reaction(0, Color.RED) == Reactions.ANGRY)
	r.next_reaction(0, Color.RED)
	r.next_reaction(0, Color.RED)
	check("round and back to the first", r.next_reaction(0, Color.RED) == Reactions.LAUGH)
	r.show_reaction(1, Reactions.WOW, Color.BLUE)
	check("picked straight away (stick flick)", r.showing(1) == Reactions.WOW)
	r._process(Reactions.LIFE + 0.1)
	check("bubbles go away by themselves", r.showing(0) == -1 and r.showing(1) == -1)
	check("after it's gone, a press starts from the last picture", r.next_reaction(1, Color.BLUE) == Reactions.WOW)
	# Four bubbles at the same spot get pushed apart.
	r.anchor = func(_seat): return Vector2(400, 300)
	for p in 4:
		r.show_reaction(p, p, Color.WHITE)
	var spots: Dictionary = r._layout()
	var nearest := INF
	for a in 4:
		for b in range(a + 1, 4):
			nearest = minf(nearest, (spots[a] as Vector2).distance_to(spots[b]))
	check("bubbles side by side don't cover each other (%.0f px apart)" % nearest, nearest > Reactions.RADIUS * 1.6)
	r.anchor = func(_seat): return null
	check("off screen: not drawn", r._layout().is_empty())
	r.clear()
	check("clear() hides them all", r.showing(0) == -1)
	r.queue_free()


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
				game._check_react(0, ["react"])
				check("ready screen: react keys do nothing", game.reactions.showing(0) == -1)
				game._start_draft()
				_wait = 30
				_step = 1
		1:
			check("in the draft", game.state == game.State.DRAFT)
			# A real key press, through the input system.
			Input.action_press(Controls.action_name(game.seat_keys[0], "react"))
			_wait = 3
			_step = 2
		2:
			Input.action_release(Controls.action_name(game.seat_keys[0], "react"))
			check("draft: the react key pops a bubble", game.reactions.showing(0) >= 0)
			var at = game.reaction_anchor(0)
			check("draft: the bubble is on the card pointer", at is Vector2 and at.distance_to(game.hud.pointer_tip(0)) < 1.0)
			game._start_build()
			_wait = 30
			_step = 3
		3:
			check("in the build", game.state == game.State.BUILD)
			game._check_react(0, ["react_2"])
			check("build: a stick flick picks thumbs up", game.reactions.showing(0) == Reactions.THUMBS)
			var at = game.reaction_anchor(0)
			var cursor: Vector3 = game.draft_build.cursor_world_positions()[0]
			var want: Vector2 = game.camera.unproject_position(cursor + Vector3.UP * 0.4)
			check("build: the bubble is over the build cursor", at is Vector2 and at.distance_to(want) < 2.0)
			game._end_build()
			_wait = 10
			_step = 4
		4:
			if game.state != game.State.ROLLING:
				return false
			game._check_react(1, ["react_1"])
			check("rolling: a bot seat can show one too", game.reactions.showing(1) == Reactions.ANGRY)
			game._check_react(0, ["react"])
			check("rolling: the key shows a picture", game.reactions.showing(0) >= 0)
			var at = game.reaction_anchor(0)
			var size: Vector2 = game.get_viewport().get_visible_rect().size
			check("rolling: the bubble is over the marble, on screen",
					at is Vector2 and Rect2(Vector2.ZERO, size).has_point(at))
			game.state = game.State.WAITING
			check("leaving the roll clears the bubbles", game.reactions.showing(0) == -1 and game.reactions.showing(1) == -1)
			return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
