extends MeshInstance3D

# Local +Z is the back. All dimensions are in metres. The bench is one static
# mesh, including the fasteners. Only the camera moves during the interaction.
const SITE := Vector2(-0.43, 14.10)
const ANGLE := -0.077
const SEAT := 0.445
const EYES := SEAT + 0.725
const HALF := Vector2(0.93, 0.32)
const TIMBER := 0.0
const IRON := 0.5
const BRASS := 1.0
var builder := SurfaceTool.new()
var vertices := 0

func local_xz(p: Vector2) -> Vector2:
    return (p-SITE).rotated(ANGLE)

func can_sit(p: Vector2) -> bool:
    var q := local_xz(p)
    return q.length_squared() < 2.95*2.95 and q.y > -1.03

func keep_clear(p: Vector2) -> Vector2:
    var q := local_xz(p)
    var nearest := q.clamp(-HALF, HALF)
    var gap := q-nearest
    if gap.length_squared() >= 0.23*0.23:
        return p
    if gap.is_zero_approx():
        return SITE+Vector2(q.x, -0.55 if q.y<0.0 else 0.55).rotated(-ANGLE)
    return SITE+(nearest+gap.normalized()*0.23).rotated(-ANGLE)

func hit(cam: Camera3D, screen: Vector2) -> bool:
    var ray := global_transform.basis.inverse()*cam.project_ray_normal(screen)
    var eye := to_local(cam.project_ray_origin(screen))
    var back := AABB(Vector3(-0.93,0.45,0.15),Vector3(1.86,0.50,0.21))
    var seat := AABB(Vector3(-0.93,0.29,-0.26),Vector3(1.86,0.19,0.52))
    return back.intersects_ray(eye,ray)!=null or seat.intersects_ray(eye,ray)!=null

func setup(altitude: Callable):
    position=Vector3(SITE.x,altitude.call(SITE.x,SITE.y),SITE.y)
    rotation.y=ANGLE
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Five slightly dished seat boards, then the reclining back.
    for i in 5:
        var j := float(i-2)
        var center := Vector3(0,SEAT-0.022+j*j*0.0025, j*0.099)
        plank(center,Vector3(1.816,0.044,0.089),0.006,Basis(Vector3.RIGHT,-j*0.048),i+1)
        for side in [-0.718,0.718]:
            stud(center+Vector3(side,0.022,0),Vector3.UP,0.008)
    var lean := Basis(Vector3.RIGHT,0.193)
    for i in 3:
        var center := Vector3(0,0.566,0.21)+lean.y*(i*0.133)
        plank(center,Vector3(1.836,0.119,0.044),0.007,lean,i+6)
        for side in [-0.718,0.718]:
            stud(center+Vector3(side,0,0)-lean.z*0.022,-lean.z,0.010)
            stud(center+Vector3(side,0,0)+lean.z*0.079,lean.z,0.012)
    beam(Vector3(0,0.305,0.112),Vector3(1.45,0.052,0.05))
    beam(Vector3(0,0.378,-0.147),Vector3(1.45,0.044,0.036))
    for side in [-1.0,1.0]:
        var x: float = side*0.718
        beam(Vector3(x,0.371,0.0),Vector3(0.071,0.065,0.501))
        brace(x,Vector2(0.313,0.214),Vector2(0.887,0.326),0.061,0.057)
        for sign_z in [-1.0,1.0]:
            var z: float = 0.225*sign_z
            var p := SITE+Vector2(x,z).rotated(-ANGLE)
            var base: float = altitude.call(p.x,p.y)-position.y
            beam(Vector3(x,base-0.034,z),Vector3(0.159,0.109,0.141),0.013)
            brace(x,Vector2(base+0.009,z),Vector2(0.371,0.153*sign_z),0.073,0.065)
            for inset in [-0.059,0.059]:
                stud(Vector3(x+inset,base+0.020,z),Vector3.UP,0.009)
            stud(Vector3(x+side*0.038,0.352,sign_z*0.159),Vector3.RIGHT*side,0.013)
        # Braced side frame and rounded arm support under a solid timber cap.
        brace(x,Vector2(0.175,-0.19),Vector2(0.341,-0.034),0.033,0.035)
        brace(x,Vector2(0.175,0.19),Vector2(0.341,0.034),0.033,0.035)
        var arm: float = side*0.819
        beam(Vector3(side*0.774,0.357,-0.169),Vector3(0.165,0.043,0.046))
        brace(arm,Vector2(0.35,-0.169),Vector2(0.627,-0.157),0.041,0.046)
        brace(arm,Vector2(0.534,-0.162),Vector2(0.634,-0.059),0.031,0.030)
        beam(Vector3(arm,0.635,0.011),Vector3(0.048,0.038,0.41))
        var axis := Basis(Vector3.UP,PI*0.5)
        plank(Vector3(arm,0.672,-0.002),Vector3(0.46,0.044,0.082),0.014,axis,9 if side>0 else 10)
        for z in [-0.155,0.147]:
            stud(Vector3(arm,0.694,z),Vector3.UP,0.006)
        stud(Vector3(arm+side*0.022,0.605,-0.16),Vector3.RIGHT*side,0.008)
    mesh=builder.commit()
    builder=null

