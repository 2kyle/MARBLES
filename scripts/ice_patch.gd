class_name IcePatch
extends Area3D
## A slippery patch of ice in the lane. While a marble is on it, steering
## does nothing: it slides on with whatever speed and direction it had when
## it hit the ice, and the ice even keeps it gliding a little. Line up your
## run before you reach it, or hop to get across. A "SLIP!" pops up when a
## marble skids onto it.
##
## Nothing on it moves, so it behaves the same on every computer online.

## Player who placed this piece (-1 = part of the starting lane).
var placed_by := -1

## Size of the ice (before the piece is scaled up on the lane).
const W := 1.3   # across the lane
const L := 1.8   # down the lane
## How long steering stays off after the marble leaves the ice (seconds),
## so it slides clear of the edge before it can steer again.
const SLIDE_OFF := 0.15
## Extra push along the way the marble is going (metres per second, every
## second), so the ice feels slippery instead of sticky. Not above GLIDE_MAX.
const GLIDE := 1.6
const GLIDE_MAX := 9.0

const ICE := Color(0.72, 0.9, 1.0)
const FROST := Color(0.93, 0.97, 1.0)

## Marbles on the ice right now (so SLIP! pops once per visit).
var _on: Dictionary = {}


func _init() -> void:
	collision_layer = 0
	collision_mask = 2   # marbles
	monitorable = false
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(W * 0.95, 0.5, L * 0.95)
	col.shape = box
	col.position.y = 0.25
	add_child(col)

	_add_box("Frost", Vector3(W + 0.12, 0.012, L + 0.12), Vector3(0, 0.02, 0), FROST)
	_add_box("Ice", Vector3(W, 0.02, L), Vector3(0, 0.03, 0), ICE)
	# A few white cracks across the ice.
	var cracks := [
		[Vector3(-0.25, 0, -0.45), 0.55, 30.0],
		[Vector3(0.2, 0, -0.2), 0.45, -55.0],
		[Vector3(-0.1, 0, 0.35), 0.6, 75.0],
		[Vector3(0.35, 0, 0.55), 0.35, 10.0],
	]
	for i in cracks.size():
		var c: Array = cracks[i]
		var mi := _add_box("Crack%d" % i, Vector3(c[1], 0.006, 0.025), c[0] + Vector3(0, 0.043, 0), FROST)
		mi.rotation.y = deg_to_rad(c[2])
	# Little snow lumps on the corners, so it reads as ice from far away.
	var k := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lump := MeshInstance3D.new()
			lump.name = "Snow%d" % k
			var sphere := SphereMesh.new()
			sphere.radius = 0.11
			sphere.height = 0.12
			sphere.radial_segments = 8
			sphere.rings = 4
			var mat := StandardMaterial3D.new()
			mat.albedo_color = FROST
			sphere.material = mat
			lump.mesh = sphere
			lump.position = Vector3(sx * (W / 2.0 + 0.02), 0.03, sz * (L / 2.0 + 0.02))
			add_child(lump)
			k += 1


func _add_box(name_: String, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	add_child(mi)
	return mi


func _ready() -> void:
	add_to_group("ice_patches")


func _physics_process(delta: float) -> void:
	if not monitoring:
		return
	var now := {}
	for body in get_overlapping_bodies():
		if not body is Marble:
			continue
		var m := body as Marble
		if m.out or m.arrived:
			continue
		now[m] = true
		slide(m, delta)
		if not _on.has(m):
			m.pop_word("SLIP!", Color(0.55, 0.85, 1.0))
	_on = now


## One physics frame of `m` on the ice: no steering, and a little glide
## along the way it's already rolling.
static func slide(m: Marble, delta: float) -> void:
	m.no_steer_time = maxf(m.no_steer_time, SLIDE_OFF)
	var flat := Vector3(m.linear_velocity.x, 0.0, m.linear_velocity.z)
	var speed := flat.length()
	if speed > 0.3 and speed < GLIDE_MAX:
		m.linear_velocity += flat / speed * GLIDE * delta
