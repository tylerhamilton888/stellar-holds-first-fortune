extends RefCounted

const Hall=preload("res://scripts/hall_of_the_still.gd")
const Rooms=preload("res://settlement/rooms.gd")
const ART=preload("res://assets/kin_halls/heirlooms.png")
const STONE=preload("res://assets/kin_halls/vault.png")
const WORKINGS=preload("res://assets/kin_halls/still_workings.png")
const MODEL=Vector2(618,492)
const DOOR=Vector2(721,321)
const CASTING=Vector2(480,397)
const TABLET=Vector2(443,493)
const LOOM=Vector2(661,529)
const FEAST=Vector2(313,473)
const CROPS={
 "family_table":Rect2(47,360,758,297),
 "family_loom":Rect2(931,348,436,316),
 "survey_model":Rect2(119,683,477,337),
 "still_casting":Rect2(52,2,1248,866),
 "still_tablet":Rect2(1318,267,416,579)
}

# The relief model is a town fixture. Never install it over a custom room,
# a moved stair, a chest, or a player's furniture in an older fortune.
static func survey(s,area:String)->bool:
 if not HoldFrontier103.active(s) or area!=HoldFrontier103.room(s,"survey",1):return false
 if HoldBuildingPlans.template(area)!="room:records_loft":return false
 if HoldBuildingPlans.stair_position(area).x>395:return false
 var fixed_books=0
 for f in s.surface.decor:
  if f.area!=area:continue
  if not f.get("fixed",false) or int(f.get("z",0))!=0:return false
  var p=Vector2(f.x,f.y)
  if f.kind=="bookcase" and p in [Vector2(391,332),Vector2(450,332)]:fixed_books+=1
  if HoldFurnishings.footprint(f.kind,p).intersects(Rect2(558,437,120,96)):return false
 return fixed_books==2 and not s.surface.chests.values().any(func(c):return c.area==area)

static func fixture(w,kind:String,p:Vector2):
 return w.furn(kind,p.x,p.y)

static func memorial_objects(w)->Array:
 return [fixture(w,"family_table",FEAST),fixture(w,"family_loom",LOOM),
  w.furn("archive_desk",590,390),w.furn("lamp",638,383),w.furn("lamp",225,337),
  w.furn("lamp",225,538),w.furn("lamp",741,548)]

static func draw_prop(g,kind:String,r:Rect2,tint:Color):
 var atlas=WORKINGS if kind.begins_with("still_") else ART
 var region:Rect2=CROPS[kind]
 if atlas==WORKINGS:
  # Coordinates are in the original painting. The game imports this sheet at prop resolution.
  var import_scale:Vector2=WORKINGS.get_size()/Vector2(1774,887)
  region=Rect2(region.position*import_scale,region.size*import_scale)
 g.draw_texture_rect_region(atlas,r,region,tint)
 if kind=="survey_model":
  # The model maker sets a pin in each completed public work.
  for pair in [["forge",Vector2(.54,.38)],["storehouse",Vector2(.79,.51)]]:
   if not HoldLedger137.complete(g.state,pair[0]):continue
   var foot=r.position+r.size*pair[1]
   g.draw_line(foot,foot+Vector2(0,-9),Color("392b1f",tint.a),2)
   g.draw_circle(foot+Vector2(0,-9),2.5,Color("ffce62",tint.a))
 if kind=="still_casting":
  var lid=Hall.blink(g.clock)
  if lid>0:
   var scale:Vector2=r.size/CROPS[kind].size
   for eye in [Vector2(630,344),Vector2(713,344)]:
    var top_left:Vector2=r.position+(eye-Vector2(10,5)-CROPS[kind].position)*scale
    g.draw_rect(Rect2(top_left,Vector2(20,10*lid)*scale),Color("160f0d",tint.a))

static func model_note(s)->String:
 var forge="A brass pin marks the relit forge." if HoldLedger137.complete(s,"forge") else "The socket over the cold forge is empty."
 var store="A brass pin marks the storehouse." if HoldLedger137.complete(s,"storehouse") else "The storehouse has no pin yet."
 return "A river of blue enamel runs beneath the little stone bridge. "+forge+" "+store

static func memorial_floor(w):
 var g=w.g
 # The three bays contain three fires apiece. Their light reaches the first course.
 g.draw_texture_rect_region(ART,Rect2(185,198,489,109),Rect2(37,5,1463,328))
 for x in [264,426,588]:
  Rooms.light(g,Vector2(x,309),Vector2(196,102),Color(1,.67,.31,.47))
 if Hall.admitted(g.state):
  g.draw_texture_rect_region(STONE,Rect2(681,199,80,108),Rect2(789,582,398,538))
 else:
  Rooms.mounted(g,"map",Vector2(719,240),68,49)
 HoldRoomLayout.rug(w,Rect2(223,390,184,108),Color("913427"))
 HoldRoomLayout.rug(w,Rect2(584,443,151,107),Color("913427"))
 # Brass roots lead from the feasting place and loom to the central hearth.
 for side in [-1,1]:
  var points=PackedVector2Array([Vector2(430,308),Vector2(430,345),Vector2(462,377),Vector2(462,408),
   Vector2(462+side*22,430),Vector2(462+side*48,430),Vector2(462+side*91,473)])
  g.draw_polyline(points,Color("614127"),5,true)
  g.draw_polyline(points,Color("c99852"),2,true)
  var end=points[6]
  g.draw_line(end,end+Vector2(side*27,0),Color("c99852"),2,true)
 for p in [FEAST,LOOM]:Rooms.light(g,p-Vector2(0,3),Vector2(164,37),Color(.08,.05,.035,.7))

static func survey_wall(g):
 g.draw_texture_rect_region(ART,Rect2(359,271,123,62),Rect2(752,676,719,345))
 g.draw_texture_rect_region(STONE,Rect2(561,237,130,83),Rect2(35,689,663,422))
 Rooms.light(g,Vector2(615,348),Vector2(182,142),Color(.86,.91,1,.34))
 Rooms.light(g,MODEL-Vector2(0,9),Vector2(136,48),Color(.06,.05,.03,.73))

static func still_floor(g,r:Rect2):
 g.draw_rect(Rect2(r.position-Vector2(8,62),r.size+Vector2(16,79)),Color("090e1a98"))
 for p in [CASTING,TABLET]:
  Rooms.light(g,p,Vector2(85,26),Color(.03,.03,.035,.82))
 var beam=PackedVector2Array([Vector2(411,566),Vector2(432,566),Vector2(490,354),Vector2(481,354)])
 g.draw_colored_polygon(beam,Color(1,.72,.41,.095))
