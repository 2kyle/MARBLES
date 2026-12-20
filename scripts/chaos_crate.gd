class_name ChaosCrate
extends Node3D
## CHAOS CRATE: now and then, after everyone has built, a wooden crate
## falls out of the sky onto the track, bursts open with a "CHAOS CRATE!"
## shout and leaves a surprise piece that nobody picked. The piece belongs
## to nobody: it has a grey flag and a yellow warning sign, and it never
## gives anyone TRAPPED! points or knock-out points.
##
## How it decides (all on the host; online guests are told the result):
##   - Never on frame 1, and only with Settings > CHAOS CRATE switched on.
##   - Each later frame has a CHANCE in 4 of a crate.
##   - The dice are seeded from the track's scenery seed and the frame
##     number, so the same track always gets the same crates. In the DAILY
##     CHALLENGE that seed comes from the date, so everyone gets the same
##     crates that day.
##   - The spot is found with the same checks players' pieces use
##     (CourseBuilder.nearest_free), so it never pokes through a wall or
##     sits on another piece.
##
## This script is also the falling crate you see: drop() makes one.

## How likely a crate is on each frame after the first (0.25 = 1 in 4).
const CHANCE := 0.25
## Grey: the colour of the flag on a piece nobody owns.
const FLAG_COLOR := Color(0.62, 0.62, 0.66)
## How high above the track the crate starts falling, in metres.
const DROP_HEIGHT := 16.0
## Seconds the fall takes.
const FALL_TIME := 0.8

## The piece that pops out (hidden until the crate opens).
var piece: Node3D
var _box: MeshInstance3D
var _age := 0.0
var _opened := false
var _land := Vector3.ZERO
## How high the warning sign floats over the track (just above the piece).
var sign_height := 1.9


## Should frame `frame` get a crate, and which piece where? Returns {} for
## no crate, or {"id", "along", "x", "angle"}: `along` is 0..1 down the
## build area and `x` is -1..1 across it (see find_spot()).
## `off`: pieces switched off on the PIECES page; if that's all of them,
## no crate.
static func roll(seed_value: int, frame: int, on: bool, chance := CHANCE, off: Array = []) -> Dictionary:
	if not on or frame <= 1:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, frame, "chaos crate"])
	if rng.randf() >= chance:
		return {}
	var pool := pieces().filter(func(id): return not off.has(id))
	if pool.is_empty():
		return {}
	return {
		"id": pool[rng.randi_range(0, pool.size() - 1)],
		"along": rng.randf_range(0.15, 0.85),
		"x": rng.randf_range(-0.7, 0.7),
		"angle": rng.randi_range(-3, 3) * 15.0,
	}


## The pieces a crate can hold: ordinary one-part pieces that stay on the
## lane (no track cards, no bombs, no two-part teleporters).
static func pieces() -> Array:
	var out := []
	for id in PieceCatalog.ids():
		if PieceCatalog.info(id).kind == "piece" and PieceCatalog.parts(id) == 1:
			out.append(id)
	return out


## Where a rolled crate can land: the closest free spot to where the dice
## wanted it, using the same checks as players' pieces. Tries nearer the
## middle and straight on if it won't fit, then gives up (no crate this
## time). Returns {"id", "pos", "angle"} or null.
static func find_spot(builder: CourseBuilder, plan: Dictionary) -> Variant:
	var z := lerpf(builder.top_z, builder.bottom_z(), plan.along)
	for tries in [[plan.x, plan.angle], [plan.x * 0.4, plan.angle], [0.0, 0.0]]:
		var want := builder.clamp_pos(Vector2(tries[0] * builder.half_width, z))
		var spot = builder.nearest_free(plan.id, want, tries[1])
		if spot != null and builder.can_place(plan.id, spot, tries[1]):
			return {"id": plan.id, "pos": spot, "angle": tries[1]}
	return null


