class_name Trapdoor
extends Area3D
## A trapdoor in the lane. Two wooden doors sit flat most of the time, so
## marbles roll straight over. Every few seconds the corner lamps blink
## amber, the doors rattle, and then they drop open: a marble on them falls
## in and is out for the frame (whoever placed it gets the +2, like a
## gutter cut). Hop over it, or time your run.
##
## Every trapdoor follows the same clock during the countdown and the roll
## (main.gd calls sync() each physics frame), so online guests see the doors
## open at the same moment as the host. Different trapdoors start at
## different points in their cycle, worked out from where they sit, which
## is the same on every computer too.

## Player who placed this piece (-1 = part of the starting lane).
var placed_by := -1

## Seconds for one full cycle: shut, warning, open, shut again.
const PERIOD := 3.2
## When each part of the cycle starts (seconds into it).
const WARN_AT := 1.6     # lamps blink amber, doors rattle
const OPEN_AT := 2.2     # doors start to drop
const SHUT_AT := 3.0     # doors start to close
## How long the doors take to swing open or shut.
const SWING := 0.2
## How far the doors swing down, in degrees.
const OPEN_DEG := 100.0
## A marble falls in once the doors are this far open (0 shut, 1 open).
const FALL_OPEN := 0.6

## Size of the hole (before the piece is scaled up on the lane).
const W := 1.3   # across the lane
const L := 1.0   # down the lane

const LAMP_SHUT := Color(0.25, 1.0, 0.35)
const LAMP_WARN := Color(1.0, 0.7, 0.1)
const LAMP_OPEN := Color(1.0, 0.15, 0.1)

## The shared clock (seconds into the roll; negative during the countdown),
## whether it's running, and whether this computer is an online guest.
static var _clock := 0.0
static var _clock_live := false
static var _mirror := false

var _t := 0.0
var _doors: Array[Node3D] = []
var _lamps: Array[StandardMaterial3D] = []
var _open := 0.0
var _phase := 0.0


## main.gd, every physics frame: `live` while counting down or rolling.
## A guest (`mirror`) only shows the doors; the host decides who falls in.
static func sync(live: bool, clock: float, mirror: bool) -> void:
	_clock_live = live
	_clock = clock
	_mirror = mirror


func _init() -> void:
	collision_layer = 0
	collision_mask = 2   # marbles
	monitorable = false
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(W * 0.85, 0.3, L * 0.85)
	col.shape = box
	col.position.y = 0.15
	add_child(col)

	_add_box("Rim", Vector3(W + 0.16, 0.015, L + 0.16), Vector3(0, 0.022, 0), self, Color(1.0, 0.8, 0.2))
	_add_box("Hole", Vector3(W, 0.02, L), Vector3(0, 0.034, 0), self, Color(0.06, 0.04, 0.08))
	for side in [-1.0, 1.0]:
		# Each door hangs on a hinge along its outer edge.
		var hinge := Node3D.new()
		hinge.name = "HingeL" if side < 0.0 else "HingeR"
		hinge.position = Vector3(side * W / 2.0, 0.05, 0)
		add_child(hinge)
		_add_box("Door", Vector3(W / 2.0 - 0.02, 0.03, L - 0.04), Vector3(-side * (W / 4.0), 0.0, 0), hinge, Color(0.6, 0.4, 0.24))
		_doors.append(hinge)
	# A lamp on each corner: green shut, blinking amber, red open.
	var k := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = LAMP_SHUT
			mat.emission_enabled = true
			mat.emission = LAMP_SHUT
			mat.emission_energy_multiplier = 1.5
			var lamp := MeshInstance3D.new()
			lamp.name = "Lamp%d" % k
			var sphere := SphereMesh.new()
			sphere.radius = 0.08
			sphere.height = 0.1
			sphere.radial_segments = 8
			sphere.rings = 4
			lamp.mesh = sphere
			lamp.material_override = mat
			lamp.position = Vector3(sx * (W / 2.0 + 0.03), 0.04, sz * (L / 2.0 + 0.03))
			add_child(lamp)
			_lamps.append(mat)
			k += 1
	_show(0.0)


func _add_box(name_: String, size: Vector3, pos: Vector3, parent: Node3D, col: Color) -> void:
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


## Where this trapdoor is in its cycle (0 to PERIOD) at clock time `t`.
func phase_at(t: float) -> float:
	var p := global_position
	return fposmod(t + p.x * 1.3 + p.z * 0.7, PERIOD)


## How far open the doors are at cycle time `ph`: 0 shut, 1 wide open.
static func openness(ph: float) -> float:
	if ph < OPEN_AT:
		return 0.0
	if ph < OPEN_AT + SWING:
		return (ph - OPEN_AT) / SWING
	if ph < SHUT_AT:
		return 1.0
	return clampf(1.0 - (ph - SHUT_AT) / SWING, 0.0, 1.0)


func _ready() -> void:
	add_to_group("trapdoors")   # bots look for these to hop over


## True from the amber warning until the doors are shut again (bots hop).
func dangerous() -> bool:
	return _phase >= WARN_AT


## True when the doors are open far enough to drop a marble.
func is_open() -> bool:
	return _open >= FALL_OPEN


func _physics_process(delta: float) -> void:
	# Run our own clock, but follow the shared one while it's live (a
	# guest's copy only updates about 30 times a second, so ease toward it).
	_t += delta
	if _clock_live:
		if absf(_clock - _t) > 0.25:
			_t = _clock
		else:
			_t += (_clock - _t) * 0.2
	_phase = phase_at(_t)
	_show(_phase)
	if is_open() and not _mirror:
		for body in get_overlapping_bodies():
			_drop(body)


func _show(ph: float) -> void:
	_open = openness(ph)
	var swing := deg_to_rad(OPEN_DEG) * ease(_open, 0.6)
	var rattle := 0.0
	if ph >= WARN_AT and ph < OPEN_AT:
		rattle = sin(ph * 70.0) * deg_to_rad(4.0)
	if _doors.size() == 2:
		_doors[0].rotation.z = -swing - absf(rattle)
		_doors[1].rotation.z = swing + absf(rattle)
	var lamp := LAMP_SHUT
	if _open > 0.0:
		lamp = LAMP_OPEN
	elif ph >= WARN_AT:
		lamp = LAMP_WARN if fmod(ph - WARN_AT, 0.2) < 0.1 else LAMP_WARN.darkened(0.7)
	for m in _lamps:
		m.albedo_color = lamp
		m.emission = lamp


func _drop(body: Node) -> void:
	if body is Marble:
		var m := body as Marble
		if m.out or m.arrived:
			return
		m.pop_word("PLUNK!", Color(1.0, 0.75, 0.3), true)
		m.knock_out(placed_by)
