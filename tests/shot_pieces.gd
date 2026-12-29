extends SceneTree
## Screenshot helper for the newest pieces (not part of the game). Usage:
##   godot --script res://tests/shot_pieces.gd -- <out.png> pieces
##       the Pop Bumper, Bounce Pad, Magnet and Pendulum placed on the lane
##   godot --script res://tests/shot_pieces.gd -- <out.png> draft
##       a draft with the newest cards on offer (they wear NEW! stickers)
##   godot --script res://tests/shot_pieces.gd -- <out.png> trapdoor
##       two Trapdoors: one dropping open (red lamps), one about to (amber)
##   godot --script res://tests/shot_pieces.gd -- <out.png> glove
##       two Boxing Gloves: one mid-punch, one winding up
##   godot --script res://tests/shot_pieces.gd -- <out.png> ice
##       an Ice Patch with a marble skidding across it
##   godot --script res://tests/shot_pieces.gd -- <out.png> cannon
##       a Cannon with a marble loaded, and another aimed across the lane
##   godot --script res://tests/shot_pieces.gd -- <out.png> skee
##       the SKEE-JUMP arcade lane on the sports island
var game: Node
var _t := 0
var out := "user://shot_pieces.png"
var mode := "pieces"


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: mode = a[1]
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_d: float) -> bool:
	_t += 1
	if mode == "skee":
		if _t == 3:
			game.settings.player_count = 1
			game._enter_hub()
		if _t >= 6:
			var skee: SkeeJump = game.hub.sports.skee
			var m: Marble = game.hub.marbles[0]
			if _t == 6:
				m.global_position = skee.to_global(Vector3(-5.9, 1.1, 0.2))
				m.linear_velocity = -skee.global_basis.x * 2.0
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			game.camera.global_position = skee.to_global(Vector3(5.5, 3.4, 4.2))
			game.camera.look_at(skee.to_global(Vector3(-4.0, 0.3, 0)))
	elif _t == 3:
		game.force_theme = "beach"
		game.settings.player_count = 1
		game.settings.bot_count = 1
		game._setup_local_seats()
		game._new_match()
		game.menu.close()
	if mode == "draft":
		if _t == 4:
			game._start_draft()
			var db: DraftBuild = game.draft_build
			var ids := ["pop_bumper", "track_oil", "pendulum", "magnet", "track_zigzag", "bounce_pad", "track_hill"]
			for k in db.crate.size():
				db.crate[k] = ids[k % ids.size()]
		if _t > 4:
			game._phase_left = 99.0
	elif mode == "pieces":
		var b: CourseBuilder = game.builder
		if _t == 4:
			b.place("pop_bumper", Vector2(-1.0, -9.0), 0.0, 0)
			b.place("pop_bumper", Vector2(1.2, -10.0), 0.0, 0)
			b.place("bounce_pad", Vector2(0.0, -13.5), 0.0, 0)
			b.place("magnet", Vector2(-0.6, -18.0), 0.0, 0)
			b.place("pendulum", Vector2(0.0, -23.0), 0.0, 0)
		if _t == 5:
			game.hud.visible = false
		if _t >= 5:
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			var tr: Track = game.track
			var f := tr.world_frame_at(4.0)
			game.camera.global_position = f.origin + f.basis.y * 4.2 + f.basis.z * 1.5
			game.camera.look_at(tr.world_frame_at(17.0).origin)
	elif mode == "trapdoor":
		var b: CourseBuilder = game.builder
		if _t == 4:
			b.place("trapdoor", Vector2(-0.9, -8.5), 0.0, 1)
			b.place("trapdoor", Vector2(1.0, -11.5), 0.0, 0)
		if _t >= 5:
			game.hud.visible = false
			game.hud._ready_title.visible = false
			game.hud._ready_sub.visible = false
			# Hold the first one wide open and the second one in its warning.
			var doors: Array = b.placed.filter(func(p): return p.id == "trapdoor").map(func(p): return p.node)
			var wants := [Trapdoor.OPEN_AT + Trapdoor.SWING + 0.2, Trapdoor.WARN_AT + 0.05]
			for k in mini(doors.size(), 2):
				var door: Trapdoor = doors[k]
				door._t = wants[k] - door.phase_at(0.0) + Trapdoor.PERIOD
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			var tr: Track = game.track
			var f := tr.world_frame_at(5.0)
			game.camera.global_position = f.origin + f.basis.y * 3.0 + f.basis.z * 0.5
			game.camera.look_at(tr.world_frame_at(10.5).origin)
	elif mode == "glove":
		var b: CourseBuilder = game.builder
		if _t == 4:
			b.place("boxing_glove", Vector2(0.0, -8.5), 0.0, 1)
			b.place("boxing_glove", Vector2(0.0, -12.0), 180.0, 0)
		if _t >= 5:
			game.hud.visible = false
			game.hud._ready_title.visible = false
			game.hud._ready_sub.visible = false
			# Hold the first one at full stretch and the second one winding up.
			var gloves: Array = b.placed.filter(func(p): return p.id == "boxing_glove").map(func(p): return p.node)
			var wants := [BoxingGlove.PUNCH_AT + BoxingGlove.PUNCH_TIME + 0.05, BoxingGlove.PUNCH_AT - 0.06]
			for k in mini(gloves.size(), 2):
				var g: BoxingGlove = gloves[k]
				g._t = wants[k] - g.phase_at(0.0) + BoxingGlove.PERIOD
				g.set_physics_process(false)
				g._show(g.phase_at(g._t))
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			var tr: Track = game.track
			var f := tr.world_frame_at(5.0)
			game.camera.global_position = f.origin + f.basis.y * 3.0 + f.basis.x * 1.2 + f.basis.z * 0.5
			game.camera.look_at(tr.world_frame_at(10.5).origin)
	elif mode == "ice":
		var b: CourseBuilder = game.builder
		if _t == 4:
			print("ice placed: ", b.place("ice_patch", Vector2(-0.5, -7.0), 0.0, 1))
		if _t >= 5:
			game.hud.visible = false
			game.hud._ready_title.visible = false
			game.hud._ready_sub.visible = false
			# Park a marble on the ice so it's clear how big it is.
			var m: Marble = game.marbles[0]
			m.freeze = true
			m.global_position = b.lane_xform(Vector2(-0.3, -6.6), 0.0, 0.32).origin
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			var tr: Track = game.track
			var f := tr.world_frame_at(5.0)
			game.camera.global_position = f.origin + f.basis.y * 3.4 + f.basis.x * 0.6 + f.basis.z * 1.5
			game.camera.look_at(tr.world_frame_at(10.0).origin)
	elif mode == "cannon":
		var b: CourseBuilder = game.builder
		if _t == 4:
			print("cannons placed: ", b.place("cannon", Vector2(-0.5, -7.5), 0.0, 1),
					" ", b.place("cannon", Vector2(0.8, -10.5), 60.0, 0))
		if _t >= 5:
			game.hud.visible = false
			game.hud._ready_title.visible = false
			game.hud._ready_sub.visible = false
			# Hold a marble in the first one, fuse fizzing.
			var c: Cannon = b.placed.filter(func(p): return p.id == "cannon")[0].node
			var m: Marble = game.marbles[0]
			c.set_physics_process(false)
			game.set_process(false)   # (or the READY? words come back)
			c._loaded = m
			c._fuse = 0.5
			m.freeze = true
			m.global_position = c.seat()
			game.camera.set_process(false)
			game.camera.set_physics_process(false)
			var tr: Track = game.track
			var f := tr.world_frame_at(5.0)
			game.camera.global_position = f.origin + f.basis.y * 2.4 + f.basis.x * 1.6 + f.basis.z * 0.2
			game.camera.look_at(tr.world_frame_at(8.6).origin + Vector3.UP * 0.4)
	if _t == (30 if mode == "skee" else 80):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out)
		print("saved ", out)
		return true
	return false
