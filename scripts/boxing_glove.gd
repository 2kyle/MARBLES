class_name BoxingGlove
extends Node3D
## A big red boxing glove on a spring, in a little box at the side of the
## lane. Every few seconds it winds back (shaking, with its lamp blinking
## amber), then PUNCHES out across the lane and bats any marble in front of
## it sideways with a POW!. Knock a rival off the track with it and you get
## the TRAPPED! point. Hop over the glove, or time your run.
##
## Like the Trapdoor, every glove follows the roll's clock (Trapdoor.sync(),
## called from main.gd each physics frame), so online guests see it punch at
## the same moment as the host. Only the host does the punching; a guest's
## marbles move where the host says.
##
## Built pointing down its own -z: the catalog turns it 90 degrees so it
## punches across the lane, and turning the piece aims the punch (the build
## arrow shows which way).

## Player who placed this piece (-1 = part of the starting lane).
var placed_by := -1

## Seconds for one full cycle: rest, wind back, punch, pull back in.
const PERIOD := 2.8
## When each part of the cycle starts (seconds into it).
const WIND_AT := 1.8     # pulls back and shakes, lamp blinks amber
const PUNCH_AT := 2.3    # shoots out
const PUNCH_TIME := 0.1  # how long the punch takes to reach full stretch
const HOLD_TIME := 0.2   # stays out this long, then slides back in
## How far back the glove pulls while winding up (fraction of the reach).
const WIND_BACK := 0.18
## How hard a punch hits, in metres per second sideways (plus a little up).
const KICK := 8.5
const KICK_UP := 1.6

## Where the glove sits (before the piece is scaled up on the lane).
const BOX_Z := 0.72     # the spring box
const REST_Z := 0.34    # glove at rest, just in front of the box
const OUT_Z := -0.62    # glove at full stretch
const GLOVE_R := 0.2
const GLOVE_Y := 0.24

const LAMP_REST := Color(0.25, 1.0, 0.35)
const LAMP_WARN := Color(1.0, 0.7, 0.1)
const LAMP_PUNCH := Color(1.0, 0.15, 0.1)

var _t := 0.0
var _phase := 0.0
var _arm: Node3D
var _glove: AnimatableBody3D
var _hit: Area3D
var _spring: MeshInstance3D
var _lamp: StandardMaterial3D
## Marbles already punched this cycle (so one punch hits each marble once),
## and which cycle that was.
var _punched := {}
var _cycle := -1


func _init() -> void:
	# The punch zone painted on the floor, so you can see where it reaches.
	_box("Plate", Vector3(0.62, 0.02, BOX_Z - OUT_Z + GLOVE_R + 0.16),
			Vector3(0, 0.011, (BOX_Z + OUT_Z - GLOVE_R) / 2.0 + 0.04), self, Color(1.0, 0.8, 0.2))
	# The spring box: solid, so marbles bounce off it.
	var housing := StaticBody3D.new()
	housing.name = "Housing"
	add_child(housing)
	var box_size := Vector3(0.5, 0.5, 0.3)
	_box("Box", box_size, Vector3(0, box_size.y / 2.0, BOX_Z + 0.06), housing, Color(0.9, 0.15, 0.15))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	col.position = Vector3(0, box_size.y / 2.0, BOX_Z + 0.06)
	housing.add_child(col)
	# A lamp on top: green at rest, blinking amber winding up, red punching.
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = LAMP_REST
	_lamp.emission_enabled = true
	_lamp.emission = LAMP_REST
	_lamp.emission_energy_multiplier = 1.5
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var bulb := SphereMesh.new()
	bulb.radius = 0.08
	bulb.height = 0.12
	bulb.radial_segments = 8
	bulb.rings = 4
	lamp.mesh = bulb
	lamp.material_override = _lamp
	lamp.position = Vector3(0, box_size.y + 0.04, BOX_Z + 0.06)
	housing.add_child(lamp)

	# The arm: a spring from the box to the glove (stretched each frame).
	_arm = Node3D.new()
	_arm.name = "Arm"
	_arm.position.y = GLOVE_Y
	add_child(_arm)
	_spring = MeshInstance3D.new()
	_spring.name = "Spring"
	var coil := CylinderMesh.new()
	coil.top_radius = 0.07
	coil.bottom_radius = 0.07
	coil.height = 1.0
	coil.radial_segments = 8
	coil.rings = 0
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.77, 0.8)
	coil.material = steel
	_spring.mesh = coil
	_spring.set_meta("no_footprint", true)   # the floor plate covers its reach
	_arm.add_child(_spring)

	# The glove itself: solid (an AnimatableBody3D, like the Pendulum's
	# ball), plus a slightly bigger zone that does the punching.
	_glove = AnimatableBody3D.new()
	_glove.name = "Glove"
	_glove.sync_to_physics = false
	var gcol := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = GLOVE_R
	gcol.shape = ball
	_glove.add_child(gcol)
	var red := Color(0.95, 0.12, 0.12)
	var fist := _sphere("Fist", GLOVE_R, Vector3.ZERO, red)
	fist.scale = Vector3(1.0, 0.92, 1.12)
	_glove.add_child(fist)
	_glove.add_child(_sphere("Thumb", GLOVE_R * 0.45, Vector3(GLOVE_R * 0.85, GLOVE_R * 0.2, 0.02), red))
	var cuff := MeshInstance3D.new()
	cuff.name = "Cuff"
	var cm := CylinderMesh.new()
	cm.top_radius = GLOVE_R * 0.8
	cm.bottom_radius = GLOVE_R * 0.8
	cm.height = 0.14
	cm.radial_segments = 12
	cm.rings = 0
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.97, 0.95, 0.9)
	cm.material = white
	cuff.mesh = cm
	cuff.rotation.x = PI / 2.0
	cuff.position.z = GLOVE_R + 0.03
	_glove.add_child(cuff)
	_arm.add_child(_glove)

	_hit = Area3D.new()
	_hit.name = "Hit"
	_hit.collision_layer = 0
	_hit.collision_mask = 2   # marbles
	_hit.monitorable = false
	var hcol := CollisionShape3D.new()
	var hball := SphereShape3D.new()
	hball.radius = GLOVE_R + 0.14
	hcol.shape = hball
	_hit.add_child(hcol)
	_glove.add_child(_hit)
	_show(0.0)


