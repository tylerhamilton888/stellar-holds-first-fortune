extends "res://tests/mining55.gd"
# Replay walking and E through the real portals. Route planning only supplies
# input directions. A collision or missed doorway fails the trip.
func step_to(point:Vector2)->bool:
 var zone=g.zone;var area=g.surface.area
 for attempt in 160:
  var delta:Vector2=point-g.player
  if delta.length()<2:return true
  var axis=delta.normalized()
  for pair in [["left",-axis.x],["right",axis.x],["up",-axis.y],["down",axis.y]]:
   if pair[1]>.001:Input.action_press(pair[0],pair[1])
   else:Input.action_release(pair[0])
  var old=g.player;var dt=minf(.055,delta.length()/150)
  if zone=="mine":g.deep.move(dt);HoldFirstVisit99.tick(g)
  else:g.surface.move(dt)
  for a in ["left","right","up","down"]:Input.action_release(a)
  if g.zone!=zone or g.surface.area!=area:return true
  if old.distance_to(g.player)<.01:break
 return false

func walk(point:Vector2)->bool:
 var start:Vector2=g.player
 var grid=AStarGrid2D.new();grid.cell_size=Vector2(12,12);grid.offset=start
 var end=Vector2i(((point-start)/12).round())
 grid.region=Rect2i(Vector2i(mini(0,end.x)-28,mini(0,end.y)-28),Vector2i(absi(end.x)+57,absi(end.y)+57))
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var solids:Array=[] if g.zone=="mine" else g.surface.obstacles()
 for y in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var cell=Vector2i(x,y);var p=grid.get_point_position(cell);var blocked=false
   if g.zone=="mine":blocked=g.deep.world.solid(p)
   else:
    if g.surface.area=="trail":blocked=not Rect2(90,210,1700,750).has_point(p) or (p.x>1170 and p.x<1300 and (p.y<665 or p.y>735))
    elif g.surface.area=="claim":blocked=not g.surface.claim_ground(p)
    else:blocked=not HoldRoomLayout.bounds(g.surface.area).has_point(p)
    if not blocked:
     for rect in solids:
      if rect.grow(10).has_point(p):blocked=true;break
   if blocked:grid.set_point_solid(cell)
 grid.set_point_solid(Vector2i.ZERO,false)
 var path=grid.get_point_path(Vector2i.ZERO,end)
 if path.is_empty():
  var near=grid.get_id_path(Vector2i.ZERO,end,true)
  check(false,"No path to "+str(point)+" from "+str(start)+"; nearest "+str(grid.get_point_position(near[-1]) if not near.is_empty() else start)+" target blocked "+str(grid.is_point_solid(end)));return false
 for p in path:
  if not step_to(p):check(false,"Blocked en route to "+str(point)+" at "+str(g.player));return false
 var arrived=step_to(point);check(arrived,"Walk to "+str(point));return arrived

func door(target:String)->bool:
 for link in g.surface.roads.links(g.surface.area):
  if link.target!=target:continue
  if not walk(link.p-link.normal*35):return false
  step_to(link.p+link.normal*4)
  var arrived=g.zone=="mine" if target=="mine" else g.surface.area==target
  check(arrived,"Walk through door to "+target);settle();return arrived
 check(false,"Missing doorway to "+target);return false

func paid_shift()->bool:
 if not door("mine"):return false
 if is_instance_valid(g.opening_scene):g.opening_scene.finish();await process_frame
 var s=g.state;var h=g.handworks
 key(KEY_I);g.close_panel()
 # This exposed face is ordinary stone on every new hold's western wall.
 var cell=Vector2i(2,9);var stance=Deepworks.center(cell+Vector2i.RIGHT)
 check(g.deep.world.at(cell)==2,"The western entrance wall exposes ordinary stone")
 if not walk(stance):return false
 g.hotbar.select(0);g.replay_aim=Deepworks.center(cell);await mouse(true)
 for i in 360:
  g.deep.mine(1./60)
  if g.deep.world.at(cell)==0:break
 await mouse(false);g.replay_aim=Vector2.INF
 var raw=h.closest(h.data().loose,65)
 if raw.is_empty():check(false,"Pick frees the stone load");return false
 if not walk(h.pos(raw)):return false
 key(KEY_E)
 check(HoldFirstShift.data(g).accepted and not h.data().carry.is_empty(),"Lifting stone starts work independently of tracking")
 var rack=HoldFirstShift.station(g,"rack");var bench=HoldFirstShift.station(g,"bench")
 if not walk(h.pos(rack)+Vector2(0,40)):return false
 key(KEY_E)
 if not walk(h.pos(bench)+Vector2(0,52)):return false
 var pay=s.money
 key(KEY_E)
 Input.action_press("interact");await frames(240);Input.action_release("interact")
 check(HoldFirstVisit99.data(s).rewarded and s.money==pay+20,"Stonebreaker pays exactly twenty crowns")
 return HoldFirstVisit99.data(s).rewarded

