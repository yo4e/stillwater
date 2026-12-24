extends RefCounted

# Keep the visual and acoustic clocks together, including during slow frames.
# FLOW and the two sides of the envelope match breeze.gdshaderinc.
const FLOW := Vector2(0.28, 0.96)
var elapsed := 0.0
var center := -39.0
var speed := 5.8
var strength := 1.0
var pause := 0.0
var rng := RandomNumberGenerator.new()

func _init():
    rng.seed = 61403

func advance(dt: float) -> Vector3:
    elapsed += dt
    if pause > 0.0:
        pause -= dt
    else:
        center += speed * dt
        if center > 79.0:
            center = -52.0
            pause = rng.randf_range(1.5, 7.0)
            speed = rng.randf_range(4.8, 7.1)
            strength = rng.randf_range(0.56, 1.0)
    return Vector3(center, strength, elapsed)

func at(point: Vector2, tail: float = 17.0) -> float:
    var d := center - point.dot(FLOW)
    return strength * smoothstep(-12.0, 0.0, d) * (1.0 - smoothstep(0.0, tail, d))
