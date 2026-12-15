extends Node3D

const Island=preload("res://scripts/island.gd")
var island:=Island.new()
var camp:=preload("res://scripts/campfire.gd").new()
var rng := RandomNumberGenerator.new()
var packed := {}
var ledges:Dictionary={}
var blocks: Array[Rect2] = []
var bushes:Array[Node3D]=[]
var cover: Array[Vector2] = []
var buildings := []
var market_side := -1
var target: Vector2
var apples: Node3D
var dock := Island.LANDING
var grid := AStarGrid2D.new()
var batches := {}

func prop(asset:String, x:float, z:float, yaw:=0.0, size:=1.0, y:=0.0, parent:Node3D=self) -> Node3D:
    if not packed.has(asset):
        packed[asset]=load("res://art/environment/{0}/{0}.gltf".format([asset]))
    var obj:Node3D=packed[asset].instantiate()
    parent.add_child(obj)
    obj.position=Vector3(x,y,z)
    obj.rotation.y=yaw
    obj.scale*=size
    return obj

func scatter(asset:String,x:float,z:float,size:float,y:=0.0):
    if not batches.has(asset): batches[asset]=[]
    var basis:=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size)
    batches[asset].append(Transform3D(basis,Vector3(x,y,z)))

func finish_batches():
    for asset in batches:
        var src:=prop(asset,0,0)
        var mesh:MeshInstance3D=src.find_children("*","MeshInstance3D")[0]
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=mesh.mesh
        mm.instance_count=batches[asset].size()
        for i in mm.instance_count: mm.set_instance_transform(i,batches[asset][i])
        var node:=MultiMeshInstance3D.new()
        node.multimesh=mm
        if asset in ["Grass_Common_Short","Flower_3_Group","Pebble_Round_1"]:
            node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)
        src.free()

func block(x:float,z:float,w:float,d:float):
    blocks.append(Rect2(x-w/2,z-d/2,w,d))

func lighting():
    var env:=Environment.new()
    var sky:=Sky.new()
    var sky_mat:=ShaderMaterial.new()
    sky_mat.shader=preload("res://scripts/sky.gdshader")
    sky_mat.set_shader_parameter("clouds",Island.NOISE)
    sky.radiance_size=Sky.RADIANCE_SIZE_32
    sky.process_mode=Sky.PROCESS_MODE_REALTIME
    sky.sky_material=sky_mat
    env.sky=sky
    env.background_mode=Environment.BG_SKY
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("dceaff")
    env.ambient_light_energy=.48
    env.fog_enabled=true
    env.fog_light_color=Color("b3daf3")
    env.fog_density=.004
    env.fog_sky_affect=.12
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    env.tonemap_exposure=1.0
    var world:=WorldEnvironment.new()
    world.environment=env
    add_child(world)
    var sun:=DirectionalLight3D.new()
    add_child(sun)
    sun.rotation_degrees=Vector3(-48,36,0)
    sun.light_color=Color("fff0cd")
    sun.light_energy=.84
    sun.shadow_enabled=true
    sun.directional_shadow_max_distance=31
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.shadow_blur=1.05

func bake_house(h:Node3D):
    # Merge wall modules by material, preserving per-building camera cutaways.
    var surfaces:={}
    for part in h.find_children("*","MeshInstance3D",true,false):
        var transform_to_house:Transform3D=h.global_transform.affine_inverse()*part.global_transform
        for i in part.mesh.get_surface_count():
            var mat:Material=part.get_active_material(i)
            var key:=mat.resource_name
            if mat is StandardMaterial3D and mat.albedo_texture:
                key=mat.albedo_texture.resource_path+str(mat.albedo_color)
            if not surfaces.has(key):
                var st:=SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                st.set_material(mat)
                surfaces[key]=st
            surfaces[key].append_from(part.mesh,i,transform_to_house)
    for child in h.get_children():child.free()
    var merged:=ArrayMesh.new()
    for st in surfaces.values():st.commit(merged)
    var result:=MeshInstance3D.new()
    result.mesh=merged
    h.add_child(result)

