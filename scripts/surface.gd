class_name HoldSurface
extends RefCounted
const Kin=preload("res://settlement/kin_halls.gd")
# Walkable local scenes share the real game state. No map avatar or second inventory.
const CartBank = preload("res://scripts/claim_cart_bank.gd")
const Headworks = preload("res://scripts/pinewood_headworks.gd")
const A=preload("res://scripts/art.gd")
const BED=preload("res://assets/directional-v47/bed.png")
const PROPS=preload("res://assets/surface-v46/props.png")
const ROYAL=preload("res://assets/surface-v46/audience-room.png")
const INTERIORS=preload("res://assets/surface-v46/interiors.png")
const MEADOW=preload("res://assets/overworld-v26/meadow.png")
const SIZE=Vector2(1880,1080)
const ROOM_SIZE=Vector2(960,720)
const FIR=preload("res://assets/pinewood-v40/silver-fir.png")
const NAMES={"hearthward":"Keldrath · Hearthward · Z 0","crownward":"Keldrath · Crownward · Z +1","forgeward":"Keldrath · Forgeward · Z -1","trail":"The High Trail · Stonebridge","pinewood":"Pinewood","greenfields":"Greenhearth","claim":"Your mountain homestead"}
const TREES = [HoldRoads.Pinewood.FIRST_TREE, Vector2(690, 610), Vector2(930, 370), Vector2(1190, 620), Vector2(1430, 420), Vector2(1630, 690), Vector2(1550, 860)]
var g
var area="hearthward"
var return_area="hearthward"
var selected_chest=""
const FURNITURE_GRID=10.0
const CLAIM_GROUNDS=[Rect2(90,210,1810,750),Rect2(1900,210,1590,1850)]
const FOOT_RADIUS=10.0
var moving_furnishing:Dictionary={}
var placing=""
var direction=Vector2.DOWN
const ARRIVAL_DURATION=.16
var arrival_left=0.0
var arrival_start=Vector2.DOWN
var arrival_look=Vector2.DOWN
var arrival_gait=0.0
var foot=0.0
var cut_clock=0.0
var cut_target=-1
var cut_struck=false
var cut_approach=false
var cut_flash=0.0
var rest_nap=false
var rest_time=0.0
var rest_elapsed=0.0
var rest_approach=Vector2.INF
var rest_bed=Vector2.ZERO
var route_hint=""
var ground_cache={}
var bed_bounds=Rect2i()
var house
var world
var roads
var architecture

func _init(game):
 g=game;house=HoldHearthcraft.new(self);world=HoldWorldZones.new(self);roads=HoldRoads.new(self);architecture=HoldArchitecture.new(self)
func tree_site(index: int) -> Vector2:
 var plan = g.state.forestry.get("pinewood_plan", {})
 return TREES[index] if plan.is_empty() else HoldRoads.Pinewood.point(plan, "tree" + str(index))
func active()->bool:return g.playing and g.zone!="mine"
func ensure():
 HoldForestry.ensure(g.state)
 if g.state.surface.is_empty():g.state.surface={"version":1,"area":"hearthward","positions":{},"chests":{},"homes":{},"decor":[],"facts":{}}
 var s=g.state.surface
 s.folk_revision=56
 if int(s.get("world_layout",0))<50:
  s.legacy_positions=s.get("positions",{}).duplicate(true)
  for id in ["hearthward","crownward","forgeward"]:s.get("positions",{}).erase(id)
  s.world_layout=50
 for key in ["positions","chests","homes","facts"]:
  if not s.has(key):s[key]={}
 if not s.has("decor"):s.decor=[]
 if not s.chests.has("keldrath:quarters"):
  s.chests["keldrath:quarters"]={"area":"room:home","x":650.0,"y":420.0,"items":{},"fixed":true}
 # Shared freight lockboxes use existing persistent storage, with no free stock.
 for ward in HoldWardDesign.STORES:
  for index in HoldWardDesign.STORES[ward].size():
   var id="keldrath:freight:"+ward+":"+str(index);var at=HoldWardDesign.STORES[ward][index]
   if not s.chests.has(id):s.chests[id]={"area":ward,"x":at.x,"y":at.y,"items":{},"fixed":true}
 if g.state.claim_id!="" and not s.homes.has(g.state.claim_id):
  s.homes[g.state.claim_id]={"level":0,"lesson":false}
  var id="claim:"+g.state.claim_id+":starter"
  if not HoldFrontier103.active(g.state):s.chests[id]={"area":"home:"+g.state.claim_id,"x":650.0,"y":380.0,"items":{}}
 roads.ensure()
func room()->bool:return area.begins_with("room:") or area.begins_with("home:")
func size()->Vector2:return HoldRoomLayout.size(area) if room() else HoldNeighborhood.SIZE if HoldWorldZones.ward(area) else Vector2(3600,2200) if area=="claim" else SIZE
func claim_ground(p:Vector2)->bool:return CLAIM_GROUNDS[0].has_point(p) or CLAIM_GROUNDS[1].has_point(p)
func label()->String:
 if architecture.interior():return architecture.inside().get("name","Your building")+" · floor "+str(architecture.current_floor()+1)
 if HoldFrontier103.active(g.state):
  if area=="trail":return "Stonebridge · frontier town"
  if area=="claim":return "Stonebridge · "+HoldOutpost.title(g.state)+(" · inside" if house.view.inside() else "")+" · Z+"+str(house.level())
 if area=="greenfields":return "Greenhearth · the holdfarms"
 if area in HoldRoads.ROOMS:return HoldRoads.ROOMS[area]
 if HoldNeighborhood.is_home(area):return HoldNeighborhood.title(area)
 if area.begins_with("home:"):return "Your hearth · "+HoldOutpost.title(g.state)
 if area.begins_with("room:"):return HoldInteriors.ROOMS.get(g.room_id,{"name":"Keldrath"}).name
 if area=="claim":return NAMES[area]+" · Z+"+str(house.level())
 return NAMES.get(area,"Keldrath")
func remember():
 ensure()
 if not active():return
 g.state.surface.area=area;g.state.surface.return_area=return_area
 g.state.surface.positions[area]=[g.player.x,g.player.y]
func restore():
 rest_time=0;rest_elapsed=0;rest_approach=Vector2.INF
 ensure()
 if g.zone=="mine":return
 var desired=str(g.state.surface.get("area","hearthward"))
 if g.zone=="claim" and not desired.begins_with("home:") and not HoldBuildingPlans.owned_room(desired):desired="claim"
 elif g.zone=="road":desired="pinewood"
 elif g.zone=="approach" and desired not in ["trail","greenfields"]:desired="trail"
 HoldTraditions126.ensure_lodge(g)
 area=desired;return_area=str(g.state.surface.get("return_area","hearthward"))
 if area==Kin.Hall.ROOM:
  if Kin.Hall.admitted(g.state):return_area=HoldHouseholds.ARCHIVE
  else:area=HoldHouseholds.ARCHIVE;return_area="crownward"
 g.room_id="home" if area.begins_with("home:") else (area.trim_prefix("room:") if area.begins_with("room:") else "")
 var p=g.state.surface.positions.get(area,[])
 g.player=Vector2(p[0],p[1]) if p.size()==2 else spawn(area)
 if not walkable(g.player):
  if area=="claim":house.data().z=0
  g.player=spawn(area)
 g.grounded=true;g.camera=camera_target();g.velocity=Vector2.ZERO
func spawn(id:String)->Vector2:
 if HoldBuildingPlans.owned_room(id):return HoldRoomLayout.exit_point(id)-Vector2(0,70)
 if id==Kin.Hall.ROOM:return Vector2(480,534)
 if id=="room:throne":return Vector2(650,1005)
 if id=="room:forge":return HoldRoomLayout.exit_point(id)-Vector2(0,70)
 if id.begins_with("room:") or id.begins_with("home:"):return Vector2(480,550)
 return {"hearthward":Vector2(1100,570),"crownward":Vector2(180,880),"forgeward":Vector2(1700,880),"trail":Vector2(245,690),"pinewood":Vector2(260,650),"greenfields":Vector2(940,285),"claim":Vector2(300,760)}.get(id,Vector2(480,600))
func enter(id:String,at:Vector2=Vector2.INF):
 if id==Kin.Hall.ROOM and (area!=HoldHouseholds.ARCHIVE or not Kin.Hall.admitted(g.state)):return
 arrival_left=0
 bank_time = 0;bank_job = ""
 g.invasion_work131=false
 HoldClaim127.cancel(g)
 if HoldClaim127.eligible(g.state) and HoldClaim127.stage(g.state)>=3 and not HoldClaim127.data(g.state).arrived and HoldWorldZones.ward(id) and not is_instance_valid(g.opening_scene):
  HoldClaim127.start(g,"journey");return
 if g.fieldwork:g.fieldwork.cancel()
 ensure()
 if HoldFrontier103.active(g.state) and (HoldWorldZones.ward(id) or id in ["room:throne","room:research","room:market","room:forge","room:commission"]) and not HoldFrontier103.data(g.state).keldrath_open:
  g.notify("Keldrath lies beyond the frontier. The survey hall, communal forge and watch stores serve Stonebridge.");return
 if id=="claim" and g.state.claim_id=="":g.open_panel("frontier103" if HoldFrontier103.active(g.state) else "charters");return
 if id=="room:throne" and not HoldClaim127.eligible(g.state) and HoldOnboarding.ensure(g.state).fresh and HoldOnboarding.stage(g.state)<4:g.notify("Ivar's first-shift reference opens the royal audience.");return
 if id in HoldRoads.OUTDOORS and g.state.opening==0:g.notify(g.region_travel_hint());return
 if g.room_id=="training":g.state.resident_visits.erase("borin")
 if g.zone=="mine":g.deep.depart()
 var travelling_cart=g.handworks.passage(id)
 world.speech="";rest_time=0
 remember();var old=area
 g.flush_pickups()
 if id=="claim" and HoldFrontier103.family(g.state) and not HoldFirstVisit99.data(g.state).get("morning_choice",false):HoldFrontier103.data(g.state).home169.visited=true
 var claim_site=id=="claim" or id.begins_with("home:") or (HoldBuildingPlans.owned_room(id) and architecture.record(HoldBuildingPlans.room_parts(id)[0]).get("area","")=="claim") or (id.begins_with("room:") and g.state.active_site=="claim" and old=="claim")
 g.state.switch_site("claim" if claim_site else "hold",g.geo)
 if id.begins_with("room:") or id.begins_with("home:"):
  if id==Kin.Hall.ROOM:return_area=HoldHouseholds.ARCHIVE
  elif not room():return_area=old
  elif old==HoldWorkerLodge100.ROOM and id=="room:home":return_area=HoldWorkerLodge100.ROOM
  elif old=="room:home" and id==HoldWorkerLodge100.ROOM:return_area="hearthward"
  elif id!=old:return_area="claim" if claim_site else ("crownward" if id in ["room:throne","room:research",HoldHouseholds.ARCHIVE] else "forgeward" if id in ["room:forge","room:practice"] else "hearthward")
 if old=="claim" and id!="claim":house.data().z=0
 area=id
 HoldClaim127.enter(g,id)
 HoldTraditions126.ensure_lodge(g)
 g.zone="claim" if claim_site else ("road" if id=="pinewood" else "approach" if id in ["trail","greenfields"] else "hub")
 g.room_id="home" if id.begins_with("home:") else id.trim_prefix("room:") if id.begins_with("room:") else ""
 if id=="room:home" or (HoldFrontier103.active(g.state) and id==HoldFrontier103.quarters(g.state)):HoldFirstVisit99.room_entered(g)
 var landing=world.arrival(old,id) if at==Vector2.INF else at
 g.player=spawn(id) if landing==Vector2.INF else landing
 if not walkable(g.player):g.player=spawn(id)
 g.velocity=Vector2.ZERO;g.grounded=true;g.walking_pose=false;g.gait_clock=0;g.swing=0;placing="";moving_furnishing={};cut_clock=0;cut_target=-1;house.impact=0
 g.combat.armed=false;g.combat.reset_actions();g.construction.selected=""
 g.state.region_travel.active=false;g.state.hold_travel.active=false
 g.camera=camera_target();g.close_panel();g.spawn_agents();g.sound.set_context(HoldLivingForges148.sound_context(g))
 g.handworks.arrive(travelling_cart)
 g.begin_transition(label().to_upper());g.save_game();HoldStory183.arrive(g)
