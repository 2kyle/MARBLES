class_name WildFrames
extends RefCounted
## WILD FRAMES: every third frame (3, 6, 9) bends one rule for everyone,
## announced with a big banner when the draft starts. Settings > WILD
## FRAMES turns them off.
##
## To add one: add an entry to LIST and a branch in apply(). Every rule is
## just a change to the marbles' own settings, so it's undone by itself
## when the next frame makes fresh marbles.

const LIST := [
	{"id": "low_gravity", "name": "LOW GRAVITY", "about": "Floaty marbles and moon-high hops", "color": Color(0.55, 0.75, 1.0)},
	{"id": "bouncy", "name": "SUPER BOUNCY", "about": "Everything bounces like rubber", "color": Color(1.0, 0.45, 0.75)},
	{"id": "turbo", "name": "TURBO", "about": "Faster marbles, stronger leaning", "color": Color(1.0, 0.55, 0.15)},
	{"id": "heavy", "name": "HEAVY BALLS", "about": "Triple weight: pins go flying", "color": Color(0.7, 0.6, 1.0)},
	{"id": "ice", "name": "ICE RINK", "about": "Slippery lane, hard to steer", "color": Color(0.6, 0.95, 1.0)},
	{"id": "big_hops", "name": "BIG HOPS", "about": "Hops go twice as high", "color": Color(0.55, 1.0, 0.5)},
	{"id": "tiny", "name": "TINY BALLS", "about": "Half-size marbles, big gaps", "color": Color(1.0, 0.85, 0.35)},
	{"id": "reverse", "name": "REVERSE STEER", "about": "Left is right, right is left", "color": Color(0.85, 0.5, 1.0)},
	{"id": "magnet", "name": "MAGNET MANIA", "about": "Marbles pull on each other", "color": Color(1.0, 0.35, 0.35)},
	{"id": "windy", "name": "WINDY", "about": "Gusts blow you side to side", "color": Color(0.7, 0.95, 0.85)},
	{"id": "giant_pins", "name": "GIANT PINS", "about": "Ten huge pins, 3 points each", "color": Color(1.0, 0.95, 0.9)},
	{"id": "fog", "name": "FOG", "about": "You only see the lane near you", "color": Color(0.75, 0.78, 0.85)},
]

## Rules that change the world instead of the marbles: GIANT PINS swaps the
## rack (Rack.giant) and FOG thickens the air while the marbles roll (fog()).
const WORLD_RULES := ["giant_pins", "fog"]

## FOG: the colour of the fog, and how far you see (metres from the camera:
## clear up to FOG_BEGIN, gone by FOG_END). The camera follows the marbles
## about 10 m back, so you see your own bit of lane and not much more.
const FOG_COLOR := Color(0.8, 0.82, 0.87)
const FOG_BEGIN := 11.0
const FOG_END := 28.0

## Every this many frames is wild (frame 3, 6, 9...).
const EVERY := 3


static func info(id: String) -> Dictionary:
	for w in LIST:
		if w.id == id:
			return w
	return {}


## Which rule frame `frame` bends, or "" for a normal frame. `seed` makes
## each match different but the same on every computer in an online game.
static func pick(frame: int, seed: int, enabled := true) -> String:
	if not enabled or frame < EVERY or frame % EVERY != 0:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, frame])
	return LIST[rng.randi() % LIST.size()].id


## Bend a fresh marble's rules for this frame.
static func apply(id: String, m: Marble) -> void:
	match id:
		"low_gravity":
			m.gravity_scale = 0.55
			m.hop_speed *= 1.25
		"bouncy":
			var pm := (m.physics_material_override as PhysicsMaterial).duplicate() as PhysicsMaterial
			pm.bounce = 0.8
			m.physics_material_override = pm
		"turbo":
			m.max_speed *= 1.35
			m.lean_forward_force *= 1.6
			m.lean_side_force *= 1.3
		"heavy":
			m.mass *= 3.0
		"ice":
			var pm := (m.physics_material_override as PhysicsMaterial).duplicate() as PhysicsMaterial
			pm.friction = 0.02
			m.physics_material_override = pm
			m.lean_side_force *= 0.55
			m.spin_assist *= 0.3
		"big_hops":
			m.hop_speed *= 1.6
		"tiny":
			m.ball_size = 0.55
			m.mass *= 0.5
		"reverse":
			m.steer_flip = true
		"magnet":
			m.magnet_pull = 5.0
			m.add_to_group("magnet_marbles")
		"windy":
			m.wind = 4.5


## FOG: thicken an environment's fog by `amount` (0 = the world's own light
## haze, 1 = thick fog). Remembers the world's own fog the first time, and
## puts it back exactly once `amount` is 0 again.
static func fog(env: Environment, amount: float) -> void:
	if env == null:
		return
	if not env.has_meta("own_fog"):
		if amount <= 0.0:
			return
		env.set_meta("own_fog", [env.fog_enabled, env.fog_mode, env.fog_density, env.fog_sky_affect, env.fog_light_color])
	var own: Array = env.get_meta("own_fog")
	if amount <= 0.0:
		env.fog_enabled = own[0]
		env.fog_mode = own[1]
		env.fog_density = own[2]
		env.fog_sky_affect = own[3]
		env.fog_light_color = own[4]
		env.remove_meta("own_fog")
		return
	# Depth fog rolls in from far away as `amount` grows.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 1.0
	env.fog_depth_curve = 1.0
	env.fog_depth_begin = lerpf(300.0, FOG_BEGIN, amount)
	env.fog_depth_end = lerpf(600.0, FOG_END, amount)
	env.fog_sky_affect = amount
	env.fog_light_color = (own[4] as Color).lerp(FOG_COLOR, amount)
