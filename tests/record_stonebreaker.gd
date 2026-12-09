extends "res://tests/support/game_fixture.gd"
func run():
 output=OS.get_cmdline_user_args()[0]
 g=load("res://main.tscn").instantiate();root.add_child(g);g.set_process(false);g.skip_arrival=true;g.start_game(false);settle()
 HoldFirstVisit99.begin(g);settle()
 g.state.opening=2
 g.surface.enter("trail");settle();g.surface.action("mine");settle()
 if is_instance_valid(g.opening_scene):g.opening_scene.finish()
 var bench=HoldFirstShift.station(g,"crewbench")
 var rack=HoldFirstShift.station(g,"crewrack")
 check(not bench.is_empty() and rack.raw.size()==4,"Working bay starts with its own finite stock")
 at(Vector2(325,340));g.camera=g.deep.camera_target();g.ui.hide();g.sound.stop_all()
 var lowering=false;var working=false
 for frame in 240:
  for tick in 5:HoldFirstShift.tick(g,1./120.)
  lowering=lowering or float(HoldFirstShift.data(g).crew.get("lowering",0))>0
  working=working or not bench.job.is_empty()
  g.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  var picture=root.get_texture().get_image()
  if picture.save_jpg(output+"/stone-%03d.jpg"%frame,.92)!=OK:quit(1);return
 check(lowering and working and int(bench.cargo.get("stone",0))==3,"One real handoff and one finished crew batch in ten seconds")
 print("STONEBREAKER: ",passed," passed / ",failed," failed")
 g.playing=false;g.queue_free();await process_frame;quit(1 if failed else 0)