func leave():
 if architecture.interior():architecture.leave();return
 if HoldNeighborhood.is_home(area):enter(HoldNeighborhood.parts(area)[0],HoldNeighborhood.home_door(int(HoldNeighborhood.parts(area)[1]))+Vector2(0,35));return
 if area=="room:home" and return_area==HoldWorkerLodge100.ROOM:
  enter(HoldWorkerLodge100.ROOM,HoldWorkerLodge100.RETURN_FROM_ROOM);return
 if area==HoldWorkerLodge100.ROOM:HoldFirstVisit99.leave_lodge(g)
 var back=return_area
 var p=g.state.surface.positions.get(back,[])
 enter(back,Vector2(p[0],p[1])+Vector2(0,35) if p.size()==2 else spawn(back))
func camera_target()->Vector2:
 if area=="claim" and house.view.inside():return house.view.camera()
 if room():
  var welcome=area==HoldFrontier103.lodge(g.state) or HoldFrontier103.private_room(g) or (area=="room:home" and HoldFirstVisit99.lodge_intro(g.state))
  return HoldRoomLayout.camera(area,g.player,welcome)
 if HoldWorldZones.ward(area):return HoldTerraces.camera(area,g.player-Vector2(0,55 if g.fight.giant_near() else 0))
 var focus=house.view.outdoor_focus(g.player) if area=="claim" else g.player
 return (focus-Vector2(480,300)).clamp(Vector2.ZERO,(size()-Vector2(960,540)).max(Vector2.ZERO))
func level()->int:return 0 if area=="crownward" else 2 if area=="forgeward" else 1
func points()->Array:
 var result=[]
 if area in ["hearthward","crownward","forgeward"]:
  result=world.points()
 elif area=="trail":
  result=[spot(220,690,"Keldrath's gate","hearthward"),spot(950,300,"Old Workings · enter mine","mine"),spot(roads.pinewood_exit().x,roads.pinewood_exit().y-5,"Pinewood trail","pinewood"),spot(roads.rise_gate().x,roads.rise_gate().y,"Your claim" if g.state.claim_id!="" else "Unclaimed mountain · charter required","claim")]
 elif area=="claim":
  result=[spot(180,790,"High Trail · Keldrath","trail"),spot(500,440,"Your home","home:"+g.state.claim_id),spot(1280,345,"Your Deepworks","mine"),spot(970,690,"Founding stones","camp"),spot(1370,760,"Workshop","room:forge"),spot(1650,840,"Launchyard","ship"),spot(740,780,"Homestead workbench","homestead")]
 elif area=="pinewood":result=[spot(180,650,"High Trail","trail")]
 elif architecture.interior():
  pass # Shared instance doors, stairs and functional furnishings are appended below.
 elif room():
  var exit_point=HoldRoomLayout.exit_point(area)
  var destination="miners' lodge" if return_area==HoldWorkerLodge100.ROOM else NAMES.get(return_area,"your claim")
  if area==Kin.Hall.ROOM:destination="Hall of Names"
  result=[spot(exit_point.x,exit_point.y,"Leave · "+destination,"leave")]
  if HoldNeighborhood.is_home(area):
   var parts=HoldNeighborhood.parts(area)
   if parts[2]=="1":result=[] # Upper rooms leave by their real stair, never a ground-level door.
   result.append(spot(700,550,"Stairs · "+("upper rooms" if parts[2]=="0" else "family hearth"),HoldNeighborhood.home_id(parts[0],int(parts[1]),1-int(parts[2]))))
  elif area==HoldWorkerLodge100.ROOM:
   if HoldGreatClaim102.active(g.state):result.append(spot(670,425,"Great Claim ledger","great_claim102"))
   result.append(spot(HoldWorkerLodge100.PRIVATE_DOOR.x,HoldWorkerLodge100.PRIVATE_DOOR.y,"Your room · private quarters","room:home"))
   for c in HoldWorkerLodge100.people(g):result.append({"p":c.p,"name":c.name+" · "+c.role,"action":c.interaction})
  elif area.begins_with("home:") or area=="room:home":
   result.append({"p":HoldFurnishings.bedside(Vector2(290,420)),"name":"Bed · rest and save","action":"rest","bed":Vector2(290,420)});result.append(spot(735,537,"Writing desk · write home","letter"))
   if area=="room:home" and not HoldFirstVisit99.lodge_intro(g.state):result.append(spot(560,330,"Shared miners' lodge","room:lodge"))
  elif area==HoldHouseholds.LOFT:result=[]
  elif area in [HoldHouseholds.ARCHIVE,Kin.Hall.ROOM]:pass
  elif area in HoldRoads.ROOMS:pass
  elif area=="room:training":
   result.append(spot(660,570,"Borin’s training notes","training_notes"))
  else:
   var host=HoldInteriors.ROOMS.get(g.room_id,{}).get("host","")
   var host_point=HoldRoyalStage.current(g).p+Vector2(0,45) if host=="eirik" else Vector2(620,410)
   result.append(spot(host_point.x,host_point.y,HoldInteriors.ROOMS.get(g.room_id,{"action":"Rest and supplies"}).action,"talk:"+host if host!="" and g.state.active_site=="hold" else "training" if g.room_id=="practice" else g.room_id))
   if g.room_id in ["forge","practice"]:result.append(spot(740,490,"Practice bay","training"))
   if g.room_id=="tavern":
    var guests=HoldNpcPresence.tavern_guests(g.state)
    for i in mini(3,guests.size()):result.append(spot(270+i*170,550,"Speak with "+g.state.npc(guests[i]).first_name,"talk:"+guests[i]))
 if HoldFrontier103.active(g.state):
  if area=="trail":
   result=result.filter(func(p):return p.action!="hearthward")
   for point in result:
    if point.action=="claim":point.name=("Old Stonewright’s Rise" if HoldFrontier103.data(g.state).get("rise165",{}).get("accepted",false) else "Your household grounds") if g.state.claim_id!="" else "Household plots · speak with Ivar"
   result.append(spot(100,690,"Road to Keldrath · later journey","hearthward"))
  if area=="claim":result=result.filter(func(p):return p.action in ["trail","mine"] or str(p.action).begins_with("house:"))
 result.append_array(HoldFrontier103.points(g))
 result.append_array(HoldCampaign138.points(g))
 result.append_array(HoldRestoration139.points(g))
 result.append_array(HoldFriendship130.points(g))
 result.append_array(HoldInvasion131.points(g))
 result.append_array(HoldClaim127.points(g))
 result.append_array(architecture.points())
 result.append_array(architecture.service_points())
 result.append_array(HoldLivingForges148.points(g))
 result.append_array(g.hearth.points())
 result.append_array(roads.points())
 result.append_array(HoldHouseholds.points(self))
 if room():
  for c in world.routines.people(area,g.state.elapsed):result.append({"p":c.p,"name":c.name+" · "+c.role,"action":c.interaction})
 if area=="claim" and house.level()==0:
  var index=0
  for id in g.state.outpost.get("crew",{}):
   result.append(spot(1040+index*75,850,"Speak with "+g.state.npc(id).first_name,"talk:"+id));index+=1
 if area=="claim" and house.level()>0:result=[]
 for id in g.state.surface.chests:
  var c=g.state.surface.chests[id]
  if house.local(c):result.append(spot(c.x,c.y,"Storage chest","chest:"+id))
 result.append_array(house.points())
 result.append_array(HoldTraditions126.points(g))
 for d in g.state.surface.decor:
  if house.local(d) and d.kind in ["bed","double_bed"]:
   var bed=Vector2(d.x,d.y)
   for side in [-1,1]:
    var access=HoldFurnishings.bedside(bed,side,d.kind)
    if walkable(access):result.append({"p":access,"bed":bed,"name":"Bed · rest in your own house","action":"house_rest"})
  elif house.local(d) and d.kind=="desk":result.append({"p":HoldFurnishings.desk_access(Vector2(d.x,d.y)),"name":"Writing desk · write home","action":"letter"})
 if area=="claim":result=result.filter(func(point):return house.view.visible(point.p))
 return result
func spot(x:float,y:float,title:String,action:String)->Dictionary:return {"p":Vector2(x,y),"name":title,"action":action}
func stair_ascends(p:Dictionary)->bool:
 if p.action in ["architecture_up","architecture_down"]:return p.action=="architecture_up"
 if p.has("link"):return area==p.link.lower
 if HoldWorldZones.ward(area):return HoldWorldZones.WARDS.find(p.action)<level()
 return HoldBuildingPlans.floor_number(area)==0
func stair_hint(p:Dictionary)->String:
 var heading="Walk north up" if stair_ascends(p) else "Walk south down"
 return heading+" the stairs · "+str(p.name).get_slice(" · ",1) if " · " in str(p.name) else heading+" the stairs"
func nearest()->Dictionary:
 return nearest_from(points())
func nearest_from(candidates:Array)->Dictionary:
 var found={};var distance=78.0
 var solids:Variant=null
 for p in candidates:
  var d=g.player.distance_to(p.p)
  if p.action in ["rest","house_rest"] and (d>46 or absf(g.player.y-p.p.y)>25):continue
  if p.action=="letter" and (d>48 or g.player.y<p.p.y-8):continue
  if p.action.begins_with("citizen:") or p.action.begins_with("resident:") or p.action.begins_with("road_folk:"):d+=38 # Doors retain priority.
  if not walk_stair(p) and (p.action.begins_with("room:") or p.action.begins_with("home:") or p.action=="private") and (absf(g.player.x-p.p.x)>34 or g.player.y<p.p.y-8):continue
  if walk_stair(p) and not p.has("link"):
   var start:Vector2=p.p if stair_ascends(p) else p.p-Vector2(0,92)
   if absf(g.player.x-start.x)>38:continue
   d=g.player.distance_to(start)
   if d<distance:distance=d;found=p
   continue
  if p.action=="leave" and absf(g.player.x-p.p.x)>34:continue
  if d>=distance:continue
  if solids==null:solids=obstacles()
  if not clear_with_obstacles(g.player,p.p,solids):continue
  if d<distance:distance=d;found=p
 return found
func clear_interaction(a:Vector2,b:Vector2)->bool:
 return clear_with_obstacles(a,b,obstacles())
