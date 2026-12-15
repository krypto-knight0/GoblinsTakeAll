extends Node3D

var kind:String
var body:Node3D
var anim:AnimationPlayer
var pos:Vector2:
    get:return Vector2(position.x,position.z)
    set(v):position=Vector3(v.x,.022,v.y)
var route:Array
var index:=0
var wait:=0.0
var alert:=0.0
var seen:=false
var last_known:=Vector2.ZERO
var model:String
var support:=0.
var lift:=0.
var ground_y:=0.
var vertical_speed:=0.
var landing:=0.
var next_aim:=Vector2.ZERO
var repath:=0.

func jump():
    if airborne():return
    vertical_speed=6.35
    landing=0.

func airborne() -> bool:
    return lift>support or vertical_speed>0.

func gravity(dt:float,floor_y:float):
    landing=maxf(0.,landing-dt)
    if not airborne():return
    # Preserve the world-space jump arc when the beach slopes below the actor.
    lift+=ground_y-floor_y
    lift+=vertical_speed*dt-9.1*dt*dt
    vertical_speed-=18.2*dt
    if lift<=support:
        lift=support
        vertical_speed=0.
        landing=.16


func setup(role:String,p:Vector2,angle:float,skin:String):
    kind=role
    pos=p
    model=role if skin.is_empty() else skin
    body=load("res://art/characters/{0}/{0}.glb".format([model])).instantiate()
    add_child(body)
    for mesh in body.find_children("*","MeshInstance3D"):
        mesh.layers=3
    anim=body.find_children("*","AnimationPlayer")[0]
    for clip in anim.get_animation_list():
        anim.get_animation(clip).loop_mode=Animation.LOOP_NONE if clip=="Jump_Land" else Animation.LOOP_LINEAR
    if role=="goblin":body.scale*=1.29
    else:
        body.scale*=1.87 if role=="guard" else 1.77
    rotation.y=angle
    move_actor(p,.016,false)
    anim.seek(.38,true)

func forward() -> Vector2:
    return Vector2(sin(rotation.y),cos(rotation.y))

func move_actor(to:Vector2,dt:float,sneak:=false,floor_y:=0.):
    var delta:=to-pos
    var speed:=delta.length()/dt
    var clip:String
    if speed>.04:rotation.y=lerp_angle(rotation.y,atan2(delta.x,delta.y),minf(dt*16,1))
    pos=to
    position.y+=floor_y
    if kind=="goblin":
        gravity(dt,floor_y)
        ground_y=floor_y
        position.y+=lift
        if airborne():
            clip="Jump"
            anim.speed_scale=1.45
        elif landing>0 and speed<.04:
            clip="Jump_Land"
            anim.speed_scale=3.
        elif sneak:
            clip="Crouch_Idle" if speed<.04 else "Crouch_Fwd"
            anim.speed_scale=1. if speed<.04 else 1.3
        else:
            clip="Idle" if speed<.04 else ("Jog_Fwd" if speed<3.4 else "Sprint")
            anim.speed_scale=1. if speed<.04 else (1.22 if speed<3.4 else 1.44)
    else:
        clip="Idle" if speed<.04 else ("Walk" if speed<2 else "Jog_Fwd")
        anim.speed_scale=1.0 if clip=="Idle" else clampf(speed/(1.16 if clip=="Walk" else 3.05),.72,1.6)
    if anim.current_animation!=clip:anim.play(clip,.075 if clip.begins_with("Jump") else .15)
