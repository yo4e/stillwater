extends Node3D

var bench := preload("res://bench.gd").new()
var seated := false
var seat_time := 1.0
var seat_from: Vector3
var seat_to: Vector3
var seat_yaw: float
var seat_pitch: float
var stand_at: Vector2
var seat_prompt := -1
var cam=Camera3D.new()
var mirror=Camera3D.new()
var lake_view=SubViewport.new()
var ground:PackedFloat32Array
var collision:PackedFloat32Array
var stream:StreamPeerBuffer
var materials=[]
var breeze=preload("res://breeze.gd").new()
var water_material: ShaderMaterial
var next_ring := 0
var mirror_fresh := false
var soundscape=preload("res://lakeside_audio.gd").new()
var step_dist=0.0
var muted=false
var isweb=OS.has_feature("web")
var app
var focus=false
var pointer=-1
var thumb=-1
var origin:Vector2
var stick=Vector2.ZERO
var velocity=Vector2.ZERO
var wx=0.0
var wz=13.45
var yaw=0.0
var pitch=-0.096
var phase=0.0
var clock=0
var dragged=0.0
var walked=0.0
var quality=1
var shooting=false
var home_points=[Vector4(1.14,16.40,.067,-.141),Vector4(-17.9,2.4,-.56,-.11),Vector4(1.4,-15.4,3.47,-.075)]

func vector_data(n:int)->PackedByteArray:
    return stream.get_data(n)[1]

func surface(k:int):
    var m=ShaderMaterial.new()
    m.shader=preload("res://world.gdshader") if k<=3 else preload("res://foliage.gdshader")
    m.set_shader_parameter("kind",k)
    m.set_shader_parameter("bench_sun",preload("res://bench_sun.png"))
    m.set_shader_parameter("shore",preload("res://shore.png"))
    if k<=3:
        m.set_shader_parameter("grain",preload("res://grain.png"))
        m.set_shader_parameter("detail",preload("res://detail.png"))
    else:
        m.set_shader_parameter("cutout",[preload("res://fir.png"),preload("res://leaf.png"),preload("res://grass.png"),preload("res://flower.png")][k-4])
    m.set_shader_parameter("sunprint",preload("res://sunprint.png"))
    materials.append(m)

func forest():
    stream=StreamPeerBuffer.new()
    var buffer=FileAccess.get_file_as_bytes("res://valley.data")
    stream.data_array=buffer.decompress_dynamic(48000000,FileAccess.COMPRESSION_GZIP)
    ground=vector_data(241*241*4).to_float32_array()
    for k in range(8):surface(k)
    while true:
        var kind=stream.get_32()
        if kind<0:break
        var count=stream.get_32()
        var indices=stream.get_32()
        var copies=stream.get_32()
        var a=[]
        a.resize(Mesh.ARRAY_MAX)
        a[Mesh.ARRAY_VERTEX]=vector_data(count*12).to_vector3_array()
        a[Mesh.ARRAY_TEX_UV]=vector_data(count*8).to_vector2_array()
        var cc=vector_data(count*16).to_float32_array()
        var colors=PackedColorArray()
        colors.resize(count)
        for j in count:
            var p=j*4
            colors[j]=Color(cc[p],cc[p+1],cc[p+2],cc[p+3])
        a[Mesh.ARRAY_COLOR]=colors
        a[Mesh.ARRAY_INDEX]=vector_data(indices*4).to_int32_array()
        var model=ArrayMesh.new()
        model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        model.surface_set_material(0,materials[kind])
        if copies==0:
            var mesh=MeshInstance3D.new()
            mesh.mesh=model
            add_child(mesh)
        else:
            var multi=MultiMesh.new()
            multi.transform_format=MultiMesh.TRANSFORM_3D
            multi.mesh=model
            multi.instance_count=copies
            multi.buffer=vector_data(48*copies).to_float32_array()
            var inst=MultiMeshInstance3D.new()
            inst.multimesh=multi
            if kind>=6:inst.layers=4
            add_child(inst)
    collision=vector_data(12*stream.get_32()).to_float32_array()
    print("Valley: ",collision.size()/3," objects")
    stream=null

func lake():
    lake_view.world_3d=get_world_3d()
    lake_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    lake_view.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
    add_child(lake_view)
    lake_view.add_child(mirror)
    mirror.cull_mask=1
    mirror.current=true
    var plane=PlaneMesh.new()
    plane.size=Vector2(39,36)
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://ripple.gdshader")
    mat.set_shader_parameter("grain",preload("res://grain.png"))
    mat.set_shader_parameter("shore",preload("res://shore.png"))
    mat.set_shader_parameter("reflection",lake_view.get_texture())
    water_material=mat
    plane.material=mat
    var water=MeshInstance3D.new()
    water.layers=2
    water.mesh=plane
    add_child(water)
    resize()