func clear_with_obstacles(a:Vector2,b:Vector2,solids:Array)->bool:
 for i in range(1,10):
  var p=a.lerp(b,i/10.0)
  for r in solids:
   # The bar is solid underfoot, but Hedrik can talk across its counter.
   if area=="room:tavern" and b.distance_to(Vector2(620,410))<1 and r==HoldFurnishings.footprint("counter",Vector2(620,450)):continue
   if not r.has_point(b) and r.has_point(p):return false
 return true
func use():
 var p=nearest()
 if p.is_empty():g.notify("Walk to a doorway, signpost, chest or workstation and press E.");return
 if p.action in ["still_inspect","still_memorial"]:
  HoldThaneScene131.inspect_casting(g,p.action=="still_memorial")
  return
 if p.action=="survey_model":
  world.speech=Kin.model_note(g.state);world.speech_until=g.clock+12;g.notify(p.name);return
 if p.action.begins_with("household_note:"):world.speech=HoldHouseholds.note(p.action.trim_prefix("household_note:"));world.speech_until=g.clock+18;g.notify(p.name);return
 if p.action.begins_with("ward_notice:"):g.notify(HoldWardDesign.notice(p.action.trim_prefix("ward_notice:")));world.speech=HoldWardDesign.notice(p.action.trim_prefix("ward_notice:"));world.speech_until=g.clock+18;return
 if p.action.begins_with("terrace:"):g.notify("Walk along the Great Stair · movement stays in your hands.");return
 if walk_stair(p):g.notify(stair_hint(p));return
 action(p.action)
func walk_stair(p:Dictionary)->bool:
 return is_stair_point(p) or p.action in ["architecture_up","architecture_down"] or str(p.action).begins_with("terrace:")
func is_stair_point(p:Dictionary)->bool:
 if area=="room:tavern" and p.action==HoldHouseholds.LOFT:return true
 if area==HoldHouseholds.LOFT and p.action=="room:tavern":return true
 return p.action.begins_with("hold_stair:") or (HoldWorldZones.ward(area) and p.action in HoldWorldZones.WARDS) or (HoldNeighborhood.is_home(area) and HoldNeighborhood.is_home(p.action))
func start_rest(point:Dictionary,nap:bool=false)->bool:
 if point.is_empty() or point.action not in ["rest","house_rest"]:return false
 if g.player.distance_to(point.p)>60:return false
 if point.action=="house_rest" and not room() and not house.rest(point.bed):return false
 if g.handworks.busy_hands():g.notify("Park or set down your load before resting.");return false
 if not walkable(point.p) or not clear_interaction(g.player,point.p):return false
 rest_nap=nap
 rest_bed=point.bed;rest_approach=point.p;rest_time=1.4;rest_elapsed=0
 g.notify("Settle at the bedside · move to cancel");return true
func action(id:String):
 if id=="invasion131":
  HoldInvasion131.interact(g);return
 if id.begins_with("friend130:"):
  var who=id.trim_prefix("friend130:")
  if HoldFriendship130.at_task(g,who):g.talk_id=who;g.open_panel("friend130")
  return
 if id=="claim127":
  if HoldClaim127.at_yard(g) and g.claim_work127<0:g.open_panel(id)
  return
 if id=="traditions126":
  if HoldTraditions126.at_memorial(g):g.open_panel(id)
  return
 if id=="hearth126":
  if HoldTraditions126.home_shrine(g):g.open_panel(id)
  return
 if id=="frontier_archive103":g.open_panel(id);return
 if id=="restoration139":g.open_panel(id);return
 if id=="campaign138":g.open_panel(id);return
 if id.begins_with("forge147:"):
  g.set_meta("forge147_station",id.trim_prefix("forge147:"));g.open_panel("frontier103");return
 if id.begins_with("living148:"):HoldLivingForges148.use(g,id);return
 if id=="frontier103":g.open_panel(id);return
 if id=="great_claim102":g.open_panel(id);return
 if id=="architecture_leave":architecture.leave();return
 if id=="architecture_up":architecture.stairs(true);return
 if id=="architecture_down":architecture.stairs(false);return
 if id=="player_forge":g.open_panel("forge");return
 if id=="hearth":g.open_panel("hearth");return
 if id=="road_kitchen":g.open_panel("road_kitchen");return
 if id=="road_order":g.open_panel("road_order");return
 if id.begins_with("lodge_folk:"):HoldWorkerLodge100.speak(g,int(id.trim_prefix("lodge_folk:")));return
 if id.begins_with("road_folk:"):roads.speak(int(id.trim_prefix("road_folk:")));return
 if id=="leave":leave()
 elif id.begins_with("hold_stair:"):
  var link=id.split(":");enter(link[1],Vector2(180 if link[2]=="west" else 1700,1600))
 elif id=="mine":
  remember();g.state.surface.mine_return=area;g.change_zone("mine")
 elif id=="house_up":house.use_stairs(true,"ladder")
 elif id=="house_down":house.use_stairs(false,"ladder")
 elif id.begins_with("house:"):house.toggle(id.trim_prefix("house:"))
 elif id in ["rest","house_rest"]:
  var point=nearest()
  if id=="house_rest" and not room() and (point.is_empty() or not house.rest(point.bed)):return
  start_rest(point)
 elif id=="letter":g.open_panel("letter")
 elif id=="training_notes":g.lesson_id="training";g.open_panel("lesson")
 elif id=="training":g.enter_room("training")
 elif id=="private":g.notify("Folk homes · private quarters. Meet the neighbors in the streets and tavern.")
 elif id.begins_with("citizen:"):world.speak(int(id.trim_prefix("citizen:")))
 elif id.begins_with("resident:"):world.routines.speak(id)
 elif id.begins_with("talk:"):HoldConversation.start(g,id.trim_prefix("talk:"))
 elif id.begins_with("chest:"):
  selected_chest=id.trim_prefix("chest:")
  if selected_chest=="keldrath:quarters":HoldOnboarding.settle(g,"chest")
  g.open_panel("storage")
 elif id=="pinewood_panel":g.open_panel("pinewood")
 elif id in ["homestead","camp","ship","home","forge","anniversary","hold_lift"]:g.open_panel(id)
 else:enter(id)
func base_obstacles(z:int=-1)->Array:
 var list=[]
 if area=="claim" and (house.level() if z<0 else z)>0:return list
 if HoldWorldZones.ward(area):return world.obstacles()
 if room():return world.room_obstacles()
 if area=="trail":
  for pair in ([] if HoldFrontier103.active(g.state) else [[Vector2(220,690),330.0]]):
   for side in [-1,1]:list.append(Rect2(pair[0]+Vector2(side*pair[1]*.32-pair[1]*.14,-pair[1]*.34),Vector2(pair[1]*.28,pair[1]*.42)))
  list.append_array(HoldMineEntrance.obstacles(HoldMineEntrance.position(area), area, g))
  list.append_array([Rect2(1134,643,202,12),Rect2(1134,745,202,12)])
  list.append_array(HoldRestoration139.rails(g.state))
 elif area=="claim":
  for b in world.exterior_objects():
   if b.kind=="building":list.append(HoldBuildingArt.footprint(b))
  list.append_array(HoldMineEntrance.obstacles(HoldMineEntrance.position(area), area, g))
 elif area=="pinewood":
  for i in TREES.size():
   if g.state.road_trees[i] > 0: list.append(Rect2(tree_site(i) - Vector2(17, 24), Vector2(34, 30)))
 return list
func obstacles(ignore:Dictionary={})->Array:
 var list=base_obstacles()
 list.append_array(CartBank.obstacles(g))
 if area == "pinewood" and not Headworks.data(g).is_empty():
  for id in ["spring", "freight"]:
   var width = 198 if id == "spring" else 176
   list.append(Rect2(Headworks.surface_point(g, id) - Vector2(width * 0.5, 32), Vector2(width, 33)))
 list.append_array(HoldClaimYard.obstacles(g))
 if area=="trail" and HoldClaim127.eligible(g.state) and HoldClaim127.stage(g.state)>0:list.append_array([Rect2(498,780,104,20),Rect2(728,780,104,20)])
 if not room():
  list.append_array(roads.obstacles(area))
  if house.level()==0:list.append_array(architecture.obstacles(area))
 if area in ["claim","pinewood"] and house.level()==0:list.append(HoldFurnishings.footprint("desk",Vector2(740,780) if area=="claim" else Vector2(300,790)))
 list.append_array(house.obstacles())
 list.append_array(HoldForge147.obstacles(g))
 if g.handworks:list.append_array(g.handworks.surface_obstacles(ignore))
 if g.fieldwork:list.append_array(g.fieldwork.obstacles())
 for c in g.state.surface.chests.values():
  if house.local(c) and (ignore.is_empty() or c!=ignore):list.append(HoldFurnishings.footprint("chest",Vector2(c.x,c.y)))
 for d in g.state.surface.decor:
  if house.local(d) and (ignore.is_empty() or d!=ignore):
   var footprint=HoldFurnishings.footprint(d.kind,Vector2(d.x,d.y))
   if footprint.has_area():list.append(footprint)
 return list
func walkable(p:Vector2,ignore:Dictionary={})->bool:
 if area=="claim" and house.level()>0 and not house.on_floor(p,house.level()):return false
 if HoldWorldZones.ward(area):
  if HoldTerraces.envelope(area,p):return HoldTerraces.on_stair(area,p)
  if not HoldNeighborhood.BOUNDS.has_point(p):return false
 elif room():
  if not HoldRoomLayout.bounds(area).has_point(p):return false
 elif area=="claim":
  if not claim_ground(p):return false
 elif not Rect2(90,210,1700,750).has_point(p):return false
 if area=="trail" and p.x>1170 and p.x<1300 and (p.y<665 or p.y>735) and not HoldRestoration139.crossing(g.state,p):return false
 for r in obstacles(ignore):
  if r.grow(FOOT_RADIUS).has_point(p):return false
 return true
var bank_job = ""
var bank_strip = -1
var bank_time = 0.0
var bank_contact = false
var bank_fall = 0.0
func start_bank_work(job: String, i: int) -> bool:
 if bank_time > 0: return false
 var reason = CartBank.reason(g, i, job)
 if reason != "": g.notify(reason);return false
 bank_job = job;bank_strip = i;bank_time = 0.66;bank_contact = false
 var contact = CartBank.TREE if job == "alder" else CartBank.center(i)
 direction = (contact - g.player).normalized();g.walking_pose = false
 g.sound.effect("swing", -19);return true
func tick_bank_work(dt: float) -> bool:
 bank_fall = maxf(0, bank_fall - dt)
 if bank_time <= 0: return false
 if not bank_contact:
  var target_point = CartBank.TREE if bank_job == "alder" else CartBank.center(bank_strip)
  var reach = 34 if bank_job == "alder" else 36
  if g.player.distance_to(target_point) > reach + 1:
   var stance = target_point + (g.player - target_point).normalized() * reach
   var next = g.player.move_toward(stance, 155 * dt)
   if not walkable(next):
    bank_time = 0;g.notify("Approach the cut from a clear side.");return true
   g.walking_pose = true;g.player = next;g.gait_clock += dt;return true
 g.walking_pose = false
 bank_time = maxf(0, bank_time - dt)
 if not bank_contact and bank_time <= 0.27:
  bank_contact = true
  if CartBank.apply(g, bank_strip, bank_job) and bank_job == "alder" and int(CartBank.data(g).alder) == 0: bank_fall = 0.82
 return true
