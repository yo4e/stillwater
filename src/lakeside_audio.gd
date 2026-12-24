extends Node

# Separate, unequal loops keep the bird calls independent of the waves.
const AIR = preload("res://lake.ogg")
const WATER = preload("res://water.ogg")
const TRAIL = [
    preload("res://step1.wav"), preload("res://step2.wav"),
    preload("res://step3.wav"), preload("res://step4.wav"),
    preload("res://step5.wav"), preload("res://step6.wav"),
    preload("res://step7.wav"), preload("res://step8.wav")
]
const SHALLOWS = [
    preload("res://wade1.wav"), preload("res://wade2.wav"),
    preload("res://wade3.wav"), preload("res://wade4.wav"),
    preload("res://wade5.wav"), preload("res://wade6.wav")
]

# Fresh wind in the canopy and isolated calls, independent of the stereo beds.
const CANOPY = preload("res://canopy.ogg")
const CALLS = [
    preload("res://call0.ogg"), preload("res://call1.ogg"), preload("res://call2.ogg")
]
const PERCHES = [
    Vector3(-6.7, 5.6, 16.0), Vector3(13.0, 4.7, 8.0),
    Vector3(-10.0, 4.6, -11.0), Vector3(7.7, 6.1, 14.8)
]

var leaves: AudioStreamPlayer
var bird := AudioStreamPlayer3D.new()
var next_call := 2.1
var perch := 0
var phrase := 0
var swell_db := 0.0
var air: AudioStreamPlayer
var water: AudioStreamPlayer
var dry_steps: Array[AudioStreamPlayer] = []
var wet_steps: Array[AudioStreamPlayer] = []
var bank := PackedVector2Array()
var last_sample := Vector2.INF
var target_db := -18.0

func player(clip: AudioStream, level: float) -> AudioStreamPlayer:
    var p := AudioStreamPlayer.new()
    p.stream = clip
    p.volume_db = level
    add_child(p)
    return p

func setup(ground: PackedFloat32Array):
    air = player(AIR, -4.5)
    water = player(WATER, target_db)
    leaves = player(CANOPY, -37.0)
    bird.unit_size = 9.0
    bird.max_db = -11.0
    bird.volume_db = -14.0
    bird.panning_strength = 0.82
    add_child(bird)
    for clip in TRAIL:
        dry_steps.append(player(clip, -7.0))
    for clip in SHALLOWS:
        wet_steps.append(player(clip, -7.0))

    # Cache waterline points from the terrain's zero crossings, including coves.
    # tools/grow.py samples -40..40 m every 1/3 m on both axes.
    for z in range(240):
        for x in range(240):
            var i := z * 241 + x
            var h := ground[i]
            var east := ground[i + 1]
            var south := ground[i + 241]
            if (h < 0) != (east < 0):
                bank.append(Vector2(x + h/(h-east), z) / 3.0 - Vector2(40,40))
            if (h < 0) != (south < 0):
                bank.append(Vector2(x, z + h/(h-south)) / 3.0 - Vector2(40,40))

func start(pos: Vector2):
    update_listener(pos, 0.0)
    water.volume_db = target_db
    air.play()
    water.play()
    leaves.play()

func update_listener(pos: Vector2, dt: float):
    if pos.distance_squared_to(last_sample) > 0.01:
        last_sample = pos
        var nearest_sq := INF
        for point in bank:
            nearest_sq = minf(nearest_sq, pos.distance_squared_to(point))
        var distance := maxf(0.0, sqrt(nearest_sq) - 0.5)
        target_db = -6.0 - 26.0 * log(1.0 + 0.52 * distance) / log(10.0)
    # Smooth both walking and the 1/2/3 viewpoint changes.
    var waves := target_db + swell_db
    if absf(water.volume_db - waves) > 0.02:
        water.volume_db = lerpf(water.volume_db, waves, 1.0 - exp(-8.0 * dt))

func step(in_water: bool):
    var pool := wet_steps if in_water else dry_steps
    # Move this take to the back. Keep the last two out of the next draw.
    var index := randi_range(0, pool.size() - 3)
    var p := pool[index]
    pool.remove_at(index)
    pool.append(p)
    p.pitch_scale = randf_range(0.967, 1.035)
    p.volume_db = randf_range(-7.8, -6.6)
    p.play()

func wind_at(gust: float, swell: float, dt: float):
    # Keep the far bed steady. The closer layer crosses the listener with the foliage.
    var level := linear_to_db(0.014 + 0.72 * gust)
    leaves.volume_db = lerpf(leaves.volume_db, level, 1.0 - exp(-9.0 * dt))
    swell_db = 1.6 * swell

    next_call -= dt
    if next_call > 0.0 or bird.playing or gust > 0.73:
        return
    bird.position = PERCHES[perch]
    bird.stream = CALLS[phrase]
    bird.pitch_scale = randf_range(0.956, 1.04)
    bird.play()
    # No adjacent repeats, and no calls on a metronome.
    perch = (perch + randi_range(1, PERCHES.size()-1)) % PERCHES.size()
    phrase = (phrase + randi_range(1, CALLS.size()-1)) % CALLS.size()
    next_call = randf_range(9.5, 19.0)
