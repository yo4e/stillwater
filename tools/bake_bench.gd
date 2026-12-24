# Run from the project root after changing the bench model, its site or the sun.
# godot --headless --path src --script "$PWD/tools/bake_bench.gd"
extends SceneTree

const SIZE := 512
const SUN := Vector3(0.5026,0.43837,-0.74517)
var field: PackedFloat32Array

func altitude(px: float,pz: float) -> float:
    var u := (px+40)*3.0
    var v := (pz+40)*3.0
    var i := int(u)+int(v)*241
    return lerpf(lerpf(field[i],field[i+1],u-int(u)),lerpf(field[i+241],field[i+242],u-int(u)),v-int(v))

func _initialize():
    var bytes := FileAccess.get_file_as_bytes("res://valley.data")
    field=bytes.decompress_dynamic(48000000,FileAccess.COMPRESSION_GZIP).slice(0,241*241*4).to_float32_array()
    var bench := preload("res://bench.gd").new()
    bench.setup(altitude)
    var mat := bench.transform
    var arrays := bench.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var img := Image.create(SIZE,SIZE,false,Image.FORMAT_L8)
    img.fill(Color.BLACK)
    var projected := PackedVector2Array()
    var height := PackedFloat32Array()
    for point in vertices:
        var pos: Vector3 = mat*point
        var projected_pos := pos-SUN*(pos.y/SUN.y)
        projected.append((Vector2(projected_pos.x,projected_pos.z)-Vector2(-3.84,13.68))*(SIZE/4.48))
        height.append(pos.y*0.5)
    for v in range(0,index.size(),3):
        var i := index[v]
        var j := index[v+1]
        var k := index[v+2]
        var a := projected[i]
        var b := projected[j]
        var c := projected[k]
        var ab := b-a
        var ac := c-a
        var area := ab.cross(ac)
        if absf(area)<0.00001:
            continue
        for y in range(floori(minf(a.y,minf(b.y,c.y))),ceili(maxf(a.y,maxf(b.y,c.y)))):
            for x in range(floori(minf(a.x,minf(b.x,c.x))),ceili(maxf(a.x,maxf(b.x,c.x)))):
                var v0 := Vector2(x+0.5,y+0.5)-a
                var s := v0.cross(ac)/area
                var t := ab.cross(v0)/area
                if s<0 or t<0 or s+t>1: continue
                var z := height[i]*(1.-s-t)+s*height[j]+t*height[k]
                if z>img.get_pixel(x,y).r:
                    img.set_pixel(x,y,Color(z,z,z))
    var err := img.save_png("res://bench_sun.png")
    print("Seat centre ",bench.position," triangles ",index.size()/3," bake ",err)
    bench.free()
    quit(err)
