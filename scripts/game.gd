extends Node3D

const Town=preload("res://scripts/town.gd")
const Actor=preload("res://scripts/actor.gd")
const Hud=preload("res://scripts/hud.gd")
var town:Town
var hero:Actor
var folks:Array[Actor]=[]
var cam:=Camera3D.new()
var hud:=Hud.new()
var yaw:=0.0
var pitch:=.095
var distance:=4.9
var sneak:=false
var show_controls:=true
var reinforcements:=0
var hidden_in_bush:=false
var rustle_time:=0.
var notoriety:=0.0
var heat:=0.0
var stolen:=false
var status:=""
var near:=false
var started:=false
var spotters:=0
var active_seed:int
var chase_point:=Vector2.ZERO

func _ready():
    add_child(cam)
    cam.fov=55
    cam.near=.055
    var fill:=DirectionalLight3D.new()
    cam.add_child(fill)
    fill.rotation_degrees=Vector3(9,-22,0)
    fill.light_cull_mask=2
    fill.light_energy=.34
    var canvas:=CanvasLayer.new()
    add_child(canvas)
    canvas.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.game=self
    new_town(randi())

func spawn(role:String,point:Vector2,angle:float,route:Array,skin:="") -> Actor:
    var actor:=Actor.new()
    town.add_child(actor)
    actor.setup(role,point,angle,skin)
    actor.route=route
    if role!="goblin":folks.append(actor)
    return actor

func new_town(number:int):
    if town:town.free()
    folks.clear()
    active_seed=number
    town=Town.new()
    add_child(town)
    town.generate(number)
    hero=spawn("goblin",town.dock,PI,[])
    var side:=town.market_side
    # Patrols follow the two cross streets and the lanes around the market.
    spawn("villager",Vector2(2.45*side,6.46),-side*.56,[Vector2(-side*4,6.1),Vector2(side*2,5.8),Vector2(side*6.6,6.1)])
    spawn("guard",Vector2(-side*3.35,5.84),side*.66,[Vector2(-side*10.95,5.8),Vector2(-side*11.55,-5.8),Vector2(0,-5.8),Vector2(0,5.8)])
    spawn("villager",Vector2(-6.1,16.65),1.3,[Vector2(3.2,16.65),Vector2(0,16.65),Vector2(-9.3,16.65)],"cow_farmer")
    spawn("villager",Vector2(11.4,9.),PI,[Vector2(11.6,-5.8),Vector2(2.,-5.8),Vector2(11.6,10.8)],"guild_tailor")
    spawn("villager",Vector2(-10.,-5.8),1.,[Vector2(-.42,-5.8),Vector2(-.42,6.2),Vector2(-11.6,6.),Vector2(-11.6,-5.8)],"village_tailor")
    spawn("villager",Vector2(7.3,16.65),-1.,[Vector2(.4,16.65),Vector2(.4,8.),Vector2(8.,16.65)],"ranch_cowgirl")
    spawn("guard",Vector2(side*11.6,-3.),0,[Vector2(side*11.6,5.8),Vector2(side*11.6,16.65),Vector2(side*1.5,16.65),Vector2(side*11.6,-6.)],"white_uniform_officer")
    spawn("guard",Vector2(.25,-10.),0,[Vector2(.25,-3.),Vector2(.25,6.),Vector2(.25,-15.)],"gas_mask_officer")
    spawn("villager",Vector2(-11.6,-1.3),PI,[Vector2(-11.6,-16.65),Vector2(-4.,-16.65),Vector2(-11.6,-16.65),Vector2(-11.6,4.5)],"burgundy_witch")
    reinforcements=0
    notoriety=0
    heat=0
    spotters=0
    near=false
    started=false
    sneak=false
    stolen=false
    hidden_in_bush=false
    status=""
    yaw=0
    pitch=.095
    distance=4.9
    update_camera()

func _input(event:InputEvent):
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_R:new_town(active_seed)
            KEY_N:new_town(randi())
            KEY_E:
                if status=="" and near and not stolen:
                    stolen=true
                    town.apples.hide()
                    notoriety=minf(100,notoriety+36)
                    sound(660,970)
                    alarm(5.5)
            KEY_Q:show_controls=not show_controls
            KEY_CTRL:
                if status=="":sneak=not sneak
            KEY_SPACE:
                if status=="":
                    hero.jump()
                    started=true
                elif status=="Caught":new_town(active_seed)
                elif status=="Escaped!":new_town(randi())
            KEY_TAB:
                get_viewport().set_input_as_handled()
                if status=="":status="Paused"
                elif status=="Paused":status=""

    if status!="":return
    if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
        yaw-=event.relative.x*.006
        pitch=clampf(pitch+event.relative.y*.005,-.24,1.18)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(2.1,distance-.45)
        if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(9,distance+.45)

func sound(a:float,b:float):
    var player:=AudioStreamPlayer.new()
    var sample:=AudioStreamWAV.new()
    sample.mix_rate=22050
    sample.format=AudioStreamWAV.FORMAT_16_BITS
    var bytes:=PackedByteArray()
    bytes.resize(15436)
    for i in 7718:
        var t:=float(i)/22050
        var tone:=sin(TAU*(a if t<.13 else b)*t)
        bytes.encode_s16(i*2,int(tone*5200*exp(-9*fmod(t,.13 if t<.13 else .35))))
    sample.data=bytes
    add_child(player)
    player.stream=sample
    player.finished.connect(player.queue_free)
    player.play()

func alarm(seconds:float):
    chase_point=hero.pos
    for npc in folks:
        if npc.kind=="guard":
            if npc.alert<=0.:npc.repath=0.
            npc.alert=seconds
            npc.last_known=chase_point
            npc.wait=0.0

func rank() -> int:
    return mini(5,int(notoriety/20.0))

