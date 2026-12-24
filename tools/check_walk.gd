# From the repository root, after importing the project:
# godot --headless --path src --script "$PWD/tools/check_walk.gd"
extends SceneTree

var errors := 0
var scene

func check(ok: bool, message: String):
    if not ok:
        push_error(message)
        errors += 1

func key(code: Key, down: bool):
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func tap(code: Key):
    key(code,true)
    key(code,false)

func _initialize():
    run.call_deferred()

func run():
    scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    scene.set_process(false)
    await process_frame
    var mix = scene.soundscape
    check(not mix.air.playing and not mix.water.playing and not mix.leaves.playing, "Audio before input")
    tap(KEY_1)
    check(mix.air.playing and mix.water.playing and mix.leaves.playing, "Missing ambience")
    var level = mix.water.volume_db
    var dry := 0
    var wet := 0
    key(KEY_W,true)
    for i in 245:
        var old_distance = scene.step_dist
        var slot = scene.next_ring
        scene._process(1.0/60.0)
        if scene.step_dist < old_distance:
            if scene.altitude(scene.wx,scene.wz)<0:
                wet += 1
                check(mix.wet_steps.back().playing, "Missing splash")
                var ring = scene.water_material.get_shader_parameter("foot"+str(slot))
                var expected := Vector3(scene.wx,scene.wz,scene.breeze.elapsed)
                check(ring is Vector3 and ring.is_equal_approx(expected), "Wake position or time")
            else:
                dry += 1
                check(mix.dry_steps.back().playing and slot==scene.next_ring, "Dry step or false wake")
        if i%30==0:
            await process_frame
    key(KEY_W,false)
    check(dry==3 and wet>=3, "Unexpected transition into the lake")
    check(mix.water.volume_db>level+6, "Shore level unchanged")
    check(mix.bird.stream!=null, "No positional call")
    tap(KEY_M)
    check(AudioServer.is_bus_mute(0), "Mute")
    tap(KEY_M)
    check(not AudioServer.is_bus_mute(0), "Unmute")
    tap(KEY_Q)
    check(scene.quality==0, "Lightweight mode")
    tap(KEY_Q)
    tap(KEY_2)
    for i in 90:
        scene._process(1.0/60.0)
    check(mix.water.volume_db<level, "Water too loud on the trail")
    tap(KEY_3)
    scene._process(1.0/60.0)
    check(scene.wz<0 and scene.quality==1, "Far bank or quality toggle")
    var wind = load("res://breeze.gd").new()
    var point := Vector2(1.2,15.68)
    wind.advance((39.0+point.dot(wind.FLOW))/wind.speed)
    check(wind.at(point)>.99, "First gust")
    wind.advance(3.1)
    check(wind.at(point)<.001 and wind.at(point,31.0)>.25, "Swell did not outlast foliage")
    print("Dry steps: ",dry,", wet steps: ",wet,", errors: ",errors)
    mix.bird.stop()
    for p in mix.get_children():
        if p is AudioStreamPlayer:
            p.stop()
    scene.queue_free()
    scene=null
    for i in 14:
        OS.delay_msec(8)
        await process_frame
    quit(1 if errors else 0)
