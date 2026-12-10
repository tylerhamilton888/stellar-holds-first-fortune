class_name HoldRoomLayout
extends RefCounted
# Architectural dimensions, clear floor, door and furnishings share one plan.
# The forge is a proper hall; apartments retain their compact established plan.
static func floor_rect(area:String)->Rect2:return HoldBuildingPlans.geometry(area).floor
static func bounds(area:String)->Rect2:return HoldBuildingPlans.geometry(area).bounds
static func size(area:String)->Vector2:return HoldBuildingPlans.geometry(area).size
static func exit_point(area:String)->Vector2:return HoldBuildingPlans.geometry(area).exit
static func camera(area:String,p:Vector2,welcome:bool=false)->Vector2:
 var plan=HoldBuildingPlans.geometry(area);var r=plan.floor;var max_y=r.end.y-375
 if area=="room:still":return Vector2(0,151)
 if area=="room:clan_archive":return Vector2(0,76+82*smoothstep(365,545,p.y))
 if plan.template=="room:throne":return (p-Vector2(480,280)).clamp(Vector2(170,100),Vector2(maxf(170,plan.size.x-960),maxf(705,plan.size.y-475)))
 if HoldBuildingPlans.has_stairs(area) and r.size.y<=385 and r.size.x<=800:
  # Keep the room and both approaches in shot. Only a short follow is needed here.
  var center=r.get_center()
  var vertical=center.y-280.+clampf((p.y-center.y)*.12,-16.,16.)
  # Reserve the hotbar band for the entire doorway as the player approaches it.
  var doorway_view=plan.exit.y+40.-432.
  vertical=lerpf(vertical,maxf(vertical,doorway_view),smoothstep(0.,75.,p.y-center.y))
  if welcome:
   var north_view=r.position.y-184.
   vertical=lerpf(vertical,minf(vertical,north_view),smoothstep(12.,66.,center.y-p.y))
  var horizontal=clampf(p.x-480.,0.,maxf(0,plan.size.x-960.))
  if HoldBuildingPlans.owned_room(area):
   var b=HoldArchitecture.current().record(HoldBuildingPlans.room_parts(area)[0])
   var anchors=b.get("grade_anchors",[])
   if not b.has("stair") and anchors.size()==2:
    # Different-sized rooms put the same physical wall at different local x positions.
    horizontal+=HoldBuildingPlans.stair_position(area).x-minf(anchors[0][0],anchors[1][0])
  return Vector2(horizontal,vertical)
 # Leave the north wall and tall furnishings below the 112px HUD band.
 # Follow the player through large rooms instead of cropping their northern bays.
 var top=65.0
 var target=p-Vector2(480,350 if welcome else 280)
 # Welcoming rooms keep the cast in view at their authored starting position.
 # Other rooms retain the established arrival framing of the complete exit.
 var approach=120.0 if welcome else 220.0
 var distance=95.0 if welcome else 110.0
 target.y=maxf(target.y,lerpf(top,max_y,clampf((p.y-(r.end.y-approach))/distance,0,1)))
 return target.clamp(Vector2(0,top),Vector2(maxf(0,plan.size.x-960),max_y))
static func objects(w,area:String)->Array:
 if area=="room:home":
  if HoldFirstVisit99.lodge_intro(w.g.state):return []
  return [w.furn("bookcase",245,325),w.furn("bookcase",735,335),w.furn("chair",399,420),w.furn("chair",529,420),w.furn("tea_table",464,440),w.furn("chair",650,366),w.furn("bookcase",625,530),w.furn("lamp",690,505)]
 if area=="room:tavern":return [w.furn("counter",735,450),w.furn("bookcase",560,330),w.furn("bookcase",635,330),w.furn("chair",317,540),w.furn("chair",487,540),w.furn("chair",657,540),w.furn("tea_table",270,410),w.furn("chair",222,425),w.furn("chair",318,425),w.furn("lamp",765,335)]
 if area=="room:market":return [w.furn("counter",515,390),w.furn("bookcase",365,335),w.furn("bookcase",645,335),w.furn("worktable",285,510),w.furn("tea_table",700,530),w.furn("chair",747,550),w.furn("lamp",225,570)]
 if area=="room:research":return [w.furn("orrery",350,490),w.furn("bookcase",420,345),w.furn("bookcase",495,345),w.furn("bookcase",735,345),w.furn("desk",690,540),w.furn("lamp",735,510)]
 if area=="room:commission":return [w.furn("bookcase",420,345),w.furn("bookcase",735,345),w.furn("tea_table",310,520),w.furn("chair",263,540),w.furn("chair",357,540),w.furn("lamp",735,510),w.furn("bookcase",735,575)]
 if area!="room:forge":return []
 return [w.furn("barrel",250,470),w.furn("barrel",430,470),w.furn("crate",245,590),w.furn("crate",310,590),w.furn("training_rack",1070,620),w.furn("training_rack",1010,835),w.furn("hearth",1010,355),w.furn("worktable",970,550),w.furn("worktable",970,755),w.furn("worktable",680,755),w.furn("chest",1080,485),w.furn("chest",1080,735),w.furn("lamp",1140,320),w.furn("lamp",1140,850),w.furn("bookcase",780,335)]
static func obstacles(area:String)->Array:
 if area=="room:throne":return HoldRoyalStage.obstacles()
 if area!="room:forge":return []
 return [HoldFurnishings.footprint("stone_pillar",Vector2(800,578)),HoldFurnishings.footprint("stone_pillar",Vector2(800,823))]

static func rug(w,r:Rect2,tint:Color):
 var index=3 if tint.r>tint.g else 2
 w.g.draw_texture_rect_region(HoldMasonryArt.SURFACES,r,HoldMasonryArt.surface_region(index))
static func dressing(w,area:String):
 preload("res://settlement/rooms.gd").furnish_floor(w,area)