func _physics_process(dt:float):
    hud.queue_redraw()
    for actor in folks+[hero]:actor.anim.active=status==""
    if status!="":return
    yaw+=(float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT)))*dt*2.3
    var dir:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    var running:=Input.is_key_pressed(KEY_SHIFT) and not sneak
    if dir.length_squared()>0: started=true
    var speed:=1.38 if sneak else (5.45 if running else 2.68)
    var next:=town.slide(hero.pos,dir.normalized().rotated(-yaw)*dt*speed,hero.lift)
    hero.support=town.support(next)
    var moving:=hero.pos.distance_to(next)>.04*dt
    hero.move_actor(next,dt,sneak,town.island.beach_height(next))
    update_camera()
    if not started:return
    near=not hero.airborne() and hero.pos.distance_to(town.target)<1.43 and town.visible_line(hero.pos,town.target+Vector2(0,.34))
    update_bushes(dt,moving)
    spotters=0
    var officer_sees_player:=false
    for npc in folks:
        var offset:=hero.pos-npc.pos
        var d:=offset.length()
        var guard:=npc.kind=="guard"
        var reach:=6.4+rank()*.52 if guard else 4.45
        if sneak and not hero.airborne():reach*=.53
        elif running or hero.airborne():reach*=1.17
        var arc:=.16 if npc.alert>0 else .53
        npc.seen=not hidden_in_bush and d<reach and (d<1.26 or npc.forward().dot(offset.normalized())>arc) and town.visible_line(npc.pos,hero.pos)
        if npc.seen:
            spotters+=1
            if guard:officer_sees_player=true
    if spotters:
        # A villager needs longer to recognize the thief. Crowds report the
        # same sighting together so crossing a busy street remains possible.
        var witnesses:=1.+minf(.48,.16*(spotters-1))
        var rate:=1.08 if officer_sees_player else .37
        var stealth:=.52 if sneak and not hero.airborne() else 1.
        heat=minf(1.,heat+dt*rate*stealth*witnesses)
        notoriety=minf(100.,notoriety+dt*(8. if officer_sees_player else 5.)*stealth*witnesses)
        if heat>=1:alarm(3.6+rank()*.7)
    else:
        heat=maxf(0.,heat-dt*1.1)
    if rank()>=3 and reinforcements<1:reinforcement(Vector2(0,-15.8))
    if rank()>=5 and reinforcements<2:reinforcement(Vector2(-town.market_side*11.6,5.8))
    for npc in folks:
        tick_npc(npc,dt)
    if stolen and not hero.airborne() and hero.pos.distance_to(town.dock)<1.3 and status=="":
        status="Escaped!"
        sound(785,1175)

func reinforcement(at:Vector2):
    reinforcements+=1
    var guard:=spawn("guard",at,0,[Vector2.ZERO,Vector2(0,5),at],"white_uniform_officer" if reinforcements==2 else "guard")
    guard.alert=7
    guard.last_known=chase_point

func tick_npc(npc:Actor,dt:float):
    npc.alert=maxf(0,npc.alert-dt)
    var hunting:=npc.alert>0
    var dest:Vector2=npc.last_known if hunting else npc.route[npc.index]
    var step:=Vector2.ZERO
    if hunting and hero.lift<.97 and npc.pos.distance_to(hero.pos)<.65 and not hidden_in_bush and town.visible_line(npc.pos,hero.pos):
        status="Caught"
        sound(240,142)
        return
    if npc.wait>0:
        npc.wait-=dt
    elif npc.pos.distance_to(dest)<.19:
        if not hunting:
            npc.index=(npc.index+1)%npc.route.size()
            npc.repath=0.
            npc.wait=1.85 if npc.kind=="villager" else 1.1
        else:npc.rotation.y+=dt*1.65
    else:
        var speed:=2.2+.36*rank() if hunting else (1.21 if npc.kind=="guard" else .91)
        npc.repath-=dt
        if npc.repath<=0. or npc.next_aim.distance_to(npc.pos)<.09:
            npc.next_aim=town.waypoint(npc.pos,dest)
            npc.repath=.16 if hunting else .48
        step=(npc.next_aim-npc.pos).limit_length(speed*dt)
    var next:=town.slide(npc.pos,step)
    npc.move_actor(next,dt,false,town.island.beach_height(next))

func update_bushes(dt:float,moving:bool):
    hidden_in_bush=false
    rustle_time+=dt
    for i in town.cover.size():
        var center:=town.cover[i]
        var bush:=town.bushes[i]
        var d:=hero.pos.distance_to(center)
        var target:=Vector3(center.x,0,center.y)
        if d<.98:
            hidden_in_bush=sneak and not hero.airborne()
            if moving and hero.lift<.8:
                var strength:=.075*(1.-smoothstep(.55,.98,d))
                target+=Vector3(sin(rustle_time*26.),0,cos(rustle_time*21.))*strength
        if bush.position!=target:
            bush.position=bush.position.lerp(target,1.-exp(-dt*24.))
            if bush.position.distance_squared_to(target)<.0000001:bush.position=target

func update_camera():
    var back:=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
    var pivot:=hero.position+Vector3.UP*minf(1.33,.55+distance*.174)
    pivot.y-=hero.lift*.63
    cam.position=pivot+back*distance
    cam.position.y=maxf(.32,cam.position.y)
    town.island.track(hero.position)
    cam.look_at(pivot)
    # Cut away only buildings between the lens and the goblin.
    for pair in town.buildings:
        var rect:Rect2=pair[1].grow(.22)
        var show_house:=true
        for i in range(1,13):
            var p:=pivot.lerp(cam.position,i/12.)
            if rect.has_point(Vector2(p.x,p.z)):show_house=false
        pair[0].visible=show_house