func house(x:float,z:float,shop:bool,turn:=0.0):
    var h:=Node3D.new()
    add_child(h)
    h.position=Vector3(x,0,z)
    h.rotation.y=turn
    var footprint:=Rect2(x-3,z-3,6,6)
    buildings.append([h,footprint])
    block(x,z,6.18,6.18)
    for face in 4:
        var wall:=Node3D.new()
        h.add_child(wall)
        wall.rotation.y=face*PI/2
        for i in [-2,0,2]:
            if face==0 and i==0:
                prop("Wall_Plaster_Door_Round",0,3,0,1,0,wall)
                prop("Door_1_Round",-.52,3,0,1,0,wall)
            elif (face==0 or i==0):
                prop("Wall_Plaster_Window_Wide_Round",i,3,0,1,0,wall)
                prop("Window_Wide_Round1",i,3,0,1,0,wall)
                prop("WindowShutters_Wide_Round_Open",i,3,0,1,0,wall)
            else:
                prop("Wall_Plaster_Straight",i,3,0,1,0,wall)
        prop("Corner_Exterior_Wood",3,3,0,1,0,wall)
        if face%2==0:
            prop("Roof_Front_Brick6",0,3,0,1,3,wall)
        if face==0 or rng.randf()<.55:
            prop("Prop_Vine1",2.8 if x>0 else -2.8,3.16,0,1,2.93,wall)
    var roof:=prop("Roof_RoundTiles_6x6",0,0,0,1,3,h)
    if not shop:
        var tint:Color=[Color("436d8a"),Color("447667"),Color("9b433c"),Color("63537d")][rng.randi_range(0,3)]
        for mesh in roof.find_children("*","MeshInstance3D"):
            for i in mesh.mesh.get_surface_count():
                var m=mesh.mesh.surface_get_material(i).duplicate()
                if "Round" in m.resource_name or i==1:
                    var tiles:=ShaderMaterial.new()
                    tiles.shader=preload("res://scripts/tiles.gdshader")
                    tiles.set_shader_parameter("tiles",m.albedo_texture)
                    tiles.set_shader_parameter("tint",tint)
                    mesh.set_surface_override_material(i,tiles)
    prop("Prop_Chimney",1.68*signf(x),rng.randf_range(-2,1),0,1,4.05,h)
    var side:=signf(x)
    h.scale.y=1. if shop else rng.randf_range(.86,1.23)
    bake_house(h)
    var crate_pos:=Vector2(x,z)+Vector2(side*2.4,3.61).rotated(-turn)
    var along:=Vector2.RIGHT.rotated(-turn)*side
    var barrel:=crate_pos-along*.4
    var crate:=crate_pos+along*.41
    prop("Barrel",barrel.x,barrel.y,.7)
    prop("Prop_Crate",crate.x,crate.y,.12,.76)
    var dims:=Vector2(1.57,.89).rotated(-turn).abs()
    block(crate_pos.x,crate_pos.y,dims.x,dims.y)
    ledges[blocks.back()]=.81
    if shop:
        target=Vector2(x-side*1.85,z+4.68)
        prop("Stall_Empty",target.x,target.y-.46,0,1.04)
        apples=prop("FarmCrate_Apple",target.x,target.y-.24,0,1.25,1.0)
        fill_crate()
        prop("Barrel_Apples",target.x+side*1.13,target.y-.04,-.1,1.06)
        block(target.x+side*.25,target.y-.39,2.58,1.17)
    else:
        var fruit_pos:=Vector2(x,z)+Vector2(-side*1.67,3.68).rotated(-turn)
        prop("Barrel_Apples",fruit_pos.x,fruit_pos.y,.3)
        block(fruit_pos.x,fruit_pos.y,.8,.8)
        ledges[blocks.back()]=.89

func fill_crate():
    # Make the fruit legible even when the awning is in shadow.
    var fruit:=SphereMesh.new()
    fruit.radial_segments=10
    fruit.rings=5
    var red:=StandardMaterial3D.new()
    red.albedo_color=Color("e53023")
    red.emission_enabled=true
    red.emission=Color("691309")
    red.roughness=.45
    fruit.material=red
    var leaf:=SphereMesh.new()
    leaf.radial_segments=6
    leaf.rings=3
    var green:=StandardMaterial3D.new()
    green.albedo_color=Color("a4d346")
    leaf.material=green
    for i in 11:
        var apple:=MeshInstance3D.new()
        apple.mesh=fruit
        apples.add_child(apple)
        apple.scale=Vector3(.16,.145,.16)
        if i<8:apple.position=Vector3((i%4-1.5)*.15,.24,(i/4-.5)*.15)
        else:apple.position=Vector3((i-9)*.155,.346,0)
        var sprig:=MeshInstance3D.new()
        sprig.mesh=leaf
        apple.add_child(sprig)
        sprig.scale=Vector3(.54,.14,.21)
        sprig.position=Vector3(.14,.53,.02)
        sprig.rotation.z=.6
        apple.rotation.y=i*2.5