func drifting_seeds():
    var specks := MultiMesh.new()
    specks.transform_format=MultiMesh.TRANSFORM_3D
    var quad := QuadMesh.new()
    var mat := ShaderMaterial.new()
    mat.shader=preload("res://drift.gdshader")
    mat.set_shader_parameter("sunprint",preload("res://sunprint.png"))
    materials.append(mat)
    quad.material=mat
    specks.mesh=quad
    specks.instance_count=204
    var rng := RandomNumberGenerator.new()
    rng.seed=7244
    for i in specks.instance_count:
        var p := Vector3(rng.randf(),rng.randf(),rng.randf())*14.0
        specks.set_instance_transform(i,Transform3D(Basis(),p))
    var batch := MultiMeshInstance3D.new()
    batch.multimesh=specks
    batch.custom_aabb=AABB(Vector3(-36,-12,-36),Vector3(72,42,72))
    batch.layers=4
    add_child(batch)

func resize():
    mirror_fresh=false
    var screen=get_viewport().get_visible_rect().size
    var factor=minf(1.0,(900.0 if quality==1 else 535.0)/maxf(1.0,screen.x))
    lake_view.size=Vector2i(maxi(40,int(screen.x*factor)),maxi(40,int(screen.y*factor)))
    get_viewport().scaling_3d_scale=clampf((1750.0 if quality==1 else 1080.0)/maxf(1.0,screen.x),.42,1.)

func _ready():
    if isweb:app=JavaScriptBridge.get_interface("window")
    var env=Environment.new()
    env.background_mode=Environment.BG_SKY
    var sm=ShaderMaterial.new()
    sm.shader=preload("res://heaven.gdshader")
    sm.set_shader_parameter("heavens",preload("res://sky.jpg"))
    var s=Sky.new()
    s.sky_material=sm
    s.radiance_size=Sky.RADIANCE_SIZE_32
    env.sky=s
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
    var we=WorldEnvironment.new()
    we.environment=env
    add_child(we)
    add_child(cam)
    cam.current=true
    for c in [cam,mirror]:
        c.fov=68
        c.near=.044
        c.far=1120.
    forest()
    add_child(bench)
    bench.setup(altitude)
    var wood := ShaderMaterial.new()
    wood.shader=preload("res://bench.gdshader")
    wood.set_shader_parameter("sunprint",preload("res://sunprint.png"))
    wood.set_shader_parameter("bench_sun",preload("res://bench_sun.png"))
    wood.set_shader_parameter("grain",preload("res://grain.png"))
    bench.material_override=wood
    lake()
    drifting_seeds()
    get_viewport().size_changed.connect(resize)
    add_child(soundscape)
    soundscape.setup(ground)
    go(0)
    animate_weather(0.0)
    if not isweb and OS.get_cmdline_user_args().size():
        shooting=true
        capture.call_deferred()
    elif isweb:
        await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        app.lakeReady=true

func altitude(px:float,pz:float)->float:
    var x=(px+40)*3.0
    var z=(pz+40)*3.0
    var idx=int(x)+int(z)*241
    var a=x-int(x)
    var b=z-int(z)
    return lerpf(lerpf(ground[idx],ground[idx+1],a),lerpf(ground[idx+241],ground[idx+242],a),b)

func go(i):
    var pos=home_points[i]
    mirror_fresh=false
    wx=pos.x
    wz=pos.y
    yaw=pos.z
    pitch=pos.w
    seated=false
    seat_time=1.0
    stop_motion()
    update_seat_prompt()
    cam.position=Vector3(wx,altitude(wx,wz)+1.52,wz)
    sync_cam()

func sync_cam():
    cam.rotation=Vector3(pitch,yaw,0)
    mirror.position=cam.position*Vector3(1,-1,1)
    mirror.rotation=Vector3(-pitch,yaw,0)
    mirror.fov=cam.fov

func fit(p:Vector2,from:Vector2):
    if p.length()>26.8:
        p=p.normalized()*26.8
    for i in range(0,collision.size(),3):
        var r=collision[i+2]
        if absf(collision[i]-p.x)>r or absf(collision[i+1]-p.y)>r:continue
        var center=Vector2(collision[i],collision[i+1])
        var offset=p-center
        if offset.length_squared()<r*r:
            p=center+offset.normalized()*r
    p=bench.keep_clear(p)
    if altitude(p.x,p.y)<-.16:
        var grad=Vector2(altitude(p.x+.16,p.y)-altitude(p.x-.16,p.y),altitude(p.x,p.y+.16)-altitude(p.x,p.y-.16)).normalized()
        var shift=p-from
        p=from+shift-grad*minf(0,shift.dot(grad))
        if altitude(p.x,p.y)<-.165:p=from
    return p