# Resolve the landmark once, on release. The doorway comes from editable house tiles.
func arrival_target()->Vector2:
 if area=="claim" and house.level()==0:
  for group in house.view.groups():
   for door in group.portals:
    var tile=house.coords(door)
    var threshold=house.center(tile)
    var outside=house.center(tile+group.portals[door])
    if g.player.distance_to(outside)<40 and not group.body.has(house.key(house.cell(g.player))):
     return threshold
 elif HoldForge147.active(g):
  var near=nearest()
  match near.get("action",""):
   "talk:borin":return HoldForge147.BORIN
   "forge147:smelt":return HoldForge147.forge_position(g)
 return Vector2.INF

func settle_step(dt:float,released:bool):
 if released:
  var target=arrival_target()
  if target==Vector2.INF or target.is_equal_approx(g.player):return
  arrival_start=direction;arrival_look=g.player.direction_to(target)
  arrival_gait=g.gait_clock;arrival_left=ARRIVAL_DURATION
 if arrival_left<=0:return
 arrival_left=maxf(0,arrival_left-dt)
 var progress=smoothstep(0,1,1-arrival_left/ARRIVAL_DURATION)
 direction=arrival_start.rotated(arrival_start.angle_to(arrival_look)*progress)

func move(dt:float):
 if tick_bank_work(dt): return
 if g.handworks.approaching or g.fieldwork.moving:return
 var input=Input.get_vector("left","right","up","down")
 var was_walking:bool=g.walking_pose
 if input!=Vector2.ZERO:arrival_left=0
 if input!=Vector2.ZERO and not (g.fight.enabled() and g.combat.armed):direction=input
 if rest_time>0:
  if input!=Vector2.ZERO:rest_time=0;rest_approach=Vector2.INF;g.notify("Back on your feet.")
  else:
   if rest_approach!=Vector2.INF and g.player.distance_to(rest_approach)>1:
    var old=g.player;var next=g.player.move_toward(rest_approach,90*dt)
    if not walkable(next):rest_time=0;rest_approach=Vector2.INF;return
    g.player=next;direction=(next-old).normalized();g.walking_pose=true;HoldDrawnLocomotion.advance(g,old.distance_to(next),"wood");return
   direction=(rest_bed-g.player).normalized()
   rest_time=maxf(0,rest_time-dt);rest_elapsed+=dt;g.walking_pose=false
   if rest_time<=0:
    HoldCalendar.rest(g,rest_nap)
    HoldWorkEnergy.rest(g.state,rest_nap)
    g.state.surface.facts.rest=true;g.state.combat.health=minf(100,g.state.combat.health+25) if rest_nap else 100;g.notify(HoldCalendar.rest_notice(g.state,rest_nap))
    if area=="room:home":g.state.surface.facts.quarters_rest=true;HoldOnboarding.settle(g,"bed")
    g.save_game()
   return
 var delta=g.fight.movement(input)*dt
 var before=g.player
 var bank_cart = g.handworks.attached() if CartBank.active(g) else {}
 var bank_heading = CartBank.heading(bank_cart)
 var steps=maxi(1,ceili(delta.length()/6.0))
 for i in steps:
  for axis in [Vector2(delta.x,0)/steps,Vector2(0,delta.y)/steps]:
   if axis == Vector2.ZERO or not walkable(g.player + axis): continue
   if not bank_cart.is_empty():
    var turn = CartBank.steer(bank_heading, input, axis.length())
    if not CartBank.can_roll(g, g.player + axis, turn, bank_cart): continue
    bank_heading = turn;bank_cart.bank_facing = CartBank.pair(turn)
   g.player += axis
 g.velocity=(g.player-before)/maxf(dt,.001);g.grounded=true;g.walking_pose=g.velocity.length()>1
 if absf(input.x)>.1:g.face=1 if input.x>0 else -1
 if g.walking_pose:
  if not (g.fight.enabled() and g.combat.armed):direction=(g.player-before).normalized()
  HoldDrawnLocomotion.advance(g,g.player.distance_to(before),"wood" if room() else "stone")
 if (was_walking or arrival_left>0) and input==Vector2.ZERO and not g.combat.armed and placing=="" and not is_instance_valid(g.opening_scene) and not g.handworks.busy_hands():
  settle_step(dt,was_walking and not g.walking_pose)
 if area=="claim" and g.player.distance_to(HoldFrontier103.HOME_DOOR)<100 and HoldFrontier103.family(g.state) and not HoldFrontier103.data(g.state).home169.visited:
  HoldFrontier103.data(g.state).home169.visited=true;g.save_game()
 g.handworks.turn_load(dt,direction)
 if area=="claim" and (HoldEstateCellar.moved(g,before) or house.walk_stair(before)):return
 if HoldWorldZones.ward(area):
  if world.service_stair(before):return
  var crossing=HoldTerraces.crossing(area,g.player)
  if not crossing.is_empty():
   # Same world coordinate, camera and gait: no scene load, fade or input lock.
   var cart=g.handworks.attached();var old_origin=HoldTerraces.origin(area)
   remember();area=crossing.area;g.player=crossing.p;g.camera+=old_origin-HoldTerraces.origin(area)
   g.handworks.arrive(cart)
   HoldClaim127.enter(g,area)
   g.state.surface.area=area;world.speech="";remember();g.save_game()
 if roads.moved(before,dt):return
 cut_flash=maxf(0,cut_flash-dt)
 if area=="pinewood":chop(dt)
 house.update(dt)
func input(e:InputEvent)->bool:
 if not active() or g.panel_id!="":return false
 if e is InputEventMouseButton and e.pressed and CartBank.active(g):
  if e.button_index == MOUSE_BUTTON_LEFT and placing == "" and g.tool == 2 and not g.combat.armed and (g.world_mouse() - CartBank.TREE + Vector2(0, 37)).length() < 62 and int(CartBank.data(g).get("alder", 3)) > 0:
   start_bank_work("alder", -1);return true
  if e.button_index == MOUSE_BUTTON_RIGHT and placing.begins_with("bank:"): cancel_placement();return true
  if e.button_index == MOUSE_BUTTON_LEFT and (placing.begins_with("bank:") or (placing == "" and g.tool == 1 and not g.combat.armed)):
   var index = CartBank.target(g.world_mouse())
   if index >= 0 or placing.begins_with("bank:"):
    start_bank_work(placing.trim_prefix("bank:") if placing != "" else "grade", index);return true
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_E:
   if e.shift_pressed and area=="claim":house.use_stairs(false,"ladder")
   else:use()
   return true
  if e.keycode==KEY_G:g.open_panel("wayfinding");return true
  if e.keycode==KEY_O and HoldFrontier103.private_room(g):g.open_panel("home");return true
  if e.keycode==KEY_O and architecture.interior():g.open_panel("architecture");return true
  if e.keycode==KEY_O and area=="room:home":g.open_panel("home");return true
  if e.keycode==KEY_O and (area=="claim" or area.begins_with("home:")):g.open_panel("homestead");return true
  if e.keycode in [KEY_SPACE,KEY_V,KEY_X,KEY_P,KEY_F,KEY_Q]:return true
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_RIGHT:cancel_placement();return true
  if e.button_index==MOUSE_BUTTON_LEFT and placing!="":
   if placing.begins_with("yard:"):HoldClaimYard.apply(g,placing.trim_prefix("yard:"),g.world_mouse())
   elif placing.begins_with("blueprint:"):architecture.place(g.get_global_mouse_position()+g.camera)
   elif placing.begins_with("house:"):house.build(g.get_global_mouse_position()+g.camera,placing.trim_prefix("house:"));house.timer=.18
   else:place(g.get_global_mouse_position()+g.camera)
   return true
 return false
static func snap_furnishing(p:Vector2)->Vector2:return (p/FURNITURE_GRID).round()*FURNITURE_GRID
func cancel_placement():
 bank_time = 0;bank_job = ""
 placing="";moving_furnishing={}
func start_placement(kind:String):
 if not HoldCollections141.furnishing_unlocked(g.state,kind):g.notify("Complete the Hearthkeeper’s collection for this plan.");return
 if kind in ["pantry","hearth_table"] and not g.state.tech.has("hearthkeeping"):
  g.notify("Research Home comforts for these plans. Ordinary shelves and tables provide the same comfort.");return
 cancel_placement();g.handworks.placing="";placing=kind;g.close_panel()
 g.notify("Quarter-tile placement. Bold lines mark full tiles. LMB builds; right click cancels. Keep approaches clear.")
func can_furnish()->bool:
 if architecture.interior() and HoldFrontier103.public_building(architecture.inside()):return HoldFrontier103.private_room(g)
 return area=="room:home" or area=="claim" or area.begins_with("home:") or architecture.interior()
func move_nearby_furnishing()->bool:
 if not can_furnish():return false
 var best:Dictionary={};var kind="";var distance=85.0
 for d in g.state.surface.decor:
  if house.local(d) and not d.get("fixed",false) and g.player.distance_to(Vector2(d.x,d.y))<distance:
   best=d;kind=d.kind;distance=g.player.distance_to(Vector2(d.x,d.y))
 for c in g.state.surface.chests.values():
  if house.local(c) and not c.get("fixed",false) and g.player.distance_to(Vector2(c.x,c.y))<distance:
   best=c;kind="chest";distance=g.player.distance_to(Vector2(c.x,c.y))
 if best.is_empty():g.notify("Stand beside a furnishing you placed.");return false
 moving_furnishing=best;g.handworks.placing="";placing=kind;g.close_panel()
 g.notify("Reposition "+HoldFurnishings.ITEMS[kind].title+" · LMB confirms; right click leaves it in place.")
 return true
func furniture_ready(p:Vector2,kind:String)->bool:
 return furniture_valid(p,kind) and (not moving_furnishing.is_empty() or g.state.afford(HoldFurnishings.ITEMS[kind].cost))
func build_bounds()->Rect2:
 return HoldRoomLayout.bounds(area) if room() else Rect2(90,210,3400,1850) if area=="claim" else Rect2(90,210,1700,750)
