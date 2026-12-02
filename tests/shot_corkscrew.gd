extends SceneTree
## Screenshot helper for the Corkscrew (not part of the game): drops a
## Corkscrew card on the track, lets the marbles roll, and photographs the
## spiral from the side so you can see it pass under itself.
##   godot --script res://tests/shot_corkscrew.gd -- <out.png> [seconds into the roll] [left|right]
var game: Node
var _t := 0
var out := "user://shot_corkscrew.png"
var wait := 3.0
var look_side := -1.0   # which side of the track to look from
var _cam: Camera3D
var _mid := Vector3.ZERO
var _from := 0.0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: wait = float(a[1])
	if a.size() > 2: look_side = 1.0 if a[2] == "right" else -1.0
	game = load("res://scenes/main.tscn").instantiate()
	game.auto_how_to_play = false
	game.force_theme = "beach"
	root.add_child(game)


func _process(_d: float) -> bool:
	_t += 1
	if game.state == game.State.MENU:
		game._on_play_requested()
	if _t == 5:
		var b: CourseBuilder = game.builder
		var track: Track = game.track
		b.clear()
		var spot = null
		var z := -14.0
		while spot == null and z > b.bottom_z():
			spot = b.nearest_free("track_corkscrew", Vector2(0, z), 0.0)
			z -= 4.0
		var plan: Dictionary = b.ta_plan("track_corkscrew", spot, 0.0)
		b.place("track_corkscrew", spot, 0.0, 0)
		_from = track.ground_to_distance(plan.from)
		var to := track.ground_to_distance(plan.to)
		var n := 0
		for k in 24:
			_mid += track.world_frame_at(lerpf(_from, to, k / 23.0)).origin
			n += 1
		_mid /= n
		game._start_countdown()
	if _t > 5 and game.state == game.State.ROLLING and _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 55.0
		root.add_child(_cam)
		_cam.current = true
	if _cam:
		# Look from beside the entry, so the bridge is in front of the spiral.
		var entry: Transform3D = game.track.world_frame_at(_from)
		var side := entry.basis.x
		side.y = 0.0
		var eye := _mid + side.normalized() * 22.0 * look_side - entry.basis.z * 4.0 + Vector3(0, 6.0, 0)
		_cam.look_at_from_position(eye, _mid + Vector3(0, -1.0, 0))
		if game._roll_time > wait:
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(out)
			print("saved ", out)
			quit()
			return true
	return _t > 60 * 120
