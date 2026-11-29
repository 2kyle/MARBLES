extends SceneTree
## WILD FRAMES: every third frame bends a rule, the same one on every
## computer, the marbles really change, a banner announces it, and the
## setting turns it off.
##   godot --headless --script res://tests/test_wild_frames.gd

var game: Node
var _t := 0
var _fails := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## GIANT PINS: a rack of ten pins twice the size, worth 3 points each,
## covering the same deck; the next normal frame has the normal rack again.
func _check_giant_pins() -> void:
	var rack: Rack = game.rack
	var normal := rack.pin_count()
	var normal_width: float = (rack.row_count - 1) * rack.gap
	rack.giant = true
	rack.reset()
	var pin: Pin = rack.pins[0]
	var cyl := (pin.get_node("Shape") as CollisionShape3D).shape as CylinderShape3D
	_check(rack.pin_count() == 10 and normal == 28, "GIANT PINS: 10 pins instead of %d" % normal)
	_check(is_equal_approx(cyl.radius, 0.1265 * Rack.GIANT_SIZE) and is_equal_approx(cyl.height, 1.035 * Rack.GIANT_SIZE),
			"GIANT PINS: each pin's collision is twice the size")
	_check(is_equal_approx((pin.get_node("Looks") as Node3D).scale.x, Rack.GIANT_SIZE), "GIANT PINS: and so is what you see")
	_check(is_equal_approx((rack.row_count - 1) * rack.gap, normal_width), "GIANT PINS: the rack is as wide as a normal one")
	_check(pin.position.y > 1.0, "GIANT PINS: pins stand on the deck, not in it (y %.2f)" % pin.position.y)
	for p in rack.pins:
		p.fallen = true
		p.credited_to = 1
	_check(rack.fallen_credits().size() == 30, "GIANT PINS: all ten down is worth 30 points")
	var result := Scoring.score_frame(2, [1], rack.fallen_credits(), 1)
	_check(result.pins[1] == 30 and game.strike_player() == 1, "GIANT PINS: knocking them all down scores 30 and is a strike")
	var plain: Pin = load("res://scenes/pin.tscn").instantiate()
	_check(is_equal_approx(((plain.get_node("Shape") as CollisionShape3D).shape as CylinderShape3D).radius, 0.1265),
			"GIANT PINS: normal pins keep their own size")
	plain.free()
	# A match frame under GIANT PINS really gets the giant rack.
	game.wild = "giant_pins"
	rack.giant = false
	game.settings.wild_frames = true
	for f in range(3, 300, 3):
		if WildFrames.pick(f, (game.get_node("Course/Decor") as TrackDecor).seed) == "giant_pins":
			game.frame = f
			game._prepare_roll()
			_check(game.wild == "giant_pins" and rack.pin_count() == 10, "GIANT PINS: frame %d of the match stands the giant rack" % f)
			break
	game.frame = 4
	game._prepare_roll()
	_check(rack.pin_count() == 28 and not rack.giant, "GIANT PINS: the next normal frame has the normal rack")


## FOG: thick fog rolls in while the marbles roll, and the world's own light
## haze comes back after.
func _check_fog() -> void:
	var env: Environment = (game.get_node("WorldEnvironment") as WorldEnvironment).environment
	var own_mode := env.fog_mode
	var own_density := env.fog_density
	game.wild = "fog"
	game.state = game.State.ROLLING
	for k in 120:
		game._update_fog(1.0 / 30.0)
	_check(game.fog_amount == 1.0 and env.fog_mode == Environment.FOG_MODE_DEPTH and is_equal_approx(env.fog_depth_end, WildFrames.FOG_END),
			"FOG: thick fog while rolling (you see %.0f m)" % env.fog_depth_end)
	game.state = game.State.RESULTS
	for k in 120:
		game._update_fog(1.0 / 30.0)
	_check(game.fog_amount == 0.0 and env.fog_mode == own_mode and is_equal_approx(env.fog_density, own_density),
			"FOG: the fog clears for the scoreboard and the world's own haze is back")
	game.state = game.State.BUILD
	game._update_fog(1.0 / 30.0)
	_check(game.fog_amount == 0.0, "FOG: no fog while building, so you can see where to place")


