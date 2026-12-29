class_name HauntGhost
extends Node3D
## The little ghost that pops out of a haunted piece (see Haunt): a
## see-through bedsheet in its owner's colour, with big dark eyes. It
## stretches up out of the piece, wobbles, and fades. Just a picture.

## Seconds on screen.
const LIFE := 1.3
const TALL := 1.5
const SIZE := 1.2

static var _sheet: ArrayMesh

var _age := 0.0
var _body: MeshInstance3D
var _mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D


## Pop one out at world position `at`. `parent` is any node in the world.
static func spawn(parent: Node, at: Vector3, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var g := HauntGhost.new()
	g._build(color)
	parent.add_child(g)
	g.global_position = at
	g._pose()


func _build(color: Color) -> void:
	add_to_group("haunt_ghosts")
	_mat = _paint(color.lerp(Color.WHITE, 0.55))
	_eye_mat = _paint(Color(0.1, 0.05, 0.16))
	_eye_mat.render_priority = 1   # always drawn over the sheet
	_body = MeshInstance3D.new()
	_body.mesh = _sheet_mesh()
	_body.material_override = _mat
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	# Two eyes and a round "ooo" mouth on the side facing the camera.
	for spot in [[Vector3(-0.17, 1.08, 0.40), 0.085], [Vector3(0.17, 1.08, 0.40), 0.085], [Vector3(0, 0.82, 0.46), 0.1]]:
		var dot := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = spot[1]
		ball.height = spot[1] * 2.6
		ball.radial_segments = 8
		ball.rings = 4
		dot.mesh = ball
		dot.material_override = _eye_mat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.position = spot[0]
		_body.add_child(dot)


static func _paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.albedo_color = color
	return m


## A round-topped sheet with a wavy hem, made once and shared.
static func _sheet_mesh() -> ArrayMesh:
	if _sheet:
		return _sheet
	const AROUND := 16
	# How wide the sheet is at each height, from the hem to the top.
	var rings := [[0.0, 0.62], [0.35, 0.52], [0.8, 0.48], [1.15, 0.42], [1.38, 0.26], [TALL, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size() - 1:
		for i in AROUND:
			var a := _sheet_point(rings[r], i, AROUND, r == 0)
			var b := _sheet_point(rings[r], i + 1, AROUND, r == 0)
			var c := _sheet_point(rings[r + 1], i + 1, AROUND, false)
			var d := _sheet_point(rings[r + 1], i, AROUND, false)
			for v in [a, c, b, a, d, c]:
				st.add_vertex(v)
	_sheet = st.commit()
	return _sheet


static func _sheet_point(ring: Array, i: int, around: int, hem: bool) -> Vector3:
	var a := TAU * i / around
	var y: float = ring[0] + (0.16 if hem and i % 2 == 0 else 0.0)
	return Vector3(sin(a) * ring[1], y, cos(a) * ring[1])


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_pose()


func _pose() -> void:
	var t := _age / LIFE
	# Shoot up tall and thin, spring back, then drift up and fade.
	var spring := exp(-t * 9.0) * cos(t * 26.0)
	var grow := clampf(t * 9.0, 0.05, 1.0)
	_body.scale = Vector3(1.0 - 0.35 * spring, 1.0 + 0.5 * spring, 1.0 - 0.35 * spring) * grow * SIZE
	_body.position.y = 0.6 + t * 0.7
	_body.rotation.z = sin(_age * 11.0) * 0.12
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to := cam.global_position - global_position
		global_rotation = Vector3(0, atan2(to.x, to.z), 0)
	var a := 1.0 - smoothstep(0.6, 1.0, t)
	_mat.albedo_color.a = 0.88 * a
	_eye_mat.albedo_color.a = a