## Put the crate's piece on the lane (owned by nobody) and start the
## falling-crate show. Returns false if the spot was blocked after all.
static func drop(builder: CourseBuilder, id: String, pos: Vector2, angle: float) -> bool:
	if not builder.place(id, pos, angle, CourseBuilder.NOBODY):
		return false
	var crate := ChaosCrate.new()
	crate.name = "ChaosCrate"
	crate.piece = builder.last_placed
	crate._land = builder.lane_xform(pos, 0.0, 0.6).origin
	crate.sign_height = builder.footprint(id).top + 1.0
	builder.add_child(crate)
	return true


func _ready() -> void:
	if piece:
		piece.visible = false
		_add_warning_sign(piece, sign_height)
	_box = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2, 1.2, 1.2)
	_box.mesh = mesh
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.66, 0.42, 0.2)
	_box.material_override = wood
	add_child(_box)
	# Dark planks across each side, and a big "?" so it reads as a surprise.
	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_color = Color(0.36, 0.2, 0.08)
	for k in 2:
		var plank := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.24, 0.16, 1.24) if k == 0 else Vector3(0.16, 1.24, 1.24)
		plank.mesh = pm
		plank.material_override = plank_mat
		_box.add_child(plank)
	for side in [Vector3(0, 0, 0.63), Vector3(0, 0, -0.63), Vector3(0.63, 0, 0), Vector3(-0.63, 0, 0)]:
		var q := Label3D.new()
		q.text = "?"
		q.font = PopText.FONT
		q.font_size = 96
		q.pixel_size = 0.009
		q.outline_size = 16
		q.modulate = Color(1.0, 0.85, 0.2)
		q.outline_modulate = Color(0.1, 0.05, 0.0)
		q.position = side
		q.look_at_from_position(side, side * 2.0, Vector3.UP)
		q.rotate_object_local(Vector3.UP, PI)
		_box.add_child(q)
	global_position = _land + Vector3.UP * DROP_HEIGHT


func _process(delta: float) -> void:
	_age += delta
	if not _opened:
		var t := clampf(_age / FALL_TIME, 0.0, 1.0)
		global_position = _land + Vector3.UP * DROP_HEIGHT * (1.0 - t * t)
		_box.rotation.y = t * 2.5
		if t >= 1.0:
			_open()
		return
	# After opening: the box puffs up and vanishes, the piece springs out.
	var k := clampf((_age - FALL_TIME) / 0.3, 0.0, 1.0)
	_box.scale = Vector3.ONE * (1.0 + k * 0.6) * (1.0 - k)
	if k >= 1.0:
		queue_free()


func _open() -> void:
	_opened = true
	if is_instance_valid(piece):
		piece.visible = true
		var full := piece.scale
		piece.scale = full * 0.2
		piece.create_tween().tween_property(piece, "scale", full, 0.35) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	PopText.spawn(self, _land + Vector3.UP * 2.4, "CHAOS CRATE!", Color(1.0, 0.75, 0.15), 2.0)


## A yellow triangle warning sign with a "!", floating over
## the piece (no collisions, so marbles roll straight through it).
static func _add_warning_sign(node: Node3D, height: float) -> void:
	var board := Node3D.new()
	board.name = "WarningSign"
	# Undo the piece's own size so every sign is the same size.
	var s: float = node.scale.x if node.scale.x != 0.0 else 1.0
	board.scale = Vector3.ONE / s
	board.position = Vector3(0, height / s, 0)
	var tri := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 1.05, 0.06)
	tri.mesh = prism
	tri.set_meta("no_footprint", true)
	var yellow := StandardMaterial3D.new()
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yellow.albedo_color = Color(1.0, 0.82, 0.1)
	yellow.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Always turned to face the camera (round the up axis), like the labels.
	yellow.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	yellow.billboard_keep_scale = true
	tri.material_override = yellow
	tri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.add_child(tri)
	var mark := Label3D.new()
	mark.text = "!"
	mark.font = PopText.FONT
	mark.font_size = 96
	mark.pixel_size = 0.008
	mark.modulate = Color(0.1, 0.05, 0.0)
	mark.position = Vector3(0, -0.14, 0)
	mark.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	mark.no_depth_test = true   # (else it flickers against the triangle)
	mark.render_priority = 2
	board.add_child(mark)
	node.add_child(board)
