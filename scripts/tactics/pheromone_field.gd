class_name PheromoneField
extends Node2D

# A shared, point-based pheromone field that colony units deposit into as they
# move. Points carry a scalar intensity that decays over time; strength and
# gradient are sampled from nearby points. Point-based (rather than a grid) to
# match the rest of the codebase, which reasons about markers/trails as world
# positions with distance falloff (see Recruitment.trail_strength_at).

enum Kind { TRAIL, FOOD, ALARM }

const MERGE_DIST   := 12.0    # deposits within this distance fuse together
const SAMPLE_RADIUS := 160.0  # falloff radius for strength/gradient queries
const DECAY_RATE   := 0.15    # intensity lost per second
const MAX_INTENSITY := 3.0
const CULL_BELOW    := 0.02

# Each entry: { "pos": Vector2, "intensity": float, "kind": int }
var _points: Array = []

func deposit(pos: Vector2, intensity: float, kind: int) -> void:
	for p in _points:
		if p.kind == kind and p.pos.distance_to(pos) < MERGE_DIST:
			p.intensity = minf(p.intensity + intensity, MAX_INTENSITY)
			return
	_points.append({ "pos": pos, "intensity": minf(intensity, MAX_INTENSITY), "kind": kind })

func _process(delta: float) -> void:
	if _points.is_empty():
		return
	var survivors: Array = []
	for p in _points:
		p.intensity -= DECAY_RATE * delta
		if p.intensity > CULL_BELOW:
			survivors.append(p)
	_points = survivors
	queue_redraw()

# Peak intensity-weighted strength of a given kind near `pos`, in [0, ~MAX].
func strength_at(pos: Vector2, kind: int) -> float:
	var best := 0.0
	for p in _points:
		if p.kind != kind:
			continue
		var d := pos.distance_to(p.pos)
		if d < SAMPLE_RADIUS:
			var falloff := clampf(1.0 - d / SAMPLE_RADIUS, 0.0, 1.0)
			best = maxf(best, p.intensity * falloff)
	return best

# Direction toward stronger concentration of `kind`, or ZERO if none nearby.
func gradient_at(pos: Vector2, kind: int) -> Vector2:
	var accum := Vector2.ZERO
	for p in _points:
		if p.kind != kind:
			continue
		var d := pos.distance_to(p.pos)
		if d < SAMPLE_RADIUS and d > 0.5:
			var falloff := clampf(1.0 - d / SAMPLE_RADIUS, 0.0, 1.0)
			accum += pos.direction_to(p.pos) * p.intensity * falloff
	return accum.normalized() if accum.length() > 0.001 else Vector2.ZERO

func _draw() -> void:
	for p in _points:
		var a: float = clampf(p.intensity / MAX_INTENSITY, 0.0, 1.0) * 0.7
		draw_circle(to_local(p.pos), 5.0, _kind_color(p.kind, a))

func _kind_color(kind: int, alpha: float) -> Color:
	match kind:
		Kind.FOOD:  return Color(0.3, 0.9, 0.4, alpha)
		Kind.ALARM: return Color(0.95, 0.3, 0.25, alpha)
		_:          return Color(0.4, 0.6, 1.0, alpha)
