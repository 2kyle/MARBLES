class_name Rack
extends Node3D
## The shared rack of pins at the end of the lane. Place this node where the
## head pin should stand (on the deck surface); rows extend toward -Z.

## Emitted when every pin is down. `player_id` knocked the last one (or -1).
signal swept(player_id: int)
## Emitted when the GOLDEN PIN falls. `player_id` gets the credit (or -1).
signal gold_fell(player_id: int, at: Vector3)

@export var pin_scene: PackedScene = preload("res://scenes/pin.tscn")
## Rows of pins. 7 rows = 28 pins (regular bowling uses 4 rows = 10).
@export_range(1, 8) var rows := 7
## Distance between neighbouring pins.
@export var spacing := 0.78

## GIANT PINS (a WILD FRAMES rule): the next reset() stands pins this many
## times bigger, in fewer rows that cover the same deck, each worth more
## points so a frame still scores about the same.
const GIANT_SIZE := 2.0
const GIANT_ROWS := 4
const GIANT_WORTH := 3
var giant := false
## GOLDEN PIN: which pin the next reset() paints gold (0 is the front pin),
## or -1 for none. See GoldenPin.
var golden := -1
## Rows and spacing of the rack standing now (smaller for GIANT PINS).
var row_count := rows
var gap := spacing

var pins: Array[Pin] = []
var last_fallen: Pin = null


func reset() -> void:
	for p in pins:
		remove_child(p)
		p.queue_free()
	pins.clear()
	last_fallen = null
	var size := GIANT_SIZE if giant else 1.0
	row_count = GIANT_ROWS if giant else rows
	# Same width of deck either way: fewer, bigger pins spread further apart.
	gap = spacing * (rows - 1) / maxf(row_count - 1, 1) if giant else spacing
	var row_depth := gap * sqrt(3.0) / 2.0
	for row in row_count:
		for i in row + 1:
			var pin: Pin = pin_scene.instantiate()
			var x := (i - row / 2.0) * gap
			pin.size = size
			pin.worth = GIANT_WORTH if giant else 1
			pin.position = Vector3(x, 0.52 * size, -row * row_depth)
			pin.golden = pins.size() == golden
			pin.fell.connect(_on_pin_fell)
			add_child(pin)
			pins.append(pin)


## How many pins the next reset() will stand.
func next_count() -> int:
	var n := GIANT_ROWS if giant else rows
	return n * (n + 1) / 2


func pin_count() -> int:
	return pins.size()


func standing_count() -> int:
	var n := 0
	for p in pins:
		if not p.fallen:
			n += 1
	return n


## One entry per point of fallen pins: the player id credited with it
## (-1 = nobody). A normal pin is one entry; a giant pin is worth three.
func fallen_credits() -> Array:
	var credits := []
	for p in pins:
		if p.fallen:
			for k in p.worth:
				credits.append(p.credited_to)
	return credits


## The player who knocked down the GOLDEN PIN, or -1 (still standing, no
## golden pin, or nobody gets the credit).
func gold_credit() -> int:
	for p in pins:
		if p.golden and p.fallen:
			return p.credited_to
	return -1


func _on_pin_fell(pin: Pin) -> void:
	last_fallen = pin
	if pin.golden:
		gold_fell.emit(pin.credited_to, pin.global_position)
	if standing_count() == 0:
		swept.emit(pin.credited_to)
