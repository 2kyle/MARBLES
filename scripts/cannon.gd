class_name Cannon
extends Node3D
## A stubby circus cannon. Roll into it and it swallows your marble (GULP!),
## the fuse fizzes for a moment while your marble peeks out of the barrel,
## then BOOM! you're fired high through the air, the way it points. Turn it
## to aim: down the lane for a flying shortcut, or sideways to shoot rivals
## clean over the wall for the TRAPPED! point.
##
## It holds one marble at a time, and each marble can be fired once per
## frame (so nobody gets stuck in a loop). After that, or while it's busy,
## it's a solid lump to steer round.
##
## Online, only the host catches and fires marbles. A guest's copy watches
## for a marble sitting in the barrel, so it fizzes and booms there too.

## Player who placed this piece (-1 = part of the starting lane).
var placed_by := -1

## Seconds from GULP! to BOOM!.
const FUSE_TIME := 0.8
## How hard it fires: along the way it points, and up (metres per second).
const POWER := 8.5
const POWER_UP := 4.6
## Seconds after the shot before the marble can steer again.
const FLY_TIME := 0.35

## The shape (before the piece is scaled up on the lane).
const PIVOT := Vector3(0, 0.42, 0.08)   # where the barrel sits on its cart
const PITCH := 0.45                     # how far the barrel tips up (radians)
const BARREL_R := 0.25
const BARREL_LEN := 0.52                # from the pivot to the muzzle
const SEAT_AT := 0.6                    # where the marble sits, along the barrel

const SPARK := Color(1.0, 0.75, 0.2)

var _barrel: Node3D
var _spark: MeshInstance3D
var _zone: Area3D
## The marble in the barrel, and how long it's been there.
var _loaded: Marble = null
var _fuse := 0.0
## Marbles this cannon has already fired this frame.
var _fired := {}
## Kick-back after a shot: 1 just fired, 0 settled.
var _kick := 0.0


func _init() -> void:
	# The cart: a wooden bed on two wheels.
	var body := StaticBody3D.new()
	body.name = "Body"
	add_child(body)
	_box("Cart", Vector3(0.44, 0.12, 0.8), Vector3(0, 0.1, 0.08), body, Color(0.6, 0.4, 0.25))
	for side in [-1.0, 1.0]:
		var n := "L" if side < 0.0 else "R"
		var wheel := _tube("Wheel" + n, 0.2, 0.08, body, Color(0.95, 0.3, 0.36))
		wheel.position = Vector3(side * 0.29, 0.2, 0.12)
		wheel.rotation.z = PI / 2.0
		var hub := _tube("Hub" + n, 0.06, 0.1, body, Color(1.0, 0.8, 0.3))
		hub.position = wheel.position
		hub.rotation.z = PI / 2.0
	var cart_col := CollisionShape3D.new()
	var cart_shape := BoxShape3D.new()
	cart_shape.size = Vector3(0.64, 0.4, 0.8)
	cart_col.shape = cart_shape
	cart_col.position = Vector3(0, 0.2, 0.08)
	body.add_child(cart_col)

	# The barrel, tipped up and pointing down the piece's own -z.
	_barrel = Node3D.new()
	_barrel.name = "Barrel"
	_barrel.position = PIVOT
	_barrel.rotation.x = PITCH
	add_child(_barrel)
	var tube := _tube("Tube", BARREL_R, BARREL_LEN + 0.1, _barrel, Color(0.2, 0.25, 0.55))
	tube.position.z = -(BARREL_LEN - 0.1) / 2.0
	tube.rotation.x = -PI / 2.0
	var back := _ball("Back", BARREL_R, Vector3(0, 0, 0.1), _barrel, Color(0.2, 0.25, 0.55))
	back.scale.z = 0.6
	var lip := _tube("Lip", BARREL_R + 0.05, 0.1, _barrel, Color(1.0, 0.8, 0.3))
	lip.position.z = -BARREL_LEN + 0.02
	lip.rotation.x = -PI / 2.0
	var hole := _tube("Hole", BARREL_R - 0.03, 0.02, _barrel, Color(0.04, 0.03, 0.05))
	hole.position.z = -BARREL_LEN - 0.03
	hole.rotation.x = -PI / 2.0
	var fuse := _tube("Fuse", 0.02, 0.14, _barrel, Color(0.9, 0.85, 0.7))
	fuse.position = Vector3(0, BARREL_R + 0.05, 0.04)
	# The fuse's spark: only there while a marble is loaded.
	_spark = _ball("Spark", 0.07, Vector3(0, BARREL_R + 0.14, 0.04), _barrel, SPARK)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = SPARK
	_spark.material_override = glow
	_spark.set_meta("no_footprint", true)
	_spark.visible = false
	# Solid, but stopping short of the muzzle where the marble sits.
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = BARREL_R
	shape.height = 0.5
	col.shape = shape
	col.transform = Transform3D(Basis(Vector3.RIGHT, PITCH), PIVOT) \
			* Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.08))
	body.add_child(col)

	# Touch the cart anywhere and it swallows you.
	_zone = Area3D.new()
	_zone.name = "Zone"
	_zone.collision_layer = 0
	_zone.collision_mask = 2   # marbles
	_zone.monitorable = false
	var zcol := CollisionShape3D.new()
	var zbox := BoxShape3D.new()
	zbox.size = Vector3(0.78, 0.6, 1.0)
	zcol.shape = zbox
	zcol.position = Vector3(0, 0.3, 0.04)
	_zone.add_child(zcol)
	add_child(_zone)