func furniture_valid(p:Vector2,kind:String)->bool:
 if not can_furnish() or not HoldCollections141.furnishing_unlocked(g.state,kind):return false
 if not HoldFurnishings.ITEMS.has(kind) or p.distance_to(g.player)>140:return false
 var base=HoldFurnishings.footprint(kind,p)
 if HoldEstateCellar.overlaps(g,base.grow(8)):return false
 if kind=="chest" and not walkable(p+Vector2(0,25),moving_furnishing):return false
 if kind=="ancestral_shrine" and not walkable(p+Vector2(0,30),moving_furnishing):return false
 if kind in ["bed","double_bed"] and not (walkable(HoldFurnishings.bedside(p,1,kind),moving_furnishing) or walkable(HoldFurnishings.bedside(p,-1,kind),moving_furnishing)):return false
 for corner in [base.position,Vector2(base.end.x,base.position.y),base.end,Vector2(base.position.x,base.end.y),base.get_center()]:
  if not walkable(corner,moving_furnishing):return false
 for obstacle in obstacles(moving_furnishing):
  if base.grow(6).intersects(obstacle):return false
 # Check the entire base, not just its corners, across upper-floor tile seams.
 if area=="room:home" and base.grow(FOOT_RADIUS+4).intersects(Rect2(455,480,50,150)):return false
 if area=="claim" and house.level()>0:
  for x in range(int(base.position.x),int(base.end.x)+1,5):
   for y in range(int(base.position.y),int(base.end.y)+1,5):
    if not house.on_floor(Vector2(x,y),house.level()):return false
 for point in points():
  if point.action=="hearth":continue
  if moving_furnishing.get("kind","")=="ancestral_shrine" and point.action=="hearth126" and point.p==Vector2(moving_furnishing.x,moving_furnishing.y)+Vector2(0,30):continue
  if not moving_furnishing.is_empty() and point.action.begins_with("chest:") and g.state.surface.chests.get(point.action.trim_prefix("chest:"),{})==moving_furnishing:continue
  if moving_furnishing.get("kind","") in ["bed","double_bed"] and point.action=="house_rest" and point.get("bed",Vector2.INF)==Vector2(moving_furnishing.x,moving_furnishing.y):continue
  if point.action.begins_with("chest:") or point.action=="house_rest":
   var approach=Rect2(point.p+Vector2(-16,10 if point.action.begins_with("chest:") else -10),Vector2(32,24))
   if base.grow(FOOT_RADIUS).intersects(approach):return false
   continue
  if p.distance_to(point.p)<80 or base.grow(36).has_point(point.p):return false
 return not base.grow(8).has_point(g.player)
func place(p:Vector2)->bool:
 if architecture.interior() and HoldFrontier103.public_building(architecture.inside()) and not HoldFrontier103.private_room(g):g.notify("Build and furnish your own plot; these are shared town rooms.");return false
 ensure();p=snap_furnishing(p)
 if not can_furnish():g.notify("Furnish your own quarters, hearth or claim.");return false
 if not furniture_valid(p,placing):g.notify("Choose clear ground within reach; leave room for the entire furnishing.");return false
 if not moving_furnishing.is_empty():
  moving_furnishing.x=p.x;moving_furnishing.y=p.y
  cancel_placement();g.sound.effect("build");g.save_game();return true
 if placing in ["pantry","hearth_table"] and not g.state.tech.has("hearthkeeping"):return false
 var cost=HoldFurnishings.ITEMS[placing].cost
 if not g.state.afford(cost):g.notify("Bring "+HoldFurnishings.cost_text(placing)+" in your pack.");return false
 for k in cost:g.state.add(k,-cost[k])
 HoldDisciplines.award(g.state,"woodworking")
 if placing=="chest":
  var serial=int(g.state.surface.get("next_chest",0))
  while g.state.surface.chests.has("chest:"+str(serial)):serial+=1
  g.state.surface.next_chest=serial+1
  var id="chest:"+str(serial)
  g.state.surface.chests[id]={"area":area,"z":house.level(),"x":p.x,"y":p.y,"items":{}}
 else:g.state.surface.decor.append({"area":area,"z":house.level(),"x":p.x,"y":p.y,"kind":placing})
 if area=="room:home" or HoldFrontier103.private_room(g):g.state.surface.facts.quarters_build=true;HoldFirstVisit99.furnished(g,placing)
 var title=HoldFurnishings.ITEMS[placing].title
 g.state.surface.facts.build=true;placing="";g.sound.effect("build")
 g.notify("%s placed." % title);g.save_game();return true
func transfer(item:String,n:int,deposit:bool,save:bool=true)->int:
 var c=g.state.surface.chests.get(selected_chest,{})
 if c.is_empty() or not house.local(c) or g.player.distance_to(Vector2(c.x,c.y))>85:return 0
 var source=g.state.inventory if deposit else c.items;var target=c.items if deposit else g.state.inventory
 var moved=mini(maxi(0,n),int(source.get(item,0)))
 if moved<=0:return 0
 source[item]=int(source.get(item,0))-moved;target[item]=int(target.get(item,0))+moved
 if source[item]==0:source.erase(item)
 if area=="room:home":g.state.surface.facts.quarters_storage=true
 g.state.surface.facts.storage=true
 if save:g.save_game()
 return moved
func recover_chest()->bool:
 if not can_furnish():return false
 cancel_placement()
 var c=g.state.surface.chests.get(selected_chest,{})
 if c.get("fixed",false):g.notify("This chest is fixed in place. Its contents are yours.");return false
 if c.is_empty() or not house.local(c) or g.player.distance_to(Vector2(c.x,c.y))>85:return false
 for value in c.items.values():
  if int(value)>0:g.notify("Empty the chest before taking it apart.");return false
 g.state.surface.chests.erase(selected_chest);g.state.add("wood",4);g.close_panel();g.save_game();return true
func recover_decor()->bool:
 if not can_furnish():return false
 cancel_placement()
 for i in g.state.surface.decor.size():
  var d=g.state.surface.decor[i]
  if house.local(d) and not d.get("fixed",false) and g.player.distance_to(Vector2(d.x,d.y))<85:
   g.state.surface.decor.remove_at(i)
   for item in HoldFurnishings.ITEMS.get(d.kind,HoldFurnishings.ITEMS.table).cost:g.state.add(item,HoldFurnishings.ITEMS.get(d.kind,HoldFurnishings.ITEMS.table).cost[item])
   g.save_game();g.close_panel();return true
 g.notify("Stand beside a lamp or table you placed.");return false
func chest_panel():
 var c=g.state.surface.chests.get(selected_chest,{})
 if c.is_empty() or not house.local(c) or g.player.distance_to(Vector2(c.x,c.y))>85:g.label(g.panel_body,"Walk to your chest and press E.");return
 g.label(g.panel_body,"YOUR CHEST · YOUR SUPPLIES",20,Color("edc98a"))
 g.label(g.panel_body,"Stored items stay here. Withdraw materials into your pack before crafting or selling. Mines keep their own cargo and stockpiles.",14)
 var row=g.row(g.panel_body)
 g.small_button(row,"Store all carried resources",func():
  for k in g.state.inventory.keys():transfer(k,g.state.count(k),true,false)
  g.save_game();g.open_panel("storage",false))
 g.small_button(row,"Take all",func():
  for k in c.items.keys():transfer(k,int(c.items[k]),false,false)
  g.save_game();g.open_panel("storage",false))
 if not c.get("fixed",false):g.small_button(g.panel_body,"Dismantle empty chest · recover 4 timber",recover_chest)
 for item in HoldData.ITEMS:
  if g.state.count(item)+int(c.items.get(item,0))==0:continue
  var key=str(item);var line=g.row(g.panel_body);HoldItemArt.icon(line,key)
  g.label(line,HoldData.ITEMS[key].name+"   Pack %d · Chest %d" % [g.state.count(key),int(c.items.get(key,0))],14)
  g.small_button(line,"Store 10",func():transfer(key,10,true);g.open_panel("storage",false))
  g.small_button(line,"Take 10",func():transfer(key,10,false);g.open_panel("storage",false))
func home_panel():
 Headworks.bench(g)
 if HoldFrontier103.active(g.state):HoldFrontier103.home_panel(g);return
 g.button(g.panel_body,"Building book · recreate Keldrath and countryside architecture",func():g.open_panel("architecture"))
 g.button(g.panel_body,"Furniture & architectural details",func():g.open_panel("architecture_details"))
 g.button(g.panel_body,"Hearth & Homestead · meals and comfort",func():g.open_panel("hearth"))
 g.button(g.panel_body,"River & Root · fishing and gardening",func():g.open_panel("fieldwork"))
 g.button(g.panel_body,"Craft workstations & stockpiles · Shift+B",func():g.open_panel("handworks"))
 ensure();g.label(g.panel_body,"A HEARTH OF YOUR OWN",22,Color("edc98a"))
 if g.state.claim_id=="":g.label(g.panel_body,"Your mountain charter includes a starter cottage and a storage chest.");return
 var h=g.state.surface.homes[g.state.claim_id]
 g.label(g.panel_body,"Your charter includes a weatherproof stone cottage, a bed and a personal chest. Improve it at your own pace.",16)
 for step in [["rest","1 · Enter your cottage and rest at the bed."],["storage","2 · Put supplies in your chest, then withdraw what you need."],["build","3 · Place a chest, table or lamp around your home."]]:g.label(g.panel_body,("✓ " if g.state.surface.facts.get(step[0],false) else "○ ")+step[1],15)
 for kind in HoldFurnishings.BUILDABLE:
  var id=str(kind)
  g.button(g.panel_body,"Place "+HoldFurnishings.ITEMS[id].title+" · "+HoldFurnishings.cost_text(id),func():start_placement(id))
 g.small_button(g.panel_body,"Move nearby furnishing or chest",move_nearby_furnishing)
 g.small_button(g.panel_body,"Recover nearby placed furnishing",recover_decor)
 g.button(g.panel_body,"Build a house · floors, walls, doors and roofs",func():g.open_panel("house_build"))
 if int(h.level)==0:
  var b=g.button(g.panel_body,"Improve cottage · 12 timber + 8 stone",func():
   if int(h.level)==0 and g.state.afford({"wood":12,"stone":8}):
    g.state.add("wood",-12);g.state.add("stone",-8);h.level=1;g.sound.effect("build");g.save_game();g.open_panel("homestead",false))
  b.disabled=not g.state.afford({"wood":12,"stone":8})
 else:g.label(g.panel_body,"A proper freeholder’s hearth: copper roofing, a woven rug and a warm fire.",16,Color("a7d5be"))
 g.label(g.panel_body,"O opens this board on your claim. I opens your pack. E opens nearby chests and doors. Stored resources are never spent remotely.",14)
func lift_panel():
 g.label(g.panel_body,"THE HOLD LIFT",22,Color("edc98a"))
 for destination in ["crownward","hearthward","forgeward"]:
  var id=str(destination)
  g.button(g.panel_body,NAMES[id],func():enter(id,HoldWorldZones.LIFT+Vector2(0,30)))
func guide_panel():
 g.label(g.panel_body,"FOLLOW THE PATHS",22,Color("edc98a"))
 g.label(g.panel_body,"Walk with WASD or arrows, including along the Great Stair. Walk through the outdoor arches, paths and farmhouse thresholds to travel. Doorways also open as you walk into them. Walk north to climb stairs and south to descend. Press E to talk or use a workstation. You are here: "+label()+".",16)
 for text in ["Hearthward: the miners' lodge and your room on the northwestern street, the Copper Kettle, exchange and Ivar’s office.","Crownward (Z +1): take the Great Stair at Hearthward’s northwest wall to the royal gallery.","Forgeward (Z -1): cross Hearthward’s southern gallery bridge, turn east past the family homes, and walk down the Great Stair. Borin’s workshop is on Forgeward’s north street.","The enclosed Royal/Forge service stairs and the hold lift remain useful shortcuts.","King’s Gate opens onto Stonebridge: a wayside hearth, paid bridge orders, fishing and a northern mine staging yard. Follow the south path into Pinewood, or cross the bridge for Greenhearth and your claim.","Greenhearth: lease four permanent garden plots at the farm board; bring your field tools, seed and water. Local boards pay for real deliveries once each workday.","Neighbors leave their family hearths for work and the Copper Kettle. You can follow them through doors and between wards.","Your claim: home beside the mine, founding stones, workshop and launchyard. O builds your house; roofs and upper floors use real Z-levels. Walk along built stairs. On ladders, E climbs and Shift+E descends."]:
  g.label(g.panel_body,text,16)
 g.label(g.panel_body,"G is a guide, not a travel screen. Every doorway takes you to a connected local area. J keeps your existing quests.",14)
