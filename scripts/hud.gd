extends Control

const INK:=Color("19212af5")
const DARK:=Color("101720")
const RIM:=Color("af8853")
const GOLD:=Color("ffcf68")
const IVORY:=Color("fff4d6")
const MINT:=Color("afe881")
const RED:=Color("ff7357")
const APPLE=preload("res://ui/menu/apple.tres")
const BOAT=preload("res://ui/menu/boat.tres")
const EYE=preload("res://ui/menu/eye.tres")
const SHIELD=preload("res://ui/menu/shield.tres")
const BUSH=preload("res://ui/menu/bush.tres")
const BOOT=preload("res://ui/menu/boot.tres")
const PLAY=preload("res://ui/menu/play.tres")
const RESTART=preload("res://ui/menu/restart.tres")
const MAP=preload("res://ui/menu/map.tres")
const HERO=preload("res://ui/portraits/goblin.tres")
const STARTLED=preload("res://ui/portraits/goblin_caught.tres")
var game
var font:=FontVariation.new()
var game_title:=" ".join(str(ProjectSettings.get_setting("application/config/name")).to_upper().split(""))

func _ready():
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    font.base_font=ThemeDB.fallback_font
    font.variation_embolden=.6

func label(p:Vector2,s:String,px:int,tint:Color,center:=false):
    if center:p.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
    draw_string(font,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func box(rect:Rect2,fill:Color,edge:Color,r:=9,w:=1):
    var style:=StyleBoxFlat.new()
    style.bg_color=fill
    style.border_color=edge
    style.set_border_width_all(w)
    style.set_corner_radius_all(r)
    draw_style_box(style,rect)

func diamond(c:Vector2,r:float,tint:Color):
    draw_colored_polygon([c+Vector2.UP*r,c+Vector2.RIGHT*r,c+Vector2.DOWN*r,c+Vector2.LEFT*r],tint)

func banner(rect:Rect2):
    box(Rect2(rect.position+Vector2(-2,0),rect.size+Vector2(4,4)),Color("10121b91"),Color.TRANSPARENT,14)
    box(rect,INK,RIM,12,2)

func icon(texture:Texture2D,center:Vector2,diameter:float):
    var extent:=Vector2.ONE*diameter
    draw_texture_rect(texture,Rect2((center-extent*.5).round(),extent),false)

func illustrated_label(center:Vector2,texture:Texture2D,caption:String,px:int,tint:Color):
    var diameter:=px+10
    var width:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    var left:=center.x-(width+diameter+10)*.5
    icon(texture,Vector2(left+diameter*.5,center.y),diameter)
    label(Vector2(left+diameter+10,center.y+px*.36),caption,px,tint)

func key_hint(p:Vector2,key:String,action:String,w:float):
    box(Rect2(p,Vector2(w,26)),Color("37404a"),Color("918978"),5)
    label(p+Vector2(w/2,18),key,13,IVORY,true)
    label(p+Vector2(w+9,19),action,15,IVORY)

func screen(point:Vector2,y:float) -> Vector2:
    return game.cam.unproject_position(Vector3(point.x,y,point.y))

func _draw():
    if not game or not game.town:return
    var ui_scale:=clampf(size.y/835.,1.,1.72)
    draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ui_scale)
    var view:=size/ui_scale
    var mid:=view*.5
    var target:Vector2=game.town.dock if game.stolen else game.town.target
    var behind:bool=game.cam.is_position_behind(Vector3(target.x,1.5,target.y))
    var loc:=screen(target,1.65 if game.stolen else 2.96)/ui_scale
    if behind:
        var rel:Vector2=(target-game.hero.pos).rotated(game.yaw)
        loc=Vector2(45 if rel.x<0 else view.x-45,mid.y)
    loc=loc.clamp(Vector2(42,147),view-Vector2(42,114))
    loc.y+=sin(Time.get_ticks_msec()*.003)*3
    diamond(loc,23,DARK)
    diamond(loc,20,GOLD)
    diamond(loc,15,INK)
    if game.stolen:
        var arrow:Vector2=(target-game.hero.pos).rotated(game.yaw).normalized()
        var tip:=loc+arrow*8
        draw_line(loc-arrow*7,tip,MINT,3,true)
        draw_polyline([loc+arrow.orthogonal()*6,tip,loc-arrow.orthogonal()*6],MINT,3,true)
    else:
        diamond(loc,8,GOLD)
        diamond(loc,3,IVORY)
    draw_colored_polygon([loc+Vector2(-6,26),loc+Vector2(6,26),loc+Vector2(0,33)],GOLD)
    for npc in game.folks:
        if game.cam.is_position_behind(npc.position):continue
        if not game.town.visible_line(game.hero.pos,npc.pos):continue
        var p:=screen(npc.pos,2.15)/ui_scale
        if npc.seen or npc.alert>0:
            draw_circle(p,16,DARK)
            label(p+Vector2(0,8),"!" if npc.alert>0 else "?",22,RED if npc.alert>0 else GOLD,true)
        elif npc.kind=="guard":
            icon(SHIELD,p,27)
    banner(Rect2(31,27,308,78))
    icon(BOAT if game.stolen else APPLE,Vector2(73,65),62)
    label(Vector2(115,57),"T H E   A P P L E   H E I S T",13,GOLD)
    label(Vector2(115,86),"Back to the dock" if game.stolen else "Steal the apples",23,IVORY)
    var right:=view.x-271
    var tint:=RED if game.heat>=.98 else GOLD
    banner(Rect2(right,27,240,78))
    icon(EYE,Vector2(right+35,54),43)
    label(Vector2(right+63,61),"Notoriety",19,IVORY)
    label(Vector2(right+202,61),str(game.rank())+"/5",17,tint,true)
    for i in 5:
        var p:=Vector2(right+21+i*41,76)
        box(Rect2(p,Vector2(36,11)),Color("343942"),Color("72624c"),3)
        var f:=clampf(game.notoriety/20.-i,0,1)
        if f>0:box(Rect2(p,Vector2(36*f,11)),RED if i>=2 else GOLD,Color.TRANSPARENT,3,0)
    var msg:=""
    var color:=GOLD
    if game.hidden_in_bush:
        msg="Hidden"
        color=MINT
    elif game.near and not game.stolen:msg="[E]   Steal apples"
    elif game.heat>0:
        msg="Spotted!" if game.heat>=.98 else "Being watched"
        color=RED
    elif game.sneak and not game.hero.airborne():
        msg="Crouching"
        color=MINT
    elif game.stolen:msg="Return to the dock"
    var compact:=view.x<1130
    var row_y:=view.y-(101 if compact else 67)
    if msg!="" and game.status=="":
        var top:=row_y-71 if game.show_controls else view.y-75
        box(Rect2(mid.x-139,top,278,40),INK,color,18)
        var badge:=EYE
        if game.hidden_in_bush:badge=BUSH
        elif game.near and not game.stolen:badge=APPLE
        elif game.heat<=0.:badge=BOOT if game.sneak and not game.hero.airborne() else BOAT
        illustrated_label(Vector2(mid.x,top+20),badge,msg,18,color)
    if game.show_controls:
        var hints:=[["WASD","Move",59],["Shift","Run",46],["Ctrl","Crouch",42],["Space","Jump",55],["Drag","Look",44],["E","Steal",27],["Tab","Pause",41],["Q","Hide",27]]
        var width:=515 if compact else 930
        var left:=mid.x-width*.5
        banner(Rect2(left,row_y-13,width,87 if compact else 52))
        var x:=left+18
        for i in hints.size():
            if compact and i==4:
                x=left+18
                row_y+=35
            var k:Array=hints[i]
            key_hint(Vector2(x,row_y),k[0],k[1],k[2])
            x+=k[2]+font.get_string_size(k[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+(29 if compact else 28)
    if game.status!="":
        draw_rect(Rect2(Vector2.ZERO,view),Color("09112199"))
        banner(Rect2(mid-Vector2(285,154),Vector2(570,324)))
        var crest:=mid-Vector2(0,150)
        draw_circle(crest,64,DARK,true,-1,true)
        draw_circle(crest,61,GOLD,true,-1,true)
        draw_circle(crest,58,Color("354149"),true,-1,true)
        icon(STARTLED if game.status=="Caught" else HERO,crest,116)
        label(mid+Vector2(0,-64),game_title,14,GOLD,true)
        label(mid+Vector2(0,-14),game.status,41,IVORY,true)
        var body:="Ctrl toggles crouch. Hide in bushes to avoid the guards."
        if game.status=="Escaped!":body="You got away with the apples.  Notoriety %d/5" % game.rank()
        elif game.status=="Caught":body="Break sight behind a cottage or sneak into a bush."
        label(mid+Vector2(0,20),body,17,IVORY,true)
        label(mid+Vector2(0,46),"Scroll to zoom   •   Drag or use left and right arrows to look",16,IVORY,true)
        var action:="Resume" if game.status=="Paused" else ("Try again" if game.status=="Caught" else "Next town")
        var symbol:=PLAY if game.status=="Paused" else (RESTART if game.status=="Caught" else MAP)
        illustrated_label(mid+Vector2(0,91),symbol,("[Tab]  " if game.status=="Paused" else "[Space]  ")+action,22,GOLD)
        label(mid+Vector2(0,143),"[R]  Restart      [N]  New island      [Q]  Controls",16,IVORY,true)

    var fps:=Engine.get_frames_per_second()
    box(Rect2(view-Vector2(102,53),Vector2(86,32)),INK,RIM,8)
    label(view-Vector2(59,31),"%d FPS"%fps,15,MINT if fps>=30 else GOLD,true)
