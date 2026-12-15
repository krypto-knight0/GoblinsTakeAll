extends Node3D
# A single opaque mesh for the fire pit and two small transparent quads.
const NOISE=preload("res://scripts/breeze.tres")
const EFFECT=preload("res://scripts/campfire.gdshader")
var effects:=Node3D.new()

func _ready():
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_smooth_group(-1)
    # Dark ash bed, a ring of faceted river stones and coals.
    section(st,Vector3(0,-.03,0),Vector3(0,.026,0),.76,.71,Color("563431"),16)
    var stone_colors:=[Color("826e65"),Color("65565b"),Color("a78b76"),Color("78696a")]
    for i in 13:
        var a:=i*TAU/13.
        var center:=Vector3(cos(a),0,sin(a))*(.691+.015*sin(i*8.))
        var middle:=center+Vector3.UP*(.096+.031*cos(i*2.))
        var top:=middle+Vector3.UP*(.094+.034*sin(i*5.))
        var color:Color=stone_colors[i%4]
        section(st,center-Vector3.UP*.026,middle,.157,.19,color,7)
        section(st,middle,top,.19,.115,color,7)
    for i in 22:
        var a:=i*2.4
        var p:=Vector3(cos(a),0,sin(a))*.49*sqrt((i+.5)/22.)
        section(st,p,p+Vector3.UP*(.082+.027*sin(a)),.115,.079,Color("f04c16") if i%3 else Color("3c2929"),6)
    # Overlapping, charred logs with a lighter ring of cut wood at each end.
    for i in 5:
        var a:=i*TAU/5.
        var axis:=Vector3(cos(a),0,sin(a))
        var end:=axis*.54+Vector3.UP*.126
        var tip:=axis.rotated(Vector3.UP,2.)*.146+Vector3.UP*(.338+.06*sin(i*3.))
        var line:=(tip-end).normalized()
        section(st,end,end.lerp(tip,.59),.105,.108,Color("733624"),9)
        section(st,end.lerp(tip,.59),tip,.108,.081,Color("392022"),9)
        section(st,end-line*.005,end-line*.011,.078,.076,Color("eeac63"),9)
        section(st,end-line*.012,end-line*.016,.046,.043,Color("b76535"),9)
    st.generate_normals()
    var pit:=MeshInstance3D.new()
    var material:=StandardMaterial3D.new()
    material.vertex_color_use_as_albedo=true
    material.roughness=1.
    pit.mesh=st.commit()
    pit.material_override=material
    add_child(pit)
    add_child(effects)
    billboard(true,Vector2(2.1,2.85),.61)
    billboard(false,Vector2(1.54,1.57),.185)

func section(st:SurfaceTool,start:Vector3,finish:Vector3,r0:float,r1:float,color:Color,sides:int):
    var axis:=(finish-start).normalized()
    var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
    var v:=axis.cross(u)
    st.set_color(color)
    for i in sides:
        var a:=TAU*i/sides
        var b:=TAU*(i+1)/sides
        var d0:=u*cos(a)+v*sin(a)
        var d1:=u*cos(b)+v*sin(b)
        var p:=start+r0*d0
        var q:=start+r0*d1
        var r:=finish+r1*d0
        var s:=finish+r1*d1
        for point in [p,r,q,q,r,s,finish,s,r,start,p,q]:st.add_vertex(point)

func billboard(smoke:bool,size:Vector2,bottom:float):
    var quad:=QuadMesh.new()
    quad.size=size
    var mat:=ShaderMaterial.new()
    mat.shader=EFFECT
    mat.set_shader_parameter("smoke",smoke)
    mat.set_shader_parameter("flow",NOISE)
    mat.render_priority=1 if smoke else 2
    var node:=MeshInstance3D.new()
    node.name="Smoke" if smoke else "Flame"
    node.mesh=quad
    node.material_override=mat
    node.position.y=bottom+size.y*.5
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.extra_cull_margin=size.x*.5
    node.visibility_range_end=36.
    effects.add_child(node)
