class_name HoldForge147
extends RefCounted
# Stonebridge's public forge keeps its existing saved room, furnishings and stores.
# These additions are town fixtures; they never create inventory or replace a save.
const FORGE=preload("res://assets/forge147/cold-forge.png")
const FORGE_CROP=Rect2(170,115,1194,810)
const FORGE_SIZE=Vector2(174,118)
const Layout=preload("res://scripts/communal_forge_layout.gd")
static var BORIN:Vector2=Layout.data.borin
static var BORIN_TALK:Vector2=Layout.data.talk
const COMPONENTS=["shaped_haft","forged_pickhead","tool_fittings"]
const SMELTING=["iron","copper","iron_slag","copper_slag","scrap_iron","shell_iron"]
const DECOR=[
 ["barrel",Vector2(250,470),""],["barrel",Vector2(250,525),""],
 ["crate",Vector2(260,615),"coal"],["crate",Vector2(315,615),"iron_ore"],
 ["training_rack",Vector2(875,370),""],["crate",Vector2(870,445),"parts"],
 ["barrel",Vector2(1110,420),""],
 ["crate",Vector2(1105,590),"iron"],["barrel",Vector2(1105,645),""],
 ["crate",Vector2(900,840),"parts"],["training_rack",Vector2(1080,835),""]]
static func active(g)->bool:
 return g!=null and g.surface!=null and HoldFrontier103.active(g.state) and g.surface.area==HoldFrontier103.room(g.state,"forge")
static func occupied(g)->Array:
 var solids=[]
 for d in g.state.surface.decor:
  if d.area==g.surface.area and int(d.get("z",0))==0:solids.append(HoldFurnishings.footprint(d.kind,Vector2(d.x,d.y)))
 for c in g.state.surface.chests.values():
  if c.area==g.surface.area and int(c.get("z",0))==0:solids.append(HoldFurnishings.footprint("chest",Vector2(c.x,c.y)))
 return solids
static func forge_base(p:Vector2)->Rect2:return Rect2(p+Layout.data.furnace_base.position,Layout.data.furnace_base.size)
static func forge_position(g)->Vector2:
 var solids=occupied(g)
 var candidates=[Layout.data.furnace] if HoldBuildingPlans.template(g.surface.area)=="room:communal148" else [Vector2(480,465),Vector2(380,510),Vector2(520,610)]
 for p in candidates:
  var r=forge_base(p).grow(8);var free=true
  for other in solids:
   if r.intersects(other):free=false;break
  if free:return p
 return Vector2.INF
static func props(g)->Array:
 if not active(g):return []
 var props=[];var solids=occupied(g);var forge=forge_position(g)
 if forge!=Vector2.INF:
  props.append({"kind":"forge147_furnace","p":forge});solids.append(forge_base(forge))
  var bellows=forge+Layout.data.bellows;var base=bellows_base(bellows)
  if not solids.any(func(r):return r.grow(8).intersects(base)):
   props.append({"kind":"forge148_bellows","p":bellows});solids.append(base)
 var exit=HoldRoomLayout.exit_point(g.surface.area)
 var dressing=DECOR if HoldBuildingPlans.template(g.surface.area)!="room:communal148" else [["crate",Vector2(870,HoldRoomLayout.floor_rect(g.surface.area).end.y-60),"iron"],["barrel",Vector2(240,565),""]]
 for spec in dressing:
  var p:Vector2=spec[1];var rect=HoldFurnishings.footprint(spec[0],p);var free=not rect.grow(32).has_point(exit) and HoldRoomLayout.floor_rect(g.surface.area).encloses(rect)
  for other in solids:
   if rect.grow(8).intersects(other):free=false;break
  if not free:continue
  var o=g.surface.world.furn(spec[0],p.x,p.y)
  if spec[2]!="":o["forge_stock"]=spec[2]
  props.append(o);solids.append(rect)
 return props
static func bellows_base(p:Vector2)->Rect2:
 return Rect2(p+Layout.data.bellows_base.position,Layout.data.bellows_base.size)
static func obstacles(g)->Array:
 var result=[]
 for o in props(g):
  var r=forge_base(o.p) if o.kind=="forge147_furnace" else bellows_base(o.p) if o.kind=="forge148_bellows" else HoldFurnishings.footprint(o.furnishing,o.p)
  if r.has_area():result.append(r)
 return result
static func anvil_position(g)->Vector2:
 for d in g.state.surface.decor:
  if d.area==g.surface.area and d.kind=="anvil" and int(d.get("z",0))==0:return Vector2(d.x,d.y)
 return Vector2.INF
