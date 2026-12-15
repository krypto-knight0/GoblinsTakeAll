extends Node3D
# The same radial profile drives the beach mesh, movement boundary and navigation.
const NOISE = preload("res://scripts/breeze.tres")
const LANDING = Vector2(0,28.25)
const PIER = Rect2(-1.24,20.6,2.48,9.45)
const SEGMENTS = 192
const SEA_Y := -.26
# Each profile point is (distance beyond the beach, elevation).
const WATERLINE := Vector2(.52,SEA_Y)
const WADE_EDGE := Vector2(1.6,SEA_Y-.32)
const MOORING := Vector2(-2.33,27.45)
var phase:float
var grass:=ShaderMaterial.new()
var boat:Node3D

func coast(dir:float) -> float:
    return 24.6+1.05*sin(3*dir+phase)+.69*cos(5*dir-1.7*phase)+.46*sin(9*dir+.3)

func margin(p:Vector2) -> float:
    return coast(p.angle())-p.length()

func dry(p:Vector2,r:float) -> bool:
    if PIER.grow(-r).has_point(p):return true
    return p.length_squared()<440 or margin(p)>r

func walkable(p:Vector2,r:float) -> bool:
    if p.length_squared()<440 or PIER.grow(-r).has_point(p):return true
    var inland:=margin(p)
    if inland < -WADE_EDGE.x:return false
    # Keep the sides of the raised pier and the moored hull solid.
    if inland<0. and PIER.grow(r).has_point(p):return false
    var local:=(p-MOORING).rotated(-.11)
    return (local/Vector2(.85+r,2.+r)).length_squared()>1.

func beach_height(p:Vector2) -> float:
    if p.length_squared()<440 or PIER.has_point(p):return 0.
    var outward:=-margin(p)
    if outward<=0.:return 0.
    if outward<WATERLINE.x:return WATERLINE.y*outward/WATERLINE.x
    var t:=inverse_lerp(WATERLINE.x,WADE_EDGE.x,outward)
    return lerpf(WATERLINE.y,WADE_EDGE.y,clampf(t,0.,1.))

func track(p:Vector3):
    grass.set_shader_parameter("player_position",p)

func make_world(seed_phase:float):
    phase=seed_phase
    var land:=MeshInstance3D.new()
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings:=[Vector2(0,0),Vector2(-4.,0),Vector2(-1.2,0),Vector2(0.,0.),WATERLINE,WADE_EDGE,Vector2(3.,-1.2),Vector2(12.,-5.)]
    for k in rings.size():
        var profile:Vector2=rings[k]
        for i in SEGMENTS:
            var angle:=TAU*i/SEGMENTS
            var r:=coast(angle)+profile.x if k>0 else 0.
            var offset:=Vector2.from_angle(angle)*r
            st.set_uv(Vector2(-profile.x if k>0 else 24.,0))
            st.set_normal(Vector3.UP)
            st.add_vertex(Vector3(offset.x,profile.y,offset.y))
            if k>0:
                var a:=k*SEGMENTS+i
                var b:=k*SEGMENTS+(i+1)%SEGMENTS
                for idx in [a-SEGMENTS,a,b,b,b-SEGMENTS,a-SEGMENTS]:st.add_index(idx)
    land.mesh=st.commit()
    var ground:=ShaderMaterial.new()
    ground.shader=preload("res://scripts/ground.gdshader")
    ground.set_shader_parameter("grain",NOISE)
    land.material_override=ground
    add_child(land)
    var sea:=MeshInstance3D.new()
    var plane:=PlaneMesh.new()
    plane.size=Vector2(1100,1100)
    # The vertex shader concentrates the grid around the island.
    plane.subdivide_depth=160
    plane.subdivide_width=160
    sea.mesh=plane
    sea.position.y=SEA_Y
    var water:=ShaderMaterial.new()
    water.shader=preload("res://scripts/water.gdshader")
    water.set_shader_parameter("waves",NOISE)
    sea.material_override=water
    sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sea)
    make_dock()

func meadow(points:Array,random:RandomNumberGenerator):
    # Three-dimensional tufts with upward normals. Batch by patch for frustum culling.
    var tuft:=SurfaceTool.new()
    tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 10:
        var dir:=Vector2.from_angle(i*2.399)
        var p:=dir*sqrt(float(i)/12)*.34
        var base:=Vector3(p.x,-.012,p.y)
        var half_width:=Vector3(-dir.y,0,dir.x)*random.randf_range(.021,.042)
        var top:=base+Vector3(dir.x*.09,random.randf_range(.16,.38),dir.y*.09)
        for v in [base+half_width,base-half_width,top]:
            tuft.set_normal(Vector3.UP)
            tuft.set_uv(Vector2(0,1 if v==top else 0))
            tuft.add_vertex(v)
    var mesh:=tuft.commit()
    grass.shader=preload("res://scripts/grass.gdshader")
    grass.set_shader_parameter("noise_map",NOISE)
    var patches:={}
    for p in points:
        var tile:Vector2i=Vector2i((p/9.).floor())
        if not patches.has(tile):patches[tile]=[]
        patches[tile].append(p)
    for batch in patches.values():
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=mesh
        mm.instance_count=batch.size()
        for i in batch.size():
            var p:Vector2=batch[i]
            var scale_factor:=random.randf_range(.68,1.21)
            var basis:=Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*scale_factor)
            mm.set_instance_transform(i,Transform3D(basis,Vector3(p.x,0,p.y)))
        var node:=MultiMeshInstance3D.new()
        node.multimesh=mm
        node.material_override=grass
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.visibility_range_end=25
        node.extra_cull_margin=.4
        add_child(node)

