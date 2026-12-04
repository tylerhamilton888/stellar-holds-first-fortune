extends "res://tests/support/game_fixture.gd"
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 g=load("res://main.tscn").instantiate();root.add_child(g);g.set_process(false);g.skip_arrival=true
 g.depth_nav.update(0);await snap("title")
 var entry=false
 for b in g.title_ui.find_children("*","Button",true,false):
  if b.text=="New Game":b.pressed.emit();entry=true;break
 check(entry and g.first_visit_pending and g.panel_id=="save_slots","Title offers the first visit through protected normal save slots")
 g.depth_nav.update(0);await snap("choose-fortune")
 g.state.save_slot=2;g.start_game(false);settle()
 check(HoldFirstVisit99.active(g.state) and not g.state.test_session and g.state.save_slot==2,"First visit creates a normal resumable fortune in the chosen slot")
 check(g.surface.area==HoldFrontier103.lodge(g.state) and g.state.opening==1 and g.state.claim_id=="copper_ridge","First visit starts with the family holding already owned")
 key(KEY_J);button("+ Choose what to do next");button("Follow the paid first shift");g.close_panel()
 g.surface.enter(HoldFrontier103.quarters(g.state));settle()
 check(HoldFirstVisit99.data(g.state).room_seen,"Visiting the existing private quarters records the first morning")
 g.surface.enter("trail",Vector2(950,345));settle();g.surface.action("mine");settle()
 check(not g.depth_nav.explore.enabled and not g.deep.world.solid(g.player),"First shift enters clear mine floor in overhead view")
 check(HoldOnboarding.side_stories(g.state),"Optional local lessons are available without finishing the orientation")
 key(KEY_J);check(g.menu_paused,"Opening journal pauses active play");g.depth_nav.update(0);await snap("first-task");g.close_panel()
 var origin=g.player;g.player+=Vector2(85,0);HoldFirstVisit99.tick(g)
 check(HoldFirstVisit99.step(g.state)==1,"Walking advances the first small task")
 key(KEY_I);g.close_panel();HoldFirstVisit99.tick(g)
 check(HoldFirstVisit99.step(g.state)==2,"Actual pack input advances the inventory task")
 var w=g.deep.world
 # Real excavation, E lifting/stocking and held work, as in the shared worksite acceptance.
 for c in [Vector2i(12,11),Vector2i(13,11)]:
  w.set_cell(c,2)
  for i in 8:
   if w.at(c)!=0:g.deep.hit(c)
 g.player=Vector2(500,460);key(KEY_E);HoldFirstVisit99.tick(g)
 check(HoldFirstVisit99.step(g.state)==3,"Lifting excavated stone completes the first material task")
 g.player=Vector2(260,420);key(KEY_E);HoldFirstVisit99.tick(g)
 check(HoldFirstVisit99.step(g.state)==4,"Actual rack deposit completes stocking")
 var iron=g.state.count("iron");var coal=g.state.count("coal")
 g.player=Vector2(220,345);Input.action_press("interact");await frames(300);Input.action_release("interact")
 check(HoldFirstVisit99.step(g.state)==5 and HoldFirstVisit99.data(g.state).rewarded,"Held work completes basic orientation through real output")
 check(g.state.count("iron")==iron+3 and g.state.count("coal")==coal+2,"Repair allowance arrives only once after the basics")
 check(not HoldFirstShift.guided(g) and HoldFirstVisit99.data(g.state).focus=="homestead","Completed basics lead to the personal holding without demanding extra bench construction")
 key(KEY_J);g.depth_nav.update(0);await snap("restoration-lead")
 button("Take a break");g.close_panel()
 check(g.goal().begins_with("Explore at your own pace") and not HoldFirstShift.guided(g),"Pausing guidance removes task pressure and markers")
 g.save_game();g.start_game(true);settle()
 check(HoldFirstVisit99.step(g.state)==5 and not HoldFirstVisit99.data(g.state).guided,"Completed basics and paused guidance survive a normal save reload")
 HoldFirstVisit99.tick(g)
 check(g.state.count("iron")==iron+3 and g.state.count("coal")==coal+2,"Reload cannot duplicate the repair allowance")
 key(KEY_J);button("Town services");check(g.panel_id=="frontier103" and g.menu_paused,"Longer home milestone remains accessible through the journal")
 g.depth_nav.update(0);await snap("town-plan");g.close_panel()
 var remote=g.state.opening
 check(not HoldFrontier103.near(g,"lodge"),"Remote journal does not imply local delivery permission")
 g.surface.enter(HoldFrontier103.lodge(g.state));settle();at(Vector2(480,500));g.state.add("coal",8);g.open_panel("frontier103")
 # Legacy commission API remains supported; ledger137 covers the new staged UI.
 check(g.state.finish_commission(),"Legacy commission completion remains compatible");g.save_game();g.close_panel()
 check(g.state.opening==remote+1,"Actual frontier commission advances first-shift progression")
 g.state.save_slot=3;g.start_game(false);settle()
 check(not HoldFirstVisit99.active(g.state) and g.state.opening==0,"Standard new fortunes retain their original arrival")
 g.state.save_slot=2;g.start_game(true);settle()
 check(HoldFirstVisit99.active(g.state) and g.state.opening==2,"A separate normal fortune cannot overwrite first-visit progress")
 # A directory at the scratch-file path simulates an unwritable save without touching the slot.
 var slot=g.state.save_path()
 var amount=g.state.money;var checkpoint_coal=g.state.count("coal")
 var other_slot=HoldState.slot_path(3);var other_hash=FileAccess.get_sha256(other_slot) if FileAccess.file_exists(other_slot) else ""
 check(g.autosave_game(),"Queue a periodic checkpoint")
 g.state.money+=11;g.state.add("coal",2);g.state.save_slot=3
 check(g.state.poll_autosave(true),"Pending checkpoint completes after changing the active slot")
 var snapshot=JSON.parse_string(FileAccess.get_file_as_string(slot))
 check(int(snapshot.money)==amount and int(snapshot.inventory.get("coal",0))==checkpoint_coal,"Periodic save owns an isolated inventory snapshot")
 check((FileAccess.get_sha256(other_slot) if FileAccess.file_exists(other_slot) else "")==other_hash,"The pending write stays in its original slot")
 g.state.save_slot=2
 check(g.autosave_game(),"Queue another periodic save")
 g.state.money+=7
 check(g.save_game() and int(JSON.parse_string(FileAccess.get_file_as_string(slot)).money)==amount+18,"A newer manual save wins over a pending checkpoint")
 var original=FileAccess.get_sha256(slot)
 check(DirAccess.make_dir_absolute(slot+".autosave.tmp")==OK,"Block only the periodic staging file")
 check(g.autosave_game() and not g.state.poll_autosave(true) and FileAccess.get_sha256(slot)==original,"A failed background write preserves the last good fortune")
 check(DirAccess.remove_absolute(slot+".autosave.tmp")==OK,"Restore background save access")
 check(DirAccess.rename_absolute(slot,slot+".previous")==OK,"Simulate interruption between the two file moves")
 check(HoldState.slot_summary(g.state.save_slot).get("valid",false) and FileAccess.get_sha256(slot)==original,"Slot picker recovers the prior fortune byte for byte")
 check(DirAccess.make_dir_absolute(slot+".tmp")==OK,"Block only this isolated slot's temporary write")
 g.state.money+=7
 key(KEY_F5)
 check(g.notice.begins_with("Save failed") and g.get_node("SaveError").visible,"Manual save displays the failure")
 g.get_node("SaveError").hide()
 g.open_panel("pause")
 for option in ["Save and return to title","Save and quit"]:
  button(option)
  check(g.playing and g.panel_id=="pause" and g.get_node("SaveError").visible,"Failed "+option+" keeps the fortune open")
  g.get_node("SaveError").hide()
 g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
 check(g.playing and FileAccess.get_sha256(slot)==original,"Window close preserves the last good fortune on failure")
 g.get_node("SaveError").hide()
 check(DirAccess.remove_absolute(slot+".tmp")==OK,"Restore write access")
 button("Save and return to title")
 check(not g.playing and int(JSON.parse_string(FileAccess.get_file_as_string(slot)).money)==g.state.money,"Retry writes this fortune before returning to title")
 print("FIRSTVISIT99: ",passed," passed / ",failed," failed")
 g.sound.stop_all();g.playing=false;g.queue_free();await process_frame;quit(1 if failed else 0)