func generate(number:int):
    rng.seed=number
    lighting()
    add_child(island)
    island.make_world(rng.randf()*TAU)
    market_side=1 if rng.randf()>.5 else -1
    # The market fronts the central cross street. The coast lots can be gardens.
    for side in [-1.,1.]:
        for row in [0,1,-1]:
            var x:float=side*rng.randf_range(5.48,6.03)
            var z:float=row*11.6+rng.randf_range(-.28,.27)
            var turn:=0.
            if row!=0:
                turn=[0.,-side*PI/2,PI if row>0 else 0.][rng.randi_range(0,2)]
            house(x,z,side==market_side and row==0,turn)
        house(side*rng.randf_range(16.69,17.37),rng.randf_range(-.3,.3),false,-side*PI/2)
        var lot:=Vector2(16.48*side,-10.46)
        if island.margin(lot+Vector2(side*3.25,-3.25))>.45 and rng.randf()>.36:
            house(lot.x,lot.y,false,-side*PI/2)
        for p in [Vector2(2.58,18.1),Vector2(9.5,9.),Vector2(2.12,2.),Vector2(9.55,-2.8),Vector2(2.17,-9.),Vector2(13.9,7.98),Vector2(6.35,-18.07)]:
            var point:Vector2=Vector2(side*p.x,p.y)+Vector2(rng.randf_range(-.23,.23),rng.randf_range(-.38,.38))
            if island.dry(point,.48) and clear(point,.48):
                cover.append(point)
                bushes.append(prop("Bush_Common_Flowers",point.x,point.y,rng.randf()*TAU,1.05))
        # Orchard and shade trees leave a clear view from the jetty.
        for p in [Vector2(7.7,18.6),Vector2(13.7,12.7),Vector2(17.6,9.3),Vector2(16.,11.6),Vector2(20.4,1.),Vector2(13.92,-15.2),Vector2(5.5,-19.)]:
            var point:Vector2=Vector2(side*p.x,p.y)+Vector2(rng.randf_range(-.95,.95),rng.randf_range(-.67,.67))
            if clear(point,.7) and island.margin(point)>2.:
                scatter("CommonTree_1" if rng.randf()<.5 else "CommonTree_3",point.x,point.y,rng.randf_range(.78,1.24))
                block(point.x,point.y,.54,.54)
    # Follow the procedural beach on the boat side of the dock.
    var direction:=Vector2(-.145,1.).normalized()
    var shore_point:=direction*(island.coast(direction.angle())-1.18)
    camp.position=Vector3(shore_point.x,0,shore_point.y)
    add_child(camp)
    block(shore_point.x,shore_point.y,1.44,1.44)
    var tufts:=[]
    for i in 15800:
        var p:=Vector2(rng.randf_range(-24.,24.),rng.randf_range(-24.,24.))
        var q:=p.abs()
        var shore:=island.margin(p)
        if shore<1.9:
            if shore>-.3 and i%21==0 and q.x>1.9 and p.distance_to(shore_point)>1.:
                scatter("Pebble_Round_1",p.x,p.y,rng.randf_range(.23,1.52),-.06)
            continue
        if q.x<1.62 or (absf(q.x-11.6)<1.32 and q.y<16.65):continue
        if (absf(q.y-5.8)<1.38 and q.x<19) or (absf(q.y-16.65)<1.18 and q.x<11.8):continue
        if absf(q.x-5.8)<1. and absf(q.y-4.34)<1.47:continue
        if not clear(p,.05):continue
        tufts.append(p)
        if i%34==0:scatter("Flower_3_Group",p.x,p.y,rng.randf_range(.14,.31))
        elif i%89==0:scatter("Mushroom_Common",p.x,p.y,rng.randf_range(.22,.45))
    island.meadow(tufts,rng)
    finish_batches()
    grid.region=Rect2i(-56,-56,113,118)
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    for x in range(-56,57):
        for z in range(-56,62):
            if not island.walkable(Vector2(x,z)*.5,.34):
                grid.set_point_solid(Vector2i(x,z))
    for rect in blocks:
        var min_cell:=Vector2i((rect.grow(.34).position*2).ceil())
        var max_cell:=Vector2i((rect.grow(.34).end*2).floor())
        grid.fill_solid_region(Rect2i(min_cell,max_cell-min_cell+Vector2i.ONE))

func support(point:Vector2) -> float:
    for rect in ledges:
        if rect.grow(.27).has_point(point):return ledges[rect]
    return 0.

func clear(point:Vector2,radius:=.27,height:=0.) -> bool:
    if not island.walkable(point,radius):return false
    for r in blocks:
        if r.grow(radius).has_point(point) and height<ledges.get(r,INF):return false
    return true

func slide(p:Vector2,step:Vector2,height:=0.) -> Vector2:
    if clear(p+Vector2(step.x,0),.27,height):p.x+=step.x
    if clear(p+Vector2(0,step.y),.27,height):p.y+=step.y
    return p

func visible_line(a:Vector2,b:Vector2,pad:=0.0) -> bool:
    if pad>0. and maxf(a.length_squared(),b.length_squared())>440.:
        var count:=ceili(a.distance_to(b)*2.)
        for i in range(1,count):
            if not island.walkable(a.lerp(b,float(i)/count),pad):return false
    var delta:=b-a
    if absf(delta.x)<.0001:delta.x=.0001
    if absf(delta.y)<.0001:delta.y=.0001
    for rect in blocks:
        var r:=rect.grow(pad)
        var first:=(r.position-a)/delta
        var last:=(r.end-a)/delta
        var low:=first.min(last)
        var high:=first.max(last)
        if maxf(0,maxf(low.x,low.y))<=minf(1,minf(high.x,high.y)):return false
    return true

func waypoint(a:Vector2,b:Vector2) -> Vector2:
    if visible_line(a,b,.26):return b
    var path:=grid.get_id_path(nearest_cell(a),nearest_cell(b),true)
    for i in range(path.size()-1,0,-1):
        var point:=Vector2(path[i])*.5
        if visible_line(a,point,.258):return point
    return Vector2(nearest_cell(a))*.5

func nearest_cell(p:Vector2) -> Vector2i:
    var center:=Vector2i((p*2).round())
    for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
        var cell:Vector2i=center+offset
        if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):return cell
    return center