static func has_anvil(g)->bool:return anvil_position(g)!=Vector2.INF
static func points(g)->Array:
 if not active(g):return []
 var out=[];var p=forge_position(g)
 if p!=Vector2.INF:
  p+=Layout.data.furnace_access
  var name="Smelt ore" if g.state.opening>=2 else "Inspect the cold hearth"
  if g.state.opening<2 and HoldLedger137.data(g.state).inspected:name="Relight the hearth" if HoldLedger137.ready(g.state,"forge") else "Review the forge’s coal"
  out.append(g.surface.spot(p.x,p.y,name,"forge147:smelt"))
 var anvil=anvil_position(g)
 if anvil!=Vector2.INF:
  anvil+=Layout.data.anvil_access
  out.append(g.surface.spot(anvil.x,anvil.y,"Anvil · tools and equipment","forge147:anvil"))
  out.append(g.surface.spot(BORIN_TALK.x,BORIN_TALK.y,"Borin · smith","talk:borin"))
 for d in g.state.surface.decor:
  if d.area==g.surface.area and d.kind=="worktable":
   out.append(g.surface.spot(d.x,d.y+35,"Metalwork bench · fittings and parts","forge147:bench"))
 return out
# Use the same surface selection (distance, doors and obstructions) for a station's E action and its hint.
static func target(g,nearest:Dictionary)->Dictionary:
 if not active(g) or nearest.is_empty() or g.surface.placing!="" or g.handworks.busy_hands():return {}
 var action=str(nearest.action)
 if not action.begins_with("forge147:") and action!="talk:borin":return {}
 # Preserve material pickup and equipment work while their context is active.
 if not g.handworks.prompt().is_empty() or not g.fieldwork.prompt().is_empty():return {}
 return nearest
static func near(g)->bool:
 if not active(g):return false
 for point in points(g):
  if str(point.action).begins_with("forge147:") and g.player.distance_to(point.p)<110 and g.surface.clear_interaction(g.player,point.p):return true
 return false
static func talking(g)->bool:
 return active(g) and has_anvil(g) and g.player.distance_to(BORIN_TALK)<90 and g.surface.clear_interaction(g.player,BORIN_TALK)
static func first_firing(g)->bool:
 return g.opening_scene is HoldQuestScene181 and g.opening_scene.mode=="forge"
static func draw_furnace(g,p:Vector2):
 var rect=Rect2(p-Vector2(FORGE_SIZE.x/2,FORGE_SIZE.y),FORGE_SIZE)
 g.draw_texture_rect_region(FORGE,rect,FORGE_CROP)
 # The smith keeps his fuel and fire irons against the masonry, inside its footprint.
 HoldRawArt135.draw(g,Rect2(p+Vector2(-67,-20),Vector2(25,19)),"coal",Color(.77,.73,.67))
 for end in [Vector2(38,-16),Vector2(42,-15)]:
  g.draw_line(p+Vector2(59,-2),p+end,Color("332e2a"),2.4,true)
  g.draw_line(p+Vector2(55,-5),p+end,Color("a59a83"),.8,true)
 if g.state.opening<2:return
 # The painted coal bed catches a soft, shifting heat instead of flat flames.
 var heat_level=1.0
 if first_firing(g) and g.opening_scene.step==0:
  heat_level=lerpf(.06,1.0,smoothstep(.40,1.9,g.opening_scene.age))
 var pulse=(.8+.2*sin(g.clock*3.1))*heat_level
 var draft=HoldLivingForges148.air_blast(g)
 pulse=minf(1.0,pulse+.35*draft)
 g.draw_texture_rect(HoldAmbientProps.glow_texture(),Rect2(p+Vector2(-76,-94),Vector2(152,81)),false,Color(1,.82,.52,pulse))
 for i in 3:
  var center=p+Vector2(-30+i*30,-73)
  for layer in 4:
   g.draw_texture_rect(HoldAmbientProps.glow_texture(),Rect2(center-Vector2(25,10),Vector2(50,20)),false,Color(1,.8,.55,pulse))
 # Small ember seams stay inside the painted coal bed; cold saves draw none.
 for i in 17:
  var ember=p+Vector2(-49+fposmod(i*19.7,98),-78+fposmod(i*7.3,12))
  var heat=minf(1.0,(.65+.25*sin(g.clock*2.8+i*1.7))*heat_level+.48*draft)
  g.draw_circle(ember,1.4,Color(.85,.19,.025,heat))
  g.draw_circle(ember+Vector2(0,-.3),.65,Color(1,.63,.13,heat))
static func display_position(g)->Vector2:
 if not active(g) or HoldStory183.stage(g.state)!=2:return Vector2.INF
 for d in g.state.surface.decor:
  if d.area==g.surface.area and int(d.get("z",0))==0 and d.kind=="crate":return Vector2(d.x,d.y)
 for prop in props(g):
  if prop.get("furnishing","")=="crate":return prop.p
 return Vector2.INF
