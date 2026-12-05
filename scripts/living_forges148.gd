class_name HoldLivingForges148
extends RefCounted
# Templates affect new buildings only. Saved instance rooms and furniture own their geometry.
static func contents(w,source:String)->Array:
 var communal=source=="room:communal148"
 var specs=preload("res://scripts/communal_forge_layout.gd").data.furnishings if communal else [
  ["hearth",350,365],["anvil",500,405],["worktable",610,500],
  ["chest",700,365],["training_rack",230,560],["barrel",360,450],
  ["crate",230,450],["lamp",200,310],["lamp",760,310]]
 var out=[]
 for spec in specs:out.append(w.furn(spec[0],spec[1],spec[2]))
 return out

static func workshop(g)->bool:
 if g==null or g.surface==null:return false
 return HoldBuildingPlans.template(g.surface.area) in ["room:forge","room:workshop148","room:communal148"]

static func furniture(g)->Array:
 var out=[]
 for o in g.surface.world.room_objects(g.surface.area):
  if o.kind=="furnishing":out.append({"kind":o.furnishing,"p":o.p})
 for d in g.state.surface.decor:
  if g.surface.house.local(d):out.append({"kind":d.kind,"p":Vector2(d.x,d.y)})
 return out

static func points(g)->Array:
 if not workshop(g) or HoldForge147.active(g):return []
 var owned=HoldBuildingPlans.owned_room(g.surface.area)
 if owned and not g.hearth.own_home():return []
 var out=[];var things=furniture(g)
 for f in things:
  var station={"hearth":"smelt","anvil":"tools","worktable":"craft","pressure_manifold":"industry"}.get(f.kind,"")
  if station=="":continue
  if owned and station!="industry":
   var paired=false
   for other in things:
    if ((f.kind=="hearth" and other.kind in ["anvil","worktable"]) or (f.kind in ["anvil","worktable"] and other.kind=="hearth")) and f.p.distance_to(other.p)<=300:paired=true;break
   if not paired:continue
  out.append(g.surface.spot(f.p.x,f.p.y+38,{"smelt":"Furnace · smelt ore","tools":"Anvil · tools and equipment","craft":"Workbench · fittings and parts","industry":"Industry · production"}[station],"living148:"+station))
  if station=="craft" and g.state.tech.has("automation"):
   out.append(g.surface.spot(f.p.x+48,f.p.y+38,"Industry plans · production","living148:industry"))
 return out

static func use(g,id:String):
 # A stale prompt cannot operate a workshop from elsewhere.
 for p in points(g):
  if p.action==id and g.player.distance_to(p.p)<110 and g.surface.clear_interaction(g.player,p.p):
   g.forge_tab={"smelt":0,"craft":1,"tools":2,"industry":3}[id.trim_prefix("living148:")]
   g.open_panel("forge");return

static func stock(g,p:Vector2,kind:String):
 if not workshop(g):return
 if kind=="crate":
  var item="coal" if p.x<290 else "iron_ore"
  HoldItemArt.draw(g,Rect2(p+Vector2(-14,-40),Vector2(28,22)),HoldItemArt.item_index(item),HoldItemArt.tint(item))
 if kind=="worktable":
  HoldItemArt.draw(g,Rect2(p+Vector2(-24,-35),Vector2(22,16)),HoldItemArt.item_index("iron"))
  HoldItemArt.draw(g,Rect2(p+Vector2(4,-34),Vector2(20,16)),HoldItemArt.item_index("parts"))
  if g.state.tech.has("automation"):
   HoldItemArt.draw(g,Rect2(p+Vector2(30,-36),Vector2(18,18)),HoldItemArt.item_index("copper"))

const BELLOWS_POSES = preload("res://assets/stonebridge_assembly/borin-bellows.png")
const STROKE_SECONDS = 1.6
# Painted palm centers relative to the raised grip. Boots share an atlas pivot.
const GRIP_TRAVEL = [Vector2.ZERO, Vector2(-5, 13), Vector2(-4, 6)]

static func bellows_pose(g) -> int:
 if not HoldForge147.first_firing(g):return 0
 if g.opening_scene.step > 0 or g.opening_scene.age >= 2 * STROKE_SECONDS:return 3
 var phase = fposmod(g.opening_scene.age, STROKE_SECONDS)
 if phase < .4:return 0
 if phase < .96:return 1
 return 2

static func bellows_grip(p:Vector2, pose:int) -> Vector2:
 return p + HoldForge147.Layout.data.bellows_grip + GRIP_TRAVEL[pose if pose < 3 else 2]

static func draw_bellows_smith(g, station:Vector2):
 var pose = bellows_pose(g)
 var foot:Vector2 = station + HoldForge147.Layout.data.bellows_smith
 var size = Vector2(156,164)
 var scale_factor = .376
 var region = Rect2(Vector2(size.x * pose, 0), size)
 var rect = Rect2(foot - Vector2(64,155)*scale_factor, size*scale_factor)
 g.draw_texture_rect_region(BELLOWS_POSES, rect, region)
 if pose == 3:
  var palms = foot + Vector2(16,-35)
  g.draw_texture_rect(HoldAmbientProps.glow_texture(),Rect2(palms-Vector2(19,12),Vector2(38,24)),false,Color(1,.83,.56,.85))

const BELLOWS = preload("res://assets/stonebridge_assembly/forge-bellows.png")

static func bellows(g,p:Vector2):
 var pose=bellows_pose(g) if HoldForge147.first_firing(g) else 2
 var grip=bellows_grip(p,pose)
 # Register the painted grip to the palms. The pivot, nozzle and base rail
 # share their vertices in every pose, including when the smith steps away.
 var size=Vector2(78,40)
 var origin=p+Vector2(-29,-40)
 var travel=grip-(origin+size*Vector2(.055,.58))
 var columns=[0.0,.18,.79,1.0]
 var rows=[0.0,.58,.92,1.0]
 for x in range(columns.size()-1):
  for y in range(rows.size()-1):
   var uv=PackedVector2Array([Vector2(columns[x],rows[y]),Vector2(columns[x+1],rows[y]),Vector2(columns[x+1],rows[y+1]),Vector2(columns[x],rows[y+1])])
   var points=PackedVector2Array()
   for corner in uv:
    var weight=(1.0-smoothstep(.18,.79,corner.x))*(1.0-smoothstep(.58,.92,corner.y))
    points.append(origin+corner*size+travel*weight)
   g.draw_polygon(points,PackedColorArray([Color("e4d2b9")]),uv,BELLOWS)

static func air_blast(g)->float:
 if not HoldForge147.first_firing(g) or g.opening_scene.step>0 or g.opening_scene.age>=2*STROKE_SECONDS:return 0.0
 var phase=fposmod(g.opening_scene.age,STROKE_SECONDS)
 return smoothstep(.40,.54,phase)*(1.0-smoothstep(.59,1.22,phase))

static func sound_context(g)->String:
 if not workshop(g):return g.room_id if g.surface.room() else g.zone
 if g.state.opening<2:return "forge_cold"
 return "forge" if g.surface.area=="room:forge" or HoldForge147.active(g) or not g.state.queue.is_empty() else "forge_cold"