func _process(_d: float) -> bool:
	_t += 1
	if game.state == game.State.MENU:
		game._on_play_requested()
	if _t == 5:
		var wild := []
		for f in range(1, 11):
			wild.append(WildFrames.pick(f, 42))
		_check(wild[0] == "" and wild[1] == "" and wild[3] == "", "frames 1, 2 and 4 are normal")
		_check(wild[2] != "" and wild[5] != "" and wild[8] != "", "frames 3, 6 and 9 are wild: %s" % [[wild[2], wild[5], wild[8]]])
		_check(WildFrames.pick(3, 42) == wild[2], "the same match seed picks the same rule (online games agree)")
		_check(WildFrames.pick(3, 42, false) == "", "WILD FRAMES off: no wild frames")
		for w in WildFrames.LIST:
			_check(WildIcon.has_picture(w.id), "%s has its own badge picture" % w.name)
			if w.id in WildFrames.WORLD_RULES:
				continue   # checked in the match below
			var plain: Marble = load("res://scenes/marble.tscn").instantiate()
			var m: Marble = load("res://scenes/marble.tscn").instantiate()
			WildFrames.apply(w.id, m)
			var changed: bool = m.gravity_scale != plain.gravity_scale or m.mass != plain.mass \
					or m.hop_speed != plain.hop_speed or m.max_speed != plain.max_speed \
					or (m.physics_material_override as PhysicsMaterial).bounce != (plain.physics_material_override as PhysicsMaterial).bounce \
					or (m.physics_material_override as PhysicsMaterial).friction != (plain.physics_material_override as PhysicsMaterial).friction \
					or m.ball_size != plain.ball_size or m.steer_flip != plain.steer_flip \
					or m.magnet_pull != plain.magnet_pull or m.wind != plain.wind
			_check(changed, "%s changes the marbles" % w.name)
			# Bouncy and ice must not change every marble's shared material.
			_check((plain.physics_material_override as PhysicsMaterial).bounce < 0.5 and (plain.physics_material_override as PhysicsMaterial).friction > 0.1, "%s leaves other marbles alone" % w.name)
			if w.id == "tiny":
				_check(is_equal_approx(((m.get_node("Shape") as CollisionShape3D).shape as SphereShape3D).radius, 0.3 * m.ball_size)
						and is_equal_approx(((plain.get_node("Shape") as CollisionShape3D).shape as SphereShape3D).radius, 0.3),
						"TINY BALLS shrinks the ball's collision, not every marble's")
			plain.free()
			m.free()
		# In a match: frame 3 is wild and its marbles really are changed.
		game.settings.wild_frames = true
		game.frame = 3
		game._prepare_roll()
		_check(game.wild != "", "frame 3 of a match is wild (%s)" % game.wild)
		_check_giant_pins()
		_check_fog()
		game.wild = WildFrames.pick(3, (game.get_node("Course/Decor") as TrackDecor).seed)
		game._start_draft()
	if _t == 20:
		var hud = game.hud
		_check(hud._wild_chip.visible and hud._wild_tag.text.contains(WildFrames.info(game.wild).name), "the wild frame tag shows: " + hud._wild_tag.text)
		_check(hud._wild_splash != null and is_instance_valid(hud._wild_splash), "a WILD FRAME! splash plays when the draft starts")
		game.settings.wild_frames = false
		game.frame = 4
		game._prepare_roll()
		_check(game.wild == "", "frame 4 is normal")
		print("ALL PASSED" if _fails == 0 else "%d wild frame checks FAILED" % _fails)
		quit(1 if _fails > 0 else 0)
		return true
	return false