func beam(c: Vector3, dims: Vector3, bevel: float = 0.006):
    plank(c,dims,bevel,Basis.IDENTITY,0)

func brace(x: float, a: Vector2, b: Vector2, w: float, d: float):
    var mid := (a+b)*0.5
    plank(Vector3(x,mid.x,mid.y),Vector3(w,a.distance_to(b),d),0.006,
        Basis(Vector3.RIGHT,(b-a).angle()),0)

# Chamfer every face, including the end grain. Rounded edge normals catch
# grazing light, and local-space texture coordinates always follow the cut.
func plank(c: Vector3, dims: Vector3, r: float, basis: Basis, number: int):
    var half := dims*0.5
    var core := half-Vector3.ONE*r
    var palette := TIMBER if number>0 else IRON
    for k in 3:
        var a := (k+1)%3
        var b := (k+2)%3
        for face in [-1.0,1.0]:
            var begin := vertices
            for j in 4:
                for i in 4:
                    var p := Vector3.ZERO
                    p[k]=half[k]*face
                    p[a]=[-half[a],-core[a],core[a],half[a]][i]
                    p[b]=[-half[b],-core[b],core[b],half[b]][j]
                    var q := p.clamp(-core,core)
                    var n := (p-q).normalized()
                    var pos := q+n*r
                    var uv := Vector2(pos.x,pos.y if k==2 else pos.z)
                    if k==0:
                        uv=Vector2(pos.z,pos.y)
                    var wear := 1.0 if i==0 or i==3 or j==0 or j==3 else 0.0
                    builder.set_color(Color(palette,number/12.0,1.0 if k==0 else 0.0,wear))
                    builder.set_uv(uv)
                    builder.set_normal(basis*n)
                    builder.add_vertex(c+basis*pos)
                    vertices+=1
                    if i>0 and j>0:
                        var v := begin+j*4+i
                        quad(v-5,v-4,v,v-1,face<0.0)

func quad(a: int,b: int,c: int,d: int,reverse: bool):
    for i in ([a,b,c,a,c,d] if reverse else [a,c,b,a,d,c]):
        builder.add_index(i)

# A dark washer, a narrow bevel, and a domed head for each fixing.
func stud(c: Vector3, axis: Vector3, r: float):
    var right := Vector3.RIGHT if absf(axis.x)<0.5 else Vector3.UP
    var up := axis.cross(right)
    var profile := [Vector2(1.24,-0.08),Vector2(1.24,0.09),Vector2(1.0,0.14),
        Vector2(0.9,0.26),Vector2(0.60,0.42),Vector2(0,0.49)]
    const SIDES := 10
    var begin := vertices
    for j in profile.size():
        var point: Vector2 = profile[j]
        for i in SIDES:
            var angle := float(i)*TAU/SIDES
            var radial := right*cos(angle)+up*sin(angle)
            builder.set_normal(radial.lerp(axis,clampf((j-1)*0.25,0.,1.)).normalized())
            builder.set_color(Color(IRON if j<2 else BRASS,0,0,0))
            builder.set_uv(Vector2.ZERO)
            builder.add_vertex(c+(radial*point.x+axis*point.y)*r)
            vertices+=1
            if j>0:
                var a := begin+(j-1)*SIDES+i
                var b := begin+(j-1)*SIDES+(i+1)%SIDES
                quad(a,b,b+SIDES,a+SIDES,false)