func paint(tint:String) -> StandardMaterial3D:
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color(tint)
    mat.roughness=.8
    return mat

func piece(parent:Node3D,at:Vector3,dimensions:Vector3,mat:Material,round_post:=false) -> MeshInstance3D:
    var item:=MeshInstance3D.new()
    if round_post:
        var post:=CylinderMesh.new()
        post.radial_segments=10
        post.height=1.
        item.mesh=post
    else:item.mesh=BoxMesh.new()
    item.position=at
    item.scale=dimensions
    item.material_override=mat
    parent.add_child(item)
    return item

func beam(parent:Node3D,a:Vector3,b:Vector3,thickness:float,height:float,mat:Material):
    var bar:=piece(parent,(a+b)/2,Vector3(thickness,height,a.distance_to(b)+.025),mat)
    bar.look_at(parent.to_global(b),Vector3.UP)

func make_dock():
    var oak:=paint("a96641")
    var pine:=paint("c48351")
    var dark:=paint("69412f")
    var cord:=paint("eaca8a")
    var red:=paint("db3423")
    var rim:=paint("ff5532")
    var brass:=paint("f1ae41")
    var ivory:=paint("fff3cf")
    for i in 24:
        piece(self,Vector3(0,-.055,20.8+.394*i),Vector3(2.65,.128,.382),pine if i%3 else oak)
    for side in [-1.,1.]:
        var x:float=side*1.28
        piece(self,Vector3(x,-.165,25.32),Vector3(.19,.2,9.55),dark)
        for z in [23.,25.25,27.5,29.75]:
            piece(self,Vector3(x,-.65,z),Vector3(.215,2.26,.215),dark,true)
            piece(self,Vector3(x,.48,z),Vector3(.201,.025,.201),pine,true)
            for j in 3:
                piece(self,Vector3(x,.27+j*.045,z),Vector3(.244,.039,.244),cord,true)
            if z<29. and (side>0 or z<25.):
                for j in 5:
                    var a:=j/5.
                    var b:=(j+1)/5.
                    beam(self,Vector3(x,.3-.14*sin(PI*a),z+a*2.25),Vector3(x,.3-.14*sin(PI*b),z+b*2.25),.043,.043,cord)
    # A turquoise flag and gold bands mark the extraction point.
    piece(self,Vector3(1.28,1.35,27.5),Vector3(.105,2.7,.105),dark,true)
    for y in [1.77,2.52,2.68]:
        piece(self,Vector3(1.28,y,27.5),Vector3(.14,.086,.14),brass,true)
    var banner:=MeshInstance3D.new()
    var cloth:=SurfaceTool.new()
    cloth.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
    for i in 21:
        var u:=i/20.
        for j in 2:
            cloth.set_uv(Vector2(u,j))
            cloth.set_normal(Vector3.BACK)
            cloth.add_vertex(Vector3(u*1.14,(.5-j)*(.72-.25*u),0))
    banner.mesh=cloth.commit()
    banner.position=Vector3(1.28,2.14,27.5)
    var silk:=ShaderMaterial.new()
    silk.shader=preload("res://scripts/pennant.gdshader")
    banner.material_override=silk
    add_child(banner)
    boat=Node3D.new()
    add_child(boat)
    boat.position=Vector3(MOORING.x,SEA_Y+.025,MOORING.y)
    boat.rotation.y=-.11
    for i in 13:
        var z:float=(i-6)*.285
        var width:=1.44*(1.-pow(absf(z)/1.92,2.4))
        piece(boat,Vector3(0,-.085,z),Vector3(width,.145,.29),oak if i%2 else dark)
    for side in [-1.,1.]:
        for i in 8:
            var a:=i*.25-1.
            var b:=a+.25
            var p:=Vector3(side*.76*(1.-pow(absf(a),2.4)),.1+.13*a*a,a*1.94)
            var q:=Vector3(side*.76*(1.-pow(absf(b),2.4)),.1+.13*b*b,b*1.94)
            beam(boat,p,q,.13,.48,red)
            beam(boat,p+Vector3.UP*.14,q+Vector3.UP*.14,.139,.059,ivory)
            beam(boat,p+Vector3.UP*.26,q+Vector3.UP*.26,.17,.09,rim)
    for z in [-.85,.15,.91]:
        piece(boat,Vector3(0,.236,z),Vector3(1.41-absf(z)*.19,.088,.28),pine)
    beam(boat,Vector3(-.51,.37,-1.32),Vector3(.35,.37,1.1),.08,.08,dark)
    beam(boat,Vector3(.25,.37,.87),Vector3(.42,.37,1.38),.22,.06,oak)

func _process(_dt:float):
    if boat:
        var t:=Time.get_ticks_msec()*.001
        boat.position.y=SEA_Y+.025+.028*sin(t*2.1)
        boat.rotation.z=.033*sin(t*1.73)