func _box(name_: String, size: Vector3, pos: Vector3, parent: Node3D, col: Color) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_part(name_, bm, parent, col).position = pos


func _tube(name_: String, r: float, length: float, parent: Node3D, col: Color) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = length
	cm.radial_segments = 16
	cm.rings = 0
	return _part(name_, cm, parent, col)


func _ball(name_: String, r: float, pos: Vector3, parent: Node3D, col: Color) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 7
	var mi := _part(name_, sm, parent, col)
	mi.position = pos
	return mi


func _part(name_: String, mesh: PrimitiveMesh, parent: Node3D, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mesh.material = mat
	mi.mesh = mesh
	parent.add_child(mi)
	return mi


## Where a loaded marble sits: in the mouth of the barrel.
func seat() -> Vector3:
	return to_global(PIVOT + Basis(Vector3.RIGHT, PITCH) * Vector3(0, 0, -SEAT_AT))


## The speed and direction a marble leaves at.
func shot() -> Vector3:
	return -global_basis.z.normalized() * POWER + global_basis.y.normalized() * POWER_UP


func _physics_process(delta: float) -> void:
	if not _zone.monitoring:
		return   # a see-through preview in the build phase
	if Trapdoor._mirror:
		_watch(delta)
		return
	if not Trapdoor._clock_live or Trapdoor._clock < 0.0:
		# Between rolls (or counting down to one): let go without firing (the game puts every
		# marble back at the start), and everyone gets a new go next frame.
		_loaded = null
		_fired.clear()
		return
	if _loaded == null:
		for b in _zone.get_overlapping_bodies():
			if b is Marble and _can_load(b):
				_load(b)
				break
	elif not is_instance_valid(_loaded) or _loaded.out or _loaded.arrived:
		_loaded = null
	else:
		_loaded.global_position = seat()
		_fuse += delta
		if _fuse >= FUSE_TIME:
			_fire()


func _can_load(m: Marble) -> bool:
	return not (m.out or m.arrived or m.freeze or _fired.has(m))


func _load(m: Marble) -> void:
	_loaded = m
	_fuse = 0.0
	_fired[m] = true
	m.freeze = true
	m.linear_velocity = Vector3.ZERO
	m.angular_velocity = Vector3.ZERO
	m.global_position = seat()
	m.pop_word("GULP!", Color(1.0, 0.8, 0.3), true)


func _fire() -> void:
	var m := _loaded
	_loaded = null
	m.freeze = false
	m.linear_velocity = shot()
	m.no_steer_time = FLY_TIME
	m.flung_by = placed_by   # a long fall still counts as TRAPPED!
	m.wince(6.0)
	m.squash(-0.3)
	_boom()


## A guest's copy: the host moves the marbles, so just notice one sitting
## in the barrel, and go BOOM! when it leaves.
func _watch(delta: float) -> void:
	var now: Marble = null
	# (Zones can't see frozen marbles, and a guest's are all frozen, so ask
	# the physics what's at the seat instead.)
	var q := PhysicsPointQueryParameters3D.new()
	q.position = seat()
	q.collision_mask = 2
	for hit in get_world_3d().direct_space_state.intersect_point(q, 4):
		var m := hit.collider as Marble
		if m and not m.out and m.global_position.distance_to(q.position) < 0.15:
			now = m
	if now:
		if now != _loaded:
			_fuse = 0.0
			now.pop_word("GULP!", Color(1.0, 0.8, 0.3), true)
		_fuse += delta
	elif _loaded and _fuse > FUSE_TIME * 0.5:
		_boom()
	_loaded = now


## The kick-back, the word and a puff of smoke.
func _boom() -> void:
	_kick = 1.0
	PopText.spawn(self, seat() + Vector3.UP * 0.8, "BOOM!", Color(1.0, 0.5, 0.25), 1.2)
	var smoke := CPUParticles3D.new()
	smoke.one_shot = true
	smoke.emitting = false
	smoke.amount = 18
	smoke.lifetime = 0.6
	smoke.explosiveness = 1.0
	smoke.direction = Vector3(0, sin(PITCH), -cos(PITCH))
	smoke.spread = 35.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 3.0
	smoke.gravity = Vector3(0, 0.6, 0)
	var puff := SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.18
	puff.radial_segments = 6
	puff.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.95, 0.93, 0.9)
	puff.material = mat
	smoke.mesh = puff
	add_child(smoke)
	smoke.global_position = seat()
	smoke.emitting = true
	get_tree().create_timer(1.2).timeout.connect(smoke.queue_free)


func _process(delta: float) -> void:
	_kick = maxf(_kick - delta * 2.5, 0.0)
	var shake := 0.0
	_spark.visible = is_instance_valid(_loaded)
	if _spark.visible:
		# Fizzing: the spark flickers and the barrel trembles, more and more.
		var k := clampf(_fuse / FUSE_TIME, 0.0, 1.0)
		_spark.scale = Vector3.ONE * (1.0 + 0.6 * k + 0.4 * sin(_fuse * 60.0))
		shake = sin(_fuse * 90.0) * 0.012 * k
	_barrel.position = PIVOT + Basis(Vector3.RIGHT, PITCH) * Vector3(shake, 0, _kick * _kick * 0.14)