func chop(dt:float):
 cut_approach=false
 HoldForestry.ensure(g.state)
 if Input.get_vector("left","right","up","down")!=Vector2.ZERO or g.hotbar.blocked_work() or g.tool!=2 or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):cut_clock=0;cut_target=-1;return
 var aim=g.get_global_mouse_position()+g.camera;var best=-1;var dist=80.0
 for i in TREES.size():
  if g.state.road_trees[i]<=0 and HoldForestry.logs(g.state,i)<=0:continue
  var d = aim.distance_to(tree_site(i) - Vector2(0, 25))
  if d < dist and g.player.distance_to(tree_site(i)) < 105: dist = d;best = i
 if best<0:cut_clock=0;return
 if best!=cut_target:cut_clock=0;cut_target=best;cut_struck=false
 g.face = 1 if tree_site(best).x > g.player.x else -1
 var stance = tree_site(best) + Vector2( - g.face * 32, -6)
 if Input.get_vector("left","right","up","down")==Vector2.ZERO and g.player.distance_to(stance)>3:
  var step=g.player.move_toward(stance,150*dt)
  if walkable(step):
   direction=(stance-g.player).normalized();HoldDrawnLocomotion.advance(g,g.player.distance_to(step),"wood");g.player=step;g.walking_pose=true;cut_approach=true
  cut_clock=0;cut_struck=false;return
 cut_clock+=dt*HoldWorkEnergy.speed(g.state)
 if cut_clock>=.64:cut_clock=fmod(cut_clock,.64);cut_struck=false
 if cut_clock<.35 or cut_struck:return
 cut_struck=true;cut_flash=.16
 var is_log=g.state.road_trees[best]<=0
 if is_log:
  if HoldForestry.fall_age(g.state,best)<HoldForestry.FALL_TIME:return
  g.state.forestry.logs[str(best)]=HoldForestry.logs(g.state,best)-1
 else:
  g.state.road_trees[best]-=1
  if g.state.road_trees[best]==0:
   g.state.forestry.logs[str(best)]=3;g.state.forestry.fell_at[str(best)]=g.state.elapsed;g.state.forestry.direction[str(best)]=g.face
 if is_log or g.state.road_trees[best] == 0: g.handworks.spawn("log", tree_site(best) + Vector2(24, 24), 2, "pine:" + str(best));g.handworks.award("forester")
 else:g.state.add("wood",2)
 HoldWorkEnergy.spend(g.state,.12)
 HoldOnboarding.fact(g.state,"woodcut",2);g.sound.effect("wood",-14)
 g.notify(("Raw log freed · E lifts it. " if is_log or g.state.road_trees[best]==0 else "+2 timber · ")+("Chop the fallen trunk for more." if g.state.road_trees[best]<=0 else "The cut is deepening."))
func hud():
 g.objectives.visible=false
 if HoldFirstVisit99.lodge_intro(g.state) and HoldFirstVisit99.data(g.state).get("guided",false) and g.panel_id=="":
  g.objectives.text=HoldFirstVisit99.goal(g);g.objectives.visible=g.objectives.text!=""
 if HoldInvasion131.eligible(g.state) and g.panel_id=="":g.objectives.text=HoldInvasion131.goal(g);g.objectives.visible=true
 g.hud.text=("THANE · " if HoldInvasion131.eligible(g.state) and HoldInvasion131.data(g.state).thane else "")+label().to_upper()+"   %d CROWNS" % g.state.money
 if g.panel_id=="":
  var p=nearest()
  g.footer.text=("LMB move " if not moving_furnishing.is_empty() else "LMB place ")+placing+" · Right click cancel" if placing!="" else ((stair_hint(p) if walk_stair(p) else ("Walk through · " if roads.is_link(p.action) else "E · ")+p.name) if not p.is_empty() else "WASD walk   E interact   I pack   G directions   J journal")
  if p.is_empty() and placing=="" and area=="trail" and HoldFrontier103.active(g.state) and g.player.distance_to(HoldGreatClaim102.EAST_WALK[0])<64:
   g.footer.text="West path · Town Ledger      Southeast path · Pinewood"
  if placing == "" and CartBank.active(g) and CartBank.AREA.grow(42).has_point(g.player) and g.tool == 1: g.footer.text = "Shovel · Click nearby turf to cut the bank · O cottage grounds"
  if placing.begins_with("bank:"): g.footer.text = CartBank.JOBS[placing.trim_prefix("bank:")] + " · Click a nearby shoulder · Right click to finish"
  if placing.begins_with("yard:"):g.footer.text=HoldClaimYard.LABELS[placing.trim_prefix("yard:")]+" · LMB apply · Right click to finish"
  if g.fieldwork.prompt()!="" and placing=="":g.footer.text=g.fieldwork.prompt()
  if g.handworks.prompt()!="" and placing=="":g.footer.text=g.handworks.prompt()
  if HoldForge147.active(g):
   var fixture=HoldForge147.target(g,p)
   if not fixture.is_empty():g.footer.text="E · "+str(fixture.name)
  if g.notice_time>0:g.footer.text=g.notice
  if g.handworks.busy_hands() and g.notice_time<=0:g.footer.text=g.handworks.prompt()
func draw():
 house.begin_draw()
 draw_world()
 house.end_draw()