func counter_button(item:String,buy:bool)->bool:
 var before=g.state.count(item)
 for label in g.panel_body.find_children("*","Label",true,false):
  if not label.text.begins_with(HoldData.ITEMS[item].name+" · in pack "):continue
  for option in label.get_parent().find_children("*","Button",true,false):
   if option.text.contains("Buy · " if buy else "Sell · "):
    option.pressed.emit();return g.state.count(item)==before+(1 if buy else -1)
 return false

func play(route:String)->bool:
 g.first_visit_pending=true;g.start_game(false);settle()
 var s=g.state;var q=HoldFirstVisit99.data(s)
 var scene=g.opening_scene
 if route=="skip":scene.finish()
 else:
  for beat in scene.lines.size():scene.age=1;scene.advance()
 await process_frame
 if route!="skip":
  if route=="home":
   await snap("ivar-choices")
   key(KEY_ESCAPE);g.close_panel();key(KEY_J);await snap("journal-choices");g.close_panel();HoldWorkerLodge100.speak(g,0)
  button({"home":"Where’s my cottage","forge":"How’s Borin","pay":"Where could I earn"}[route])
  check(q.focus=="free" and not HoldFirstShift.data(g).accepted,"Asking Ivar leaves all three routes open")
  var buttons=g.panel.find_children("*","Button",true,false)
  await process_frame
  if not buttons.is_empty():g.panel.find_children("*","ScrollContainer",true,false)[0].ensure_control_visible(buttons[-1])
  await snap("ivar-"+route)
  button("Track these directions")
 check(q.focus=={"home":"homestead","forge":"forge","pay":"basics","skip":"free"}[route],"Chosen guide at the south door")
 var marker=HoldFirstVisit99.morning_marker(g)
 if route=="skip":check(marker.is_empty() and g.goal().is_empty(),"Skipping leaves the HUD quiet")
 else:check(marker.p==HoldRoomLayout.exit_point(g.surface.area),"Chosen marker leads to the actual bunkhouse door")
 if not door("trail"):return false
 if route in ["skip","pay"]:
  if not await paid_shift():return false
  key(KEY_J)
  check(g.panel.find_children("*","Button",true,false).any(func(b):return b.text.contains("Track Borin")) and g.panel.find_children("*","Button",true,false).any(func(b):return b.text.contains("Track the cottage")),"Forge and cottage remain discoverable after first pay")
  await snap("paid-"+route);g.close_panel();return true
 if route=="home":
  if not door("claim") or not walk(HoldFrontier103.HOME_DOOR):return false
  check(HoldFrontier103.data(s).home169.visited and not q.rewarded,"Seeing the cottage fulfills the invitation")
  if not walk(Vector2(2300,1140)):return false
  key(KEY_E)
  if not g.surface.house.view.inside():return false
  settle()
  if not walk(HoldFurnishings.bedside(HoldFrontier103.HOME_BED)):return false
  key(KEY_E);check(g.surface.rest_time>0 or g.panel_id!="","The cottage bed offers rest")
  g.close_panel()
  if not walk(HoldFrontier103.HOME_CHEST+Vector2(0,38)):return false
  key(KEY_E);check(g.panel_id=="storage","The family chest opens on the first visit");g.close_panel()
  return true
 var room=HoldFrontier103.room(s,"forge")
 if not door(room) or not walk(HoldForge147.forge_position(g)+HoldForge147.Layout.data.furnace_access):return false
 key(KEY_E);button("Inspect the cold hearth");g.close_panel()
 if not door("trail") or not door(HoldFrontier103.room(s,"watch")) or not walk(Vector2(480,500)):return false
 # Buy the outstanding quantity through the provision counter at its real price.
 key(KEY_E)
 var missing=8-s.count("coal")
 for i in maxi(0,missing):
  while s.money<s.price("coal",true) and s.count("wood")>0:
   if not counter_button("wood",false):break
  if not counter_button("coal",true):check(false,"Buy fuel from watch stores");return false
 g.close_panel()
 if not door("trail") or not walk(HoldGreatClaim102.TOWN_ACCESS):return false
 key(KEY_E)
 button("Contribute 8")
 if HoldLedger137.paid(s,"forge","coal")!=8:check(false,"Ledger accepts the purchased fuel");return false
 g.close_panel()
 if not door(room) or not walk(HoldForge147.forge_position(g)+HoldForge147.Layout.data.furnace_access):return false
 key(KEY_E);button("Relight the communal forge")
 return HoldLedger137.complete(s,"forge")

func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 for route in ["home","pay","skip","forge"]:
  g=load("res://main.tscn").instantiate();g.set_script(ReplayGame);root.add_child(g);g.set_process(false)
  var ok=await play(route);check(ok,"First-choice payoff: "+route)
  g.sound.stop_all();g.queue_free();await process_frame
  if not ok:break
 print("MORNING: ",passed," passed / ",failed," failed")
 quit(1 if failed else 0)