# The last safe standing position is also the exit point. Never route a walk
# through the seat or generate footsteps while the view is settling.
func toggle_seat():
    if seat_time<1.0 or (not seated and not bench.can_sit(Vector2(wx,wz))):
        return
    enter()
    seat_from=cam.position
    seat_time=0.0
    seated=not seated
    if seated:
        stand_at=Vector2(wx,wz)
        seat_to=bench.to_global(Vector3(0,bench.EYES,0.055))
        seat_yaw=yaw
        seat_pitch=pitch
    else:
        seat_to=Vector3(stand_at.x,altitude(stand_at.x,stand_at.y)+1.52,stand_at.y)
    stop_motion()
    mirror_fresh=false
    update_seat_prompt()

func stop_motion():
    velocity=Vector2.ZERO
    stick=Vector2.ZERO
    thumb=-1
    phase=0.0
    step_dist=0.0

func update_seat_prompt():
    var state := 0
    if seat_time>=1.0:
        if seated:
            state=2
        elif bench.can_sit(Vector2(wx,wz)):
            state=1
    if isweb and state!=seat_prompt:
        seat_prompt=state
        app.lakeBench(state)

func seat_view(dt: float):
    if seat_time<1.0:
        seat_time=minf(1.0,seat_time+dt/(0.83 if seated else 0.66))
        var horizontal := smoothstep(0.,0.84,seat_time) if seated else smoothstep(0.14,1.,seat_time)
        var vertical := smoothstep(.32,1.,seat_time) if seated else smoothstep(.0,.68,seat_time)
        var eye := seat_from.lerp(seat_to,horizontal)
        eye.y=lerpf(seat_from.y,seat_to.y,vertical)
        cam.position=eye
        wx=eye.x
        wz=eye.z
        if seated:
            yaw=lerp_angle(seat_yaw,bench.ANGLE,horizontal)
            pitch=lerpf(seat_pitch,-0.063,horizontal)

func enter():
    if not focus:
        focus=true
        soundscape.start(Vector2(wx,wz))
        if isweb:app.lakeFocus=true

func look(offset:Vector2):
    if seat_time<1.0:return
    yaw-=offset.x*.0033
    pitch=clampf(pitch-offset.y*.0033,-1.49,1.49)

func _input(e):
    if shooting:return
    if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        if e.pressed:
            enter()
            dragged=0
        elif pointer==0 and dragged<5 and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
            if not seated and bench.can_sit(Vector2(wx,wz)) and bench.hit(cam,e.position):
                toggle_seat()
            else:
                Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        pointer=0 if e.pressed else -1
    elif e is InputEventMouseMotion:
        if pointer==0 or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
            dragged+=e.screen_relative.length()
            look(e.screen_relative)
    elif e is InputEventKey and e.pressed and not e.echo:
        enter()
        if e.keycode==KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        if e.keycode==KEY_H and isweb:app.toggleLakeHelp()
        if e.keycode in [KEY_1,KEY_2,KEY_3]:go(e.keycode-KEY_1)
        if e.keycode==KEY_R:go(0)
        if e.keycode==KEY_E:toggle_seat()
        if e.keycode==KEY_M:
            muted=not muted
            AudioServer.set_bus_mute(0,muted)
            if isweb:app.lakeNotice("消音" if muted else "環境音 オン")
        if e.keycode==KEY_Q:
            quality=1-quality
            if isweb:app.lakeNotice("高画質" if quality==1 else "軽量表示")
            resize()
    elif e is InputEventScreenTouch:
        if e.pressed:
            enter()
            if not seated and seat_time>=1.0 and e.position.x<get_viewport().get_visible_rect().size.x*.43 and thumb<0:
                thumb=e.index
                origin=e.position
        elif e.index==thumb:
            thumb=-1
            stick=Vector2.ZERO
    elif e is InputEventScreenDrag:
        if e.index==thumb:
            stick=((e.position-origin)/(get_viewport().get_visible_rect().size.y*.14)).limit_length()
        else:look(e.relative)

func key(k):
    return float(Input.is_key_pressed(k))