func draw_world():
 var cam=g.camera.round();g.draw_set_transform(-cam)
 var interaction_points=points()
 var near=nearest_from(interaction_points)
 if area in ["hearthward","crownward","forgeward"]:
  HoldWardDesign.backdrop(g,area)
  world.draw_neighbors()
  world.draw_ground()
  for link in HoldTerraces.links(area):HoldTerraces.draw_connection(world,link,area)
 elif area=="claim" and house.view.inside():g.draw_rect(Rect2(cam,Vector2(960,600)),Color("172325"))
 elif room():draw_room()
 else:draw_outdoors()
 if area=="claim" and house.level()>0 and not house.view.inside():g.draw_rect(Rect2(Vector2.ZERO,SIZE),Color(.02,.06,.08,.5))
 house.floor_draw()
 if not house.view.inside():HoldClaim127.draw(g)
 var objects=[]
 if area=="trail":
  objects.append({"kind":"bridge_rail","p":HoldWorldZones.BRIDGE_FRONT})
  if HoldRestoration139.complete(g.state):
   objects.append({"kind":"bridge_rail","p":HoldWorldZones.BRIDGE_FRONT-Vector2(0,200)})
 if HoldWorldZones.ward(area):
  objects.append_array(world.buildings());objects.append_array(world.people());objects.append_array(world.landmarks())
  objects.append_array(world.neighbor_stair_people())
  objects.append_array(world.street_furnishings())
 if room():objects.append_array(world.room_objects())
 if is_instance_valid(g.opening_scene) and g.opening_scene.mode=="audience":objects.append({"p":g.opening_scene.ivar_p,"kind":"royal_guide"})
 if room():objects.append_array(world.routines.people(area,g.state.elapsed))
 if area in ["claim","pinewood"] and house.level()==0:objects.append(world.furn("desk",740 if area=="claim" else 300,780 if area=="claim" else 790))
 if area in ["claim","trail"] and not house.view.inside():
  g.draw_set_transform( - cam)
  objects.append_array(world.exterior_objects())
 if area=="claim" or architecture.interior():
  var map=house.tiles()
  for k in map:
   if map[k].get("wall","")!="" and house.view.wall_visible(house.coords(k)):objects.append({"p":house.center(house.coords(k))+Vector2(0,20),"kind":"wall","c":house.coords(k)})
 for c in g.state.surface.chests.values():
  if house.local(c):objects.append({"p":Vector2(c.x,c.y),"kind":"chest_open" if g.panel_id=="storage" and c==g.state.surface.chests.get(selected_chest,{}) else "chest"})
 for d in g.state.surface.decor:
  if house.local(d):
   objects.append({"p":Vector2(d.x,d.y),"kind":d.kind,"sort_y":float(d.y)+float(HoldFurnishings.ITEMS.get(d.kind,{}).get("sort_offset",0))})
 if HoldForge147.active(g):
  var fixtures=HoldForge147.props(g)
  objects.append_array(fixtures)
  var smith={"p":HoldForge147.BORIN,"kind":"npc","id":"borin"}
  if HoldForge147.first_firing(g):
   for fixture in fixtures:
    if fixture.kind=="forge148_bellows":
     smith.p=fixture.p+HoldForge147.Layout.data.bellows_smith
     smith.at_bellows=fixture.p
     break
  if smith.has("at_bellows") or HoldForge147.has_anvil(g):objects.append(smith)
 if room() and not area.begins_with("home:") and area!="room:training":
  if area==HoldFrontier103.lodge(g.state):objects.append_array(HoldWorkerLodge100.people(g))
  var host=HoldInteriors.ROOMS.get(g.room_id,{}).get("host","")
  if host!="" and g.state.active_site=="hold":objects.append({"p":HoldRoyalStage.current(g).p if host=="eirik" else Vector2(620,410),"kind":"npc","id":host})
  if g.room_id=="tavern":
   var guests=HoldNpcPresence.tavern_guests(g.state)
   for i in mini(3,guests.size()):objects.append({"p":Vector2(270+i*170,550),"kind":"npc","id":guests[i]})
 if area=="claim" and house.level()==0:
  var index=0
  for id in g.state.outpost.get("crew",{}):
   objects.append({"p":Vector2(1040+index*75,850),"kind":"npc","id":id});index+=1
 if area=="hearthward" and HoldAnniversary.ensure(g.state).complete:
  g.draw_set_transform(-cam);HoldAnniversary.station(g,HoldWorldZones.door(10),g.clock)
 if area=="pinewood":
  for i in TREES.size(): objects.append({"p": tree_site(i), "kind": "tree", "i": i})
 objects.append_array(roads.buildings(area))
 if house.level()==0:objects.append_array(architecture.objects(area))
 if not room():objects.append_array(roads.furnishings(area))
 objects.append_array(Headworks.objects(g))
 objects.append_array(roads.people(area))
 objects.append_array(HoldEstateWorkers.objects(g))
 objects.append_array(g.fight.objects())
 objects.append_array(HoldInvasion131.objects(g))
 if HoldInvasion131.active(g.state) and HoldWorldZones.ward(area):objects=objects.filter(func(o):return o.kind!="citizen")
 objects.append_array(HoldClaimYard.sprites(g))
 objects.append_array(CartBank.extra_objects(g))
 objects.append_array(g.handworks.objects())
 objects.append_array(g.fieldwork.objects())
 if g.opening_scene is HoldArrivalEscort:objects.append({"p":g.opening_scene.guide,"kind":"escort"})
 # Stair treads are floor, not an upright prop drawn over a climbing Dwarf.
 for o in objects:
  if o.kind=="landmark" and o.art in [1,2]:o.sort_y=o.p.y-125
  elif o.kind=="building":o.sort_y=HoldWorldZones.building_footprint(o).end.y
 if g.opening_scene is HoldThaneScene131:
  objects=objects.filter(func(o):return str(o.get("id",""))!="eirik" and not g.opening_scene.cast.any(func(a):return a.id==str(o.get("interaction",o.get("id","")))))
  objects.append_array(g.opening_scene.objects())
 elif g.opening_scene is HoldClaimScene127:
  objects=objects.filter(func(o):return not g.opening_scene.cast.any(func(a):return a.id==str(o.get("interaction",o.get("id","")))))
  objects.append_array(g.opening_scene.objects())
 if g.opening_scene is HoldFriendScene130:
  objects=objects.filter(func(o):return not g.opening_scene.hide_object(o))
  objects.append_array(g.opening_scene.objects())
 if area=="claim":
  objects=objects.filter(func(o):return house.view.visible(o.p) or (o.kind=="wall" and house.view.visible_cell(o.c)))
  objects.append_array(house.view.exterior_objects())
 objects.append({"p":g.player,"kind":"player"});objects.sort_custom(func(a,b):return a.get("sort_y",a.p.y)<b.get("sort_y",b.p.y))
 var restored_pick=HoldForge147.display_position(g)
 for o in objects:
  g.draw_set_transform(-cam)
  if o.kind == "headworks": Headworks.paint(g, o)
  elif o.kind=="bridge_rail":world.draw_bridge_rail(o.p)
  elif o.kind == "building": world.draw_building(o)
  elif o.kind=="mine_entrance":HoldMineEntrance.draw(g,o.p)
  elif o.kind=="landmark":world.draw_landmark(o)
  elif o.kind=="furnishing":
   world.draw_furnishing(o);HoldCalendar.decorate(g,o)
   if o.has("forge_stock"):HoldForge147.draw_stock(g,o)
   else:HoldLivingForges148.stock(g,o.p,o.furnishing)
  elif o.kind=="forge147_furnace":HoldForge147.draw_furnace(g,o.p)
  elif o.kind=="forge148_bellows":HoldLivingForges148.bellows(g,o.p)
  elif o.kind=="royal_prop":HoldRoyalStage.draw_prop(g,o,g.clock)
  elif o.kind=="royal_guide":
   HoldDrawnAnimation.paint(g,o.p-cam,g.state.npc("ivar"),Vector2.UP,false,0,.85,-cam)
  elif o.kind=="citizen":
   world.draw_citizen(o)
   if not o.get("freight162",{}).is_empty():HoldEstateFreight.draw_load(g,o.p)
  elif o.kind=="fighter":g.fight.draw_enemy(o.enemy)
  elif o.kind=="escort":g.opening_scene.draw_guide()
  elif o.kind=="invasion_person131":HoldInvasion131.draw_person(g,o)
  elif o.kind=="thane_gate131":g.opening_scene.draw_gate()
  elif o.kind=="thane_king131":g.opening_scene.draw_royal()
  elif o.kind=="thane_troll131":HoldEnemyRoster.draw(g,g.opening_scene.foes[o.index])
  elif o.kind in ["claim_actor127","friend_actor130","thane_actor131"]:g.opening_scene.draw_actor(o.index)
  elif o.kind=="friend_prop130":g.opening_scene.draw_prop()
  elif o.kind == "bank_face":
   CartBank.bank_face(g)
   if bank_contact: CartBank.chips(g, bank_strip, bank_job, bank_time)
  elif o.kind == "rolling_cart": CartBank.cart_art(g, o.facility, g.player)
  elif o.kind == "bank_alder": CartBank.draw_alder(g, bank_fall, bank_time if bank_job == "alder" else 0.0)
  elif o.kind=="yard_landmark":HoldClaimYard.sprite(g,o.texture,o.p,o.width)
  elif o.kind=="garden":g.fieldwork.draw_bed(o.bed)
  elif o.kind=="handwork":g.handworks.draw_object(o)
  elif o.kind=="player":actor(o.p,g.state.appearance,g.walking_pose,g.face,g.gait_clock)
  elif o.kind=="npc":
   if o.id=="eirik":HoldRoyalStage.draw_actor(g,HoldRoyalStage.current(g))
   elif o.has("at_bellows"):
    HoldLivingForges148.draw_bellows_smith(g,o.at_bellows)
   elif o.id=="borin" and (g.room_id=="forge" or HoldForge147.active(g)):
    A.draw_offset=-cam;HoldNpcActivity.smith(g,o.p,g.clock,g.state.opening>=2,false);A.draw_offset=Vector2.ZERO
   elif g.room_id=="tavern":
    A.draw_offset=-cam;HoldNpcActivity.social(g,o.p,g.clock+(0 if o.id=="hedrik" else posmod(hash(o.id),11)),-1,g.state.npc(o.id),true);A.draw_offset=Vector2.ZERO
   else:actor(o.p,g.state.npc(o.id),false,-1,g.clock)
   g.draw_set_transform(-cam);
  elif o.kind=="house_exterior189":HoldHouseArt189.exterior(house,o.group)
  elif o.kind=="wall":house.wall_draw(o.c)
  elif o.kind=="tree":draw_fir(o.p,int(o.i))
  elif o.kind=="hearth" and HoldForge147.active(g) and g.state.opening<2:
   var spec=HoldFurnishings.geometry("hearth")
   g.draw_texture_rect_region(HoldFurnishings.ATLAS,HoldFurnishings.silhouette("hearth",o.p),HoldFurnishings.CROPS[spec.art],Color(.22,.25,.28))
  else:
   furniture(o.p,o.kind)
   HoldLivingForges148.stock(g,o.p,o.kind)
  if o.p==restored_pick:HoldForge147.draw_display(g,o.p)
 if g.handworks.working:
  var station=g.handworks.facility()
  if not station.is_empty() and not station.job.is_empty():
   HoldDrawnAnimation.work_foreground(g,g.player,g.state.appearance,g.handworks.work_direction(station),.85,-cam,"saw" if station.kind=="saw" else "hammer",fmod(float(station.job.progress),.42)/.42)
 g.draw_set_transform(-cam)
 house.roof_draw()
 HoldCalendar.lighting(g,objects)
 HoldWardDesign.motion(g)
 HoldInvasion131.draw_ground(g)
 if g.opening_scene is HoldQuestScene181 or g.opening_scene is HoldArrivalEscort or g.opening_scene is HoldClaimScene127 or g.opening_scene is HoldFriendScene130 or (g.opening_scene is HoldOpeningScene and g.opening_scene.mode=="frontier_arrival"):
  g.draw_set_transform(Vector2.ZERO);A.draw_offset=Vector2.ZERO;return
 if area not in ["hearthward","crownward","forgeward"] and not room():
  for point in interaction_points:
   if roads.is_link(point.action) or point.action.begins_with("road_folk:") or point.action in ["road_order","great_claim102"]:continue
   if point.action.begins_with("chest:") or point.action.begins_with("talk:") or point.action.begins_with("house:") or point.action in ["house_rest","house_up","house_down"]:continue
   signpost(point.p,point.name)
 if g.panel_id=="" and not near.is_empty() and not walk_stair(near) and not roads.is_link(near.action) and not near.action.begins_with("road_folk:") and not str(near.action).begins_with("talk:") and not str(near.action).begins_with("citizen:") and not str(near.action).begins_with("resident:") and not str(near.action).begins_with("terrace:") and not g.handworks.busy_hands() and g.handworks.facility().is_empty():
  # One small object-local keycap replaces the ground-radius interaction ring.
  var offset=Vector2(-94,-25) if near.action=="leave" else Vector2(28,-28)
  var r=Rect2(near.p+offset,Vector2(20,20))
  g.draw_style_box(world.stone_style(Color("19383c")),r)
  A.text(g,r.position+Vector2(6,15),"E",12,Color("ead4a0"))
 if g.ui.visible and g.panel_id=="" and placing=="":
  var marker=HoldFirstVisit99.morning_marker(g)
  if not marker.is_empty():
   var target:Vector2=marker.p
   var anchor=(target-Vector2(0,marker.get("lift",40))).clamp(cam+Vector2(80,136),cam+Vector2(880,456))
   var direction=anchor.direction_to(target)
   var tip=anchor+direction*18
   var side=direction.orthogonal()*5
   A.poly(g,[tip+direction*7,tip+side,tip-side],A.GOLD)
   plaque(anchor,marker.label)
 house.preview()
 architecture.preview()
 if placing.begins_with("bank:"):
  var i = CartBank.target(g.world_mouse())
  if i >= 0: HoldBuildPreview.outline(g, Rect2(CartBank.center(i) - Vector2(16, 28), Vector2(32, 54)), CartBank.reason(g, i, placing.trim_prefix("bank:")) == "")
 elif placing.begins_with("yard:"): HoldClaimYard.preview(g, placing.trim_prefix("yard:"))
 elif placing!="" and not placing.begins_with("house:") and not placing.begins_with("blueprint:"):
  var p=snap_furnishing(g.get_global_mouse_position()+g.camera)
  if can_furnish():HoldBuildPreview.world_grid(self,FURNITURE_GRID,p)
  var ok=furniture_ready(p,placing);var tint=HoldBuildPreview.color(ok)
  HoldFurnishings.draw(g,p,placing,Color(tint,.65))
  HoldBuildPreview.outline(g,HoldFurnishings.footprint(placing,p),ok)
 g.draw_set_transform(Vector2.ZERO);A.draw_offset=Vector2.ZERO
 if not g.ui.visible: return
 g.draw_rect(Rect2(0,0,960,48),Color(.06,.14,.18,.94));g.draw_line(Vector2(20,47),Vector2(940,47),Color("6e796b"))
 g.draw_rect(Rect2(0,498,960,42),Color("10232d"))
 world.speech_overlay()
 g.handworks.overlay()
 g.fieldwork.draw()
 g.hearth.draw_table()
 g.fight.overlay()
 if rest_time>0:
  g.draw_rect(Rect2(0,74,960,424),Color(.04,.08,.10,sin(rest_elapsed/1.4*PI)*.6))
  A.text(g,Vector2(340,300),"A moment by your own hearth…",18,Color("efcf95"))
 if g.panel_id!="":g.draw_rect(Rect2(0,0,960,540),Color(.02,.04,.055,.48))