static func draw_display(g,p:Vector2):
 HoldItemArt.draw(g,Rect2(p+Vector2(-24,-81),Vector2(48,54)),0)
 if g.player.distance_to(p)<180 and not is_instance_valid(g.opening_scene):HoldSurface.A.text(g,p+Vector2(-65,-90),"Restored training pick",12,Color("edc98a"))
static func draw_stock(g,o:Dictionary):
 if o.has("forge_stock"):
  HoldItemArt.draw(g,Rect2(o.p+Vector2(-15,-43),Vector2(30,25)),HoldItemArt.item_index(o.forge_stock),HoldItemArt.tint(o.forge_stock))
static func panel(g):
 var s=g.state;var station=str(g.get_meta("forge147_station","all"))
 var header="Tool components" if station=="components" else "Smelting hearth" if station=="smelt" else "Anvil & metalwork" if station in ["anvil","bench"] else "The communal forge"
 if station!="components":g.label(g.panel_body,header,21,Color("edc98a"))
 g.label(g.panel_body,"Shape the haft at the bench and forge the metal parts at the anvil. The market also sells components." if station=="components" else "Use ore and coal here to make ingots." if station=="smelt" else "Shape metal into tools, equipment and useful fittings." if station in ["anvil","bench"] else "Smelt ore at the hearth, then use the anvil or workbenches for tools and fittings.",16)
 if s.opening<2:g.label(g.panel_body,"The hearth is cold. The great book records what is needed to relight it.",16)
 var nav=g.row(g.panel_body)
 g.small_button(nav,"Smelting",func():g.set_meta("forge147_station","smelt");g.refresh_panel())
 g.small_button(nav,"Assemble at the anvil" if station=="components" else "Metalwork",func():g.set_meta("forge147_station","anvil");g.refresh_panel())
 var components_tab=g.small_button(nav,"Tool components",func():g.set_meta("forge147_station","components");g.refresh_panel())
 components_tab.toggle_mode=true;components_tab.button_pressed=station=="components"
 g.small_button(nav,"All workshop recipes",func():g.set_meta("forge147_station","all");g.refresh_panel())
 if s.tech.has("automation"):g.small_button(nav,"Industry",func():g.set_meta("forge147_station","industry");g.refresh_panel())
 if station=="industry":HoldIndustry.panel(g);return
 if not s.queue.is_empty():g.label(g.panel_body,"%d/12 jobs · %s · %.0f sec" % [s.queue.size(),HoldData.RECIPES[s.queue[0].id].name,s.queue[0].left],15)
 if station not in ["smelt","components"]:
  for id in HoldToolCapabilities.COSTS:
   var title="Forge steel pick" if id=="steel" else "Assemble reinforced pick"
   var tool=g.button(g.panel_body,title+" · "+HoldData.cost_text(HoldToolCapabilities.COSTS[id]),func():
    if HoldFrontier103.transact(g,"tool",id):g.save_game();g.notify("Steel pick forged · basalt access." if id=="steel" else "Reinforced pick forged · hold Shift while mining basalt to recover blocks.");g.refresh_panel())
   var reason=HoldToolCapabilities.reason(s,id);tool.disabled=reason!="";tool.tooltip_text=reason
   if reason!="":g.label(g.panel_body,reason,14)
  g.small_button(g.panel_body,"Make or buy the components",func():g.set_meta("forge147_station","components");g.refresh_panel())
  g.label(g.panel_body,"Reinforced picks make stronger contacts. Careful basalt work [Shift+LMB] yields blocks; ordinary strikes still yield stone.",14)
  g.button(g.panel_body,"Forge weapons and armor",func():g.gear_tab="forge";g.open_panel("equipment"))
 var recipe_row=g.row(g.panel_body) if station=="components" else null
 for id in HoldData.RECIPES:
  if station=="components" and id not in COMPONENTS:continue
  if station=="smelt" and id not in SMELTING:continue
  if station in ["anvil","bench"] and id in SMELTING:continue
  var r=HoldData.RECIPES[id]
  var recipe_title=r.name+" · "+HoldData.cost_text(r.cost)
  var parent=g.panel_body
  if recipe_row!=null:
   parent=g.section(recipe_row,"")
   parent.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
   g.label(parent,HoldData.cost_text(r.out)+" · "+("Woodworking" if id=="shaped_haft" else "Smithing"),15)
   g.label(parent,"Requires "+HoldData.cost_text(r.cost),14)
   recipe_title=r.name
  var b=g.button(parent,recipe_title,func():
   if HoldFrontier103.transact(g,"craft",id):g.save_game();g.refresh_panel())
  b.disabled=s.opening<2 or not s.afford(r.cost) or HoldCollections141.recipe_reason(s,id)!="" or s.queue.size()>=12
  if HoldCollections141.recipe_reason(s,id)!="":b.tooltip_text=HoldCollections141.recipe_reason(s,id)