func _box(name_: String, size: Vector3, pos: Vector3, parent: Node3D, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)


func _sphere(name_: String, r: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	return mi


func _ready() -> void:
	add_to_group("gloves")   # bots look for these to hop over


## Where this glove is in its cycle (0 to PERIOD) at clock time `t`.
## Different gloves start at different points, from where they sit.
func phase_at(t: float) -> float:
	var p := global_position
	return fposmod(t + p.x * 1.1 + p.z * 0.9, PERIOD)


## How far out the glove is at cycle time `ph`: 0 at rest, 1 at full
## stretch, a little below 0 while it winds back.
static func reach(ph: float) -> float:
	if ph < WIND_AT:
		return 0.0
	if ph < PUNCH_AT:
		return -WIND_BACK * ease((ph - WIND_AT) / (PUNCH_AT - WIND_AT), 0.5)
	if ph < PUNCH_AT + PUNCH_TIME:
		return lerpf(-WIND_BACK, 1.0, (ph - PUNCH_AT) / PUNCH_TIME)
	if ph < PUNCH_AT + PUNCH_TIME + HOLD_TIME:
		return 1.0
	var back := (ph - PUNCH_AT - PUNCH_TIME - HOLD_TIME) / (PERIOD - PUNCH_AT - PUNCH_TIME - HOLD_TIME)
	return 1.0 - clampf(back, 0.0, 1.0)


## True while the punch is flying out or held out (it hits marbles then).
static func punching(ph: float) -> bool:
	return ph >= PUNCH_AT and ph < PUNCH_AT + PUNCH_TIME + HOLD_TIME


## True from the wind-up until the glove is back in (bots hop).
func dangerous() -> bool:
	return _phase >= WIND_AT


## The way this glove punches, in the world (flat, length 1).
func punch_dir() -> Vector3:
	var d := -global_basis.z
	d.y = 0.0
	return d.normalized()


func _physics_process(delta: float) -> void:
	# Our own clock, following the shared roll clock while it runs (eased,
	# because a guest's copy only updates about 30 times a second).
	_t += delta
	if Trapdoor._clock_live:
		if absf(Trapdoor._clock - _t) > 0.25:
			_t = Trapdoor._clock
		else:
			_t += (Trapdoor._clock - _t) * 0.2
	_phase = phase_at(_t)
	_show(_phase)
	var cycle := floori((_t + global_position.x * 1.1 + global_position.z * 0.9) / PERIOD)
	if cycle != _cycle:
		_cycle = cycle
		_punched.clear()
	if punching(_phase) and not Trapdoor._mirror:
		for body in _hit.get_overlapping_bodies():
			_punch(body)


func _show(ph: float) -> void:
	var r := reach(ph)
	var shake := 0.0
	if ph >= WIND_AT and ph < PUNCH_AT:
		shake = sin(ph * 80.0) * 0.025
	var z := lerpf(REST_Z, OUT_Z, r)
	_glove.position = Vector3(shake, 0, z)
	# The spring runs from the box to the back of the glove.
	var from := BOX_Z - 0.09
	var to := z + GLOVE_R * 0.8
	_spring.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(1, maxf(from - to, 0.02), 1)),
			Vector3(shake, 0, (from + to) / 2.0))
	var lamp := LAMP_REST
	if punching(ph):
		lamp = LAMP_PUNCH
	elif ph >= WIND_AT:
		lamp = LAMP_WARN if fmod(ph - WIND_AT, 0.16) < 0.08 else LAMP_WARN.darkened(0.7)
	_lamp.albedo_color = lamp
	_lamp.emission = lamp


func _punch(body: Node) -> void:
	if not body is Marble:
		return
	var m := body as Marble
	if m.out or m.arrived or _punched.has(m):
		return
	_punched[m] = true
	var dir := punch_dir()
	# Keep the marble's speed down the lane, but swap its sideways speed
	# for the punch.
	var v := m.linear_velocity
	v -= dir * v.dot(dir)
	m.linear_velocity = v + dir * KICK + Vector3.UP * KICK_UP
	m.wince(6.0)
	m.pop_word("POW!", Color(1.0, 0.35, 0.3), true)
