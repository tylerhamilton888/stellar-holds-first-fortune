extends "res://tests/support/game_fixture.gd"
func run():
 var args=OS.get_cmdline_user_args()
 output=args[0];DirAccess.make_dir_recursive_absolute(output)
 g=load("res://main.tscn").instantiate();root.add_child(g);g.set_process(false);g.skip_arrival=true
 root.focus_exited.disconnect(g.pause_for_focus_loss)
 g.start_game(args[1]=="load");settle()
 if args[1]!="load":
  HoldFirstVisit99.begin(g);settle()
  for item in HoldData.ITEMS:g.state.inventory[item]=10000
  for id in HoldData.RESEARCH:g.state.tech[id]=true
  g.state.camp_stage=3
  g.surface.enter("claim",Vector2(2200,1060));settle()
  g.surface.architecture.selected="cottage"
  var built=false
  for y in range(680,1500,80):
   for x in range(1200,2800,80):
    var door=Vector2(x,y)
    at(door+Vector2(0,70))
    if g.surface.walkable(g.player) and g.surface.architecture.valid(HoldBuildingPlans.instance("cottage",door)):
     built=g.surface.architecture.place(door);break
   if built:break
  check(built,"Established cottage")
  if not built:quit(1);return
  g.save_game()
 var site=g.surface.architecture.data().instances.back()
 g.surface.enter("claim",Vector2(site.x,site.y+70));settle();g.open_panel("homestead")
 await snap("book");g.close_panel()
 g.surface.enter(HoldFrontier103.room(g.state,"survey"));settle()
 g.surface.architecture.stairs(true);settle()
 await snap("archive")
 g.hud.modulate.a=0;await snap("archive-unlabelled");g.hud.modulate.a=1
 if args.size()>2:await review_tasks()
 print("HOLD REVIEW: %d passed / %d failed"%[passed,failed])
 quit(1 if failed else 0)
func ui_key(code:int):
 for down in [true,false]:
  var input=InputEventKey.new();input.keycode=code;input.physical_keycode=code;input.pressed=down
  root.push_input(input,true)
  await process_frame
func find_button(title:String)->Button:
 for candidate in g.panel.find_children("*","Button",true,false):
  if candidate.text==title:return candidate
 return null
func click_control(control:Control):
 var pos=control.get_global_rect().get_center()
 var motion=InputEventMouseMotion.new();motion.position=pos;root.push_input(motion,true)
 for down in [true,false]:
  var input=InputEventMouseButton.new();input.position=pos;input.button_index=MOUSE_BUTTON_LEFT;input.pressed=down
  root.push_input(input,true);await process_frame
func move_to(target:Vector2):
 for axis in [0,1]:
  for step in 320:
   var delta=target[axis]-g.player[axis]
   if absf(delta)<3:break
   var direction=(["right","down"] if delta>0 else ["left","up"])[axis]
   Input.action_press(direction);g.surface.move(.015);Input.action_release(direction)
func review_tasks():
 var a=g.surface.architecture
 var town_floor=HoldFrontier103.room(g.state,"survey")
 var loft=HoldFrontier103.room(g.state,"survey",1)
 g.surface.enter(town_floor);settle()
 var stairs=HoldBuildingPlans.stair_position(town_floor)
 at(stairs+Vector2(0,29))
 Input.action_press("up")
 for step in 160:
  g.surface.move(.018)
  if g.surface.area==loft:break
 Input.action_release("up")
 check(g.surface.area==loft,"Walk upstairs from survey hall")
 var landing=HoldBuildingPlans.stair_position(loft)
 move_to(landing+Vector2(0,-108))
 move_to(landing+Vector2(80,-108))
 move_to(landing+Vector2(80,0))
 var approach=HoldFrontier103.archive_access(g)
 move_to(approach+Vector2(0,12));key(KEY_E)
 check(g.panel_id=="frontier_archive103","Walk to register and interact");g.close_panel()
 move_to(Vector2(landing.x+80,landing.y+23))
 move_to(Vector2(landing.x+80,landing.y-108))
 move_to(landing+Vector2(0,-108))
 Input.action_press("down")
 for step in 160:
  g.surface.move(.018)
  if g.surface.area==town_floor:break
 Input.action_release("down");check(g.surface.area==town_floor,"Leave by stairs")
 var site=a.data().instances.back()
 g.surface.enter("claim",Vector2(site.x,site.y+70));settle();key(KEY_O)
 await process_frame
 check(root.gui_get_focus_owner()==find_button("Build"),"Initial keyboard focus")
 await ui_key(KEY_ENTER)
 check(g.panel_id=="architecture","Keyboard opens Build")
 check(find_button("Choose plan")!=null,"Building plans available")
 if find_button("Choose plan")!=null:find_button("Choose plan").pressed.emit()
 check(g.panel_id=="architecture_plan","Choose a plan")
 g.back_panel();await process_frame;g.back_panel();await process_frame
 check(g.panel_id=="homestead" and root.gui_get_focus_owner()==find_button("Build"),"Return focus to Build")
 await ui_key(KEY_TAB)
 check(root.gui_get_focus_owner()==find_button("Furnish"),"Tab finds Furnish")
 await ui_key(KEY_ENTER)
 check(g.panel_id=="architecture_details","Keyboard opens Furnish")
 var place=find_button("Place")
 if place!=null:place.pressed.emit()
 check(g.surface.placing=="bed","Furnish opens bed, light and storage")
 var laid=false
 for y in range(-80,101,20):
  for x in range(-100,101,20):
   var point=g.surface.snap_furnishing(g.player+Vector2(x,y))
   if g.surface.furniture_valid(point,"bed") and g.surface.placing=="bed":
    laid=g.surface.place(point);break
  if laid:break
 check(laid,"Bed placed")
 g.close_panel();key(KEY_O);await process_frame
 await click_control(find_button("Renovate"))
 check(g.panel_id=="architecture" and a.nearby().id==site.id,"Mouse chooses named renovation target")
 var old=int(site.extend_x);button("Add side bay")
 check(int(site.extend_x)==old+1,"Paid renovation extends correct building")
 g.back_panel();await process_frame
 check(root.gui_get_focus_owner()==find_button("Renovate"),"Mouse return focus to Renovate")
 await click_control(find_button("Household freight"))
 check(g.panel_id=="household_freight" and g.panel.find_children("*","Label",true,false).any(func(l):return l.text=="Freight for the household"),"Freight panel reachable")