func actor(p:Vector2,profile:Dictionary,walking:bool,face:int,time:float):
 var is_player=p==g.player
 if is_player and g.fight.enabled() and g.combat.armed:
  g.fight.draw_player(p,.85,-g.camera.round());return
 if is_player:p=g.handworks.work_pose()
 if CartBank.active(g): p.y -= CartBank.elevation(CartBank.data(g), p)
 var cam=g.camera.round()
 g.draw_set_transform(p-cam,0,Vector2(1,.3));g.draw_circle(Vector2.ZERO,19,Color(0,0,0,.3))
 var look=profile.duplicate();look.air_pose=0
 var aim=direction if is_player else Vector2(face,.45)
 var action=-1.0
 if is_player and cut_target >= 0 and not cut_approach: aim = (tree_site(cut_target) - p).normalized();action = clampf(cut_clock / 0.64, 0, 1)
 elif is_player and house.impact>0:aim=(house.contact-p).normalized();action=1-house.impact/.24
 if is_player and g.handworks.working:
  var station=g.handworks.facility()
  if not station.is_empty() and not station.job.is_empty():aim=g.handworks.work_direction(station);action=fmod(float(station.job.progress),.42)/.42
 var animation=""
 if is_player:
  if cut_target>=0 and not cut_approach:animation="axe"
  elif house.impact>0:animation="hammer"
  elif g.handworks.working:
   var station=g.handworks.facility();animation="saw" if not station.is_empty() and station.kind=="saw" else "hammer"
  elif g.handworks.carry_action()!="":
   animation=g.handworks.drawn_carry();action=g.handworks.carry_phase();aim=g.handworks.carry_direction(aim)
  elif g.handworks.pushing():animation="push"
 if is_player and g.fieldwork.action!="":animation="" if g.fieldwork.moving else g.fieldwork.action;action=g.fieldwork.animation_phase();aim=direction
 if is_player and g.claim_work127>=0 and Input.is_action_pressed("interact"):animation="hammer";action=fmod(g.claim_time127,.42)/.42;aim=Vector2.UP
 if is_player and bank_time > 0:
  animation = "axe" if bank_job == "alder" else "hammer" if bank_job == "dress" else "shovel";action = 1 - bank_time / 0.66;aim = direction
 if animation in ["plant","tend"]:animation="hoe"
 if is_player and animation=="" and action<0 and rest_time<=0 and not is_instance_valid(g.opening_scene):animation=g.hotbar.pose()
 if animation == "push" and CartBank.active(g):
  var cart = g.handworks.attached()
  if cart.get("kind", "") == "cart":
   aim = CartBank.heading(cart)
   if absf(aim.y) > 0.52:
    aim = Vector2.DOWN if aim.y > 0 else Vector2.UP
    animation = "";p += aim * 2
 if is_player and arrival_left>0 and not walking and HoldWholeFrames.Stride.GROUPS.has(animation):
  # Finish the half-step on the next painted contact, anchored at the stopped sole.
  var half_step=HoldWholeFrames.CYCLE*.5
  var plant=ceilf(arrival_gait/half_step)*half_step
  time=lerpf(arrival_gait,plant,1-arrival_left/ARRIVAL_DURATION)
  walking=true
 HoldDrawnAnimation.paint(g,p-cam,look,aim,walking,time,.85,-cam,animation,maxf(0,action))
 g.draw_set_transform(-cam)
 if is_player:
  g.handworks.carried(p)
  if cut_flash>0 and cut_target>=0:
   var target = tree_site(cut_target) - Vector2(0, 18)
   for i in 7:g.draw_circle(target+Vector2.from_angle(i*.9)*(8+(.16-cut_flash)*90),2,Color("d7b079"))
func plaque(p:Vector2,text:String):
 var width=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+18
 var style=StyleBoxFlat.new();style.bg_color=Color(.06,.13,.16,.9);style.border_color=Color("9b885e");style.set_border_width_all(1);style.set_corner_radius_all(3)
 g.draw_style_box(style,Rect2(p-Vector2(width/2,17),Vector2(width,24)))
 A.text(g,p-Vector2(width/2-9,0),text,13,Color("ead4a0"))
func signpost(p:Vector2,text:String):
 HoldFurnishings.draw(g,p+Vector2(-48,4),"signpost")
func prop(p:Vector2,index:int,width:float):
 var cell=Vector2(PROPS.get_width()/3.0,PROPS.get_height()/2.0)
 g.draw_texture_rect_region(PROPS,Rect2(p-Vector2(width/2,width*.94),Vector2(width,width)),Rect2(Vector2(index%3,index/3)*cell,cell))
func furniture(p:Vector2,kind:String):
 world.draw_furnishing(world.furn(kind,p.x,p.y))
func draw_outdoors():
 world.tile(2,Rect2(Vector2.ZERO,size()),200,Color("adb99e"))
 for edge in [Rect2(0,0,1880,200),Rect2(0,200,80,880),Rect2(1800,200,80,880),Rect2(0,970,1880,110)]:
  if area == "pinewood" and edge.position.y == 970 and g.state.forestry.has("pinewood_plan"): continue
  if area=="greenfields" and edge.position.y==0:continue
  if area in ["pinewood","claim"] and edge.position==Vector2(0,200):continue
  if area in ["trail","claim"] and edge.position.x==1800:continue
  world.tile(3,edge,180,Color("bac1ae"))
 if area=="claim":
  # Natural edges follow the expanded L-shaped grounds, including the river bend.
  for edge in [Rect2(1880,0,1720,200),Rect2(3490,200,110,2000),Rect2(1900,2060,1590,140),Rect2(0,1080,1900,1120)]:world.tile(3,edge,180,Color("bac1ae"))
 var paths=[PackedVector2Array([Vector2(0,790),Vector2(500,690),Vector2(960,690),Vector2(1650,790)]),PackedVector2Array([Vector2(500,690),Vector2(500,440)]),PackedVector2Array([Vector2(960,690),Vector2(1280,345)])] if area=="claim" else [PackedVector2Array([Vector2(180,650),Vector2(700,690),Vector2(1100,700),Vector2(1650,700)]),PackedVector2Array([Vector2(700,690),Vector2(950,300)]),PackedVector2Array([Vector2(700,690),Vector2(470,920)])]
 var authored_paths = roads.roads(area)
 if not authored_paths.is_empty(): paths = authored_paths
 if area in ["claim", "trail"]: paths = HoldMineEntrance.connect_approach(paths, HoldMineEntrance.position(area))
 var pinewood = g.state.forestry.get("pinewood_plan", {})
 if area == "pinewood" and not ground_cache.has(area): ground_cache[area] = HoldRoads.Pinewood.road_texture(pinewood,paths,g.state.seed_value)
 if not ground_cache.has(area):
  var img=Image.create(940,540,false,Image.FORMAT_RGBA8)
  var noise=FastNoiseLite.new();noise.seed=g.state.seed_value;noise.frequency=.023
  for y in 540:
   for x in 940:
    var p=Vector2(x*2,y*2);var dist=10000.0
    for path in paths:
     for j in path.size()-1:dist=minf(dist,p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[j],path[j+1])))
    var n=noise.get_noise_2d(p.x,p.y);var grain=HoldTerrainView.grain(x,y)
    if dist<48+n*11:
     var color=Color("8e7955").lerp(Color("bcaa7d"),.4+n*.25+grain*.22)
     color.a=1-smoothstep(24+n*9,48+n*11,dist);img.set_pixel(x,y,color)
  ground_cache[area]=ImageTexture.create_from_image(img)
 if area=="trail":world.draw_river()
 g.draw_texture_rect(ground_cache[area],Rect2(Vector2.ZERO,SIZE),false)
 if area=="trail":world.draw_bridge()
 HoldRestoration139.draw(g)
 HoldFrontier103.draw_ground(g)
 if area=="claim":
  if HoldTimberWing.seeded(g):
   HoldClaimYard.ground(g,world.view_camera())
   CartBank.ground(g)
   preload("res://assets/timber_wing/claim_path.gd").draw(g,world.view_camera())
  else:
   world.tile(0,Rect2(1780,560,800,80),100,Color("b8b29a"))
   world.tile(0,Rect2(2480,560,80,1370),100,Color("b8b29a"))
 draw_forest_edge()
 if area=="claim" and not HoldFrontier103.active(g.state):
  var upgraded=int(g.state.surface.homes[g.state.claim_id].level)>0

  prop(Vector2(395,560),4,120);prop(Vector2(595,560),4,120)
  for i in 4:prop(Vector2(880+i*42,695),5,40)
 elif area=="pinewood":
  if not pinewood.is_empty():
   for i in 8:
    var y = 1016 + sin(i * 2.6 + int(pinewood.seed) % 9) * 16
    g.draw_texture_rect(HoldRoads.Pinewood.DUFF, Rect2(i * 246 - 40, y - 37, 300, 97), false, Color(0.69, 0.76, 0.61, 0.86))
   HoldRoads.Pinewood.draw_ground(g, pinewood)
   Headworks.watercourse(g)

 g.hearth.draw_water()
 HoldClaimYard.shore(g)
 roads.ground()

func draw_forest_edge():
 # Tree roots stay beyond the northern walk limit (y=210). The nearer row
 # uses the same silver fir and proportions as the harvestable forest.
 var visible=Rect2(g.camera.round(),Vector2(960,540)).grow(8)
 for row in 2:
  var spacing=112 if row==0 else 155
  for i in range(floori((visible.position.x-100)/spacing),ceili((visible.end.x+100)/spacing)+1):
   var variation=posmod(hash(Vector2i(i,row)),31)
   var foot=Vector2(i*spacing+variation,126+row*64+variation*.42)
   var height=157+row*62+variation
   var tree=Rect2(foot-Vector2(height*.40,height*.94),Vector2(height*.80,height))
   if visible.intersects(tree):
    g.draw_texture_rect(FIR,tree,false,Color("859c93") if row==0 else Color("b2c1a7"))

func mine_arch(p:Vector2):
 g.draw_rect(Rect2(p-Vector2(100,120),Vector2(200,125)),Color("64716d"))
 g.draw_rect(Rect2(p-Vector2(65,90),Vector2(130,90)),Color("172b31"))
 for x in [-81,81]:
  g.draw_line(p+Vector2(x,0),p+Vector2(x,-120),Color("aa986d"),16);furniture(p+Vector2(x,-8),"lamp")
 g.draw_line(p+Vector2(-95,-120),p+Vector2(95,-120),Color("ac9667"),15)
 for x in [-32,32]:g.draw_line(p+Vector2(x,10),p+Vector2(x,70),Color("829391"),3)
func draw_fir(p:Vector2,i:int):
 var scale_factor = 1.0
 if g.state.forestry.has("pinewood_plan"):
  scale_factor = 0.87 + posmod(i * 67 + int(p.x) * 7 + int(p.y), 27) * 0.01
 var tree_rect = Rect2(Vector2(-95, -220) * scale_factor, Vector2(190, 235) * scale_factor)
 if g.state.road_trees[i]>0:
  var fade=.35 if g.player.y<p.y and absf(g.player.x-p.x)<80 and p.y-g.player.y<190 else 1.0
  var sway = 0.006 * sin(g.clock * 1.2 + i * 1.77) if g.state.forestry.has("pinewood_plan") else 0.0
  g.draw_set_transform(p - g.camera.round(), sway)
  g.draw_texture_rect(FIR, tree_rect, false, Color(1, 1, 1, fade))
  g.draw_set_transform( - g.camera.round())
  g.draw_line(p-Vector2(12,25),p+Vector2(12,-25),Color("e9c583"),3)
 else:
  var age=HoldForestry.fall_age(g.state,i)
  if age<HoldForestry.FALL_TIME:
   var angle=pow(clampf(age/HoldForestry.FALL_TIME,0,1),1.8)*PI*.48*HoldForestry.direction(g.state,i)
   g.draw_set_transform(p-g.camera.round(),angle)
   g.draw_texture_rect(FIR, tree_rect, false)
   g.draw_set_transform(-g.camera.round())
  # Keep the actual fir bark at its rooted position after the crown falls.
  g.draw_texture_rect_region(FIR,Rect2(p+Vector2(-16,-8),Vector2(32,17)),Rect2(340,1360,370,140))
  g.draw_set_transform(p+Vector2(0,-7)-g.camera.round(),0,Vector2(1,.35))
  g.draw_circle(Vector2.ZERO,10,Color("b28a59"));g.draw_arc(Vector2.ZERO,7,0,TAU,20,Color("775331"),1)
  g.draw_set_transform(-g.camera.round())
  var remaining=HoldForestry.logs(g.state,i)
  if age>=HoldForestry.FALL_TIME and remaining>0:g.handworks.raw_sprite({"kind":"log"},p+Vector2(0,9),36+remaining*5)
func draw_room():
 world.draw_room_floor()
 return