func animate_weather(dt: float):
    var state := breeze.advance(dt)
    for mat in materials:
        mat.set_shader_parameter("weather",state)
    water_material.set_shader_parameter("weather",state)

func footfall(pos: Vector2, elevation: float):
    var wet := elevation < 0.0
    soundscape.step(wet)
    if wet:
        # A small ring buffer allows wakes from successive strides to overlap.
        water_material.set_shader_parameter("foot"+str(next_ring),Vector3(pos.x,pos.y,breeze.elapsed))
        next_ring = (next_ring+1)%3

func _process(delta):
    if shooting:return
    if isweb:
        if app.lakeHop!=null:
            go(int(app.lakeHop))
            app.lakeHop=null
    var dt=minf(delta,.075)
    var previous: Transform3D = cam.transform
    if seat_time>=1.0:
        yaw+=(key(KEY_LEFT)-key(KEY_RIGHT))*1.5*dt
        pitch=clampf(pitch+(key(KEY_PAGEUP)-key(KEY_PAGEDOWN))*dt,-1.49,1.49)
    animate_weather(delta)
    if seated or seat_time<1.0:
        seat_view(dt)
    else:
        walk(dt)
    update_seat_prompt()
    var end := Vector2(wx,wz)
    if focus:
        soundscape.wind_at(breeze.at(end),breeze.at(end,31.0),dt)
        soundscape.update_listener(end,dt)
    sync_cam()
    clock+=1
    # The surface itself keeps animating even between reflection updates.
    var forward: Vector3 = -cam.global_transform.basis.z
    var lake_behind: bool = -cam.position.dot(forward) < -18.0
    var redraw: bool = not lake_behind and pitch <= 0.96
    var still: bool = previous.is_equal_approx(cam.transform)
    # In a stationary view only the reflected foliage needs a new frame.
    # Keep specular flicker, wind and wake motion at the full display rate.
    var interval := 1 + int(still) + int(quality==0)
    if clock%interval!=0 and mirror_fresh:
        redraw = false
    if redraw:
        mirror_fresh=true
        lake_view.render_target_update_mode=SubViewport.UPDATE_ONCE
    else:
        lake_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
        if lake_behind or pitch>0.96:
            mirror_fresh=false

func walk(dt: float):
    var dir=Vector2(key(KEY_D)-key(KEY_A),key(KEY_S)-key(KEY_W)+key(KEY_DOWN)-key(KEY_UP))+stick
    dir=dir.limit_length().rotated(-yaw)
    var speed=4.1 if Input.is_key_pressed(KEY_SHIFT) else 2.28
    velocity=velocity.lerp(dir*speed,1-exp(-12*dt))
    var start=Vector2(wx,wz)
    var end=fit(start+velocity*dt,start) if velocity.length()>.005 else start
    var distance=start.distance_to(end)
    walked+=distance
    wx=end.x
    wz=end.y
    var stride=1.0 if speed<3 else 1.24
    var elevation=altitude(wx,wz)
    step_dist+=distance
    if step_dist>=stride:
        step_dist-=stride
        if focus:footfall(end,elevation)
    phase+=distance*PI/stride
    var h=elevation+1.52-sin(phase*2.)*.022*minf(1,velocity.length()*.6)
    cam.position=Vector3(wx,lerpf(cam.position.y,h,1-exp(-14.*dt)),wz)

func capture():
    var args=OS.get_cmdline_user_args()
    var directory=OS.get_environment("STILLWATER_CAPTURE_DIR")
    if directory.is_empty():
        directory="user://captures"
    directory=ProjectSettings.globalize_path(directory)
    if DirAccess.make_dir_recursive_absolute(directory)!=OK:
        push_error("Cannot create capture directory: "+directory)
        get_tree().quit(1)
        return
    Engine.time_scale=0.0
    for arg in args:
        var cubemap=arg.begins_with("cube")
        var index=int(arg.trim_prefix("cube"))
        go(index)
        var initial=yaw
        var views=["front","right","back","left","up","down"] if cubemap else ["normal"]
        for f in range(views.size()):
            if cubemap:
                yaw=initial-[0.,PI*.5,PI,-PI*.5,0.,0.][f]
                pitch=[0.,0.,0.,0.,PI*.5,-PI*.5][f]
                cam.fov=90
            sync_cam()
            for i in 3:await RenderingServer.frame_post_draw
            var im=get_viewport().get_texture().get_image()
            var name=directory.path_join("view"+str(index)+"_"+views[f]+".jpg")
            print("Saved: ",name," ",im.get_size()," ",im.save_jpg(name,.909 if cubemap else .89))
    get_tree().quit()
