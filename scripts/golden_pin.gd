class_name GoldenPin
extends RefCounted
## GOLDEN PIN: every frame, one pin in the rack is gold. Whoever knocks it
## down gets extra points (WORTH) on top of the pin itself, so there's
## something to aim at besides the middle of the rack.
##
## It's a different pin each frame, never the one at the very front (that
## one is too easy). The dice are seeded by the track, so the same track
## always gets the same golden pins, and so does everyone in the DAILY
## CHALLENGE and online.
##
## Rack stands the pin (Rack.golden), Pin paints it, and
## Scoring.apply_gold() hands out the points.

## Extra points for knocking it down.
const WORTH := 3
const COLOR := Color(1.0, 0.7, 0.1)

static var _material: StandardMaterial3D


## Which pin of the rack is gold in frame `frame` (0 is the front pin), or
## -1 for none. `count` is how many pins are standing in the rack.
static func pick(seed_value: int, frame: int, count: int, on := true) -> int:
	if not on or count < 2:
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, frame, "golden pin"])
	return rng.randi_range(1, count - 1)


## Shiny gold paint, shared by every golden pin. The pin's own colours show
## through it, so the neck stripes stay red.
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.albedo_color = COLOR
		_material.metallic = 0.1
		_material.roughness = 0.2
		_material.emission_enabled = true
		_material.emission = COLOR
		_material.emission_energy_multiplier = 0.45
	return _material


## The little "+3" that floats over the golden pin while it stands.
static func make_tag() -> Label3D:
	var tag := Label3D.new()
	tag.name = "GoldTag"
	tag.text = "+%d" % WORTH
	tag.font = PopText.FONT
	tag.font_size = 64
	tag.pixel_size = 0.0075
	tag.outline_size = 18
	tag.modulate = COLOR.lightened(0.2)
	tag.outline_modulate = Color(0.08, 0.04, 0.12)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return tag
