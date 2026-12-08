extends "res://tests/mining55.gd"
# An isolated normal-speed input replay, starting at the actual surface door.
# Write one native viewport frame per 1/24 s, advancing simulation at 120 Hz.
const FPS=24
var frame_number=0

func record_frame():
 for tick in 5:g._process(1.0/(FPS*5))
 g.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var frame=root.get_texture().get_image()
 if frame_number==0:check(frame.get_size()==Vector2i(1280,720),"Native 1280 by 720 gameplay viewport")
 if frame.save_jpg(output+"/coal-%04d.jpg"%frame_number,.93)!=OK:
  push_error("Could not write replay frame");quit(1)
 frame_number+=1

func hold(frames_count:int):
 for frame in frames_count:await record_frame()

func walk(axis:String,goal:float):
 var horizontal=axis in ["left","right"]
 var sign_axis=1 if axis in ["right","down"] else -1
 Input.action_press(axis)
 for frame in FPS*4:
  var coordinate=g.player.x if horizontal else g.player.y
  if (goal-coordinate)*sign_axis<=2:break
  await record_frame()
 Input.action_release(axis)
 var finish=g.player.x if horizontal else g.player.y
 check(absf(finish-goal)<10,"Walk "+axis+" to "+str(goal)+" via the open aisle")

func run():
 output=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(output)
 g=load("res://main.tscn").instantiate();g.set_script(ReplayGame);root.add_child(g);g.set_process(false)
 g.skip_arrival=true;g.first_visit_pending=true;g.start_game(false);settle()
 g.surface.enter(HoldFrontier103.room(g.state,"forge"));settle()
 at(HoldForge147.forge_position(g)+HoldForge147.Layout.data.furnace_access)
 check(HoldLedger137.inspect(g),"Fortune begins the coal errand at Borin’s cold hearth")
 g.surface.enter("trail",HoldMineEntrance.position("trail")+Vector2(0,48));settle()
 g.surface.direction=Vector2.UP;g.camera=g.surface.camera_target();g.hotbar.select(0)
 await hold(18)
 key(KEY_E)
 await hold(18)
 if is_instance_valid(g.opening_scene):
  g.opening_scene.finish()
  await process_frame
 check(g.zone=="mine","Entered Old Workings through the surface doorway")
 if g.zone!="mine":quit(1);return
 await hold(14)
 var coal_face=Vector2i(12,8)
 var stance=Deepworks.center(coal_face+Vector2i.LEFT)
 await walk("down",stance.y)
 await walk("right",stance.x)
 check(g.deep.world.at(coal_face)==5,"The exposed coal belongs to the generated first bay")
 await hold(8)
 g.replay_aim=Deepworks.center(coal_face)
 check(g.deep.world.target(g.player,g.world_mouse(),52)==coal_face,"Pick aims at the reachable coal face")
 await mouse(true)
 var saw_score=false
 for frame in FPS*8:
  await record_frame()
  saw_score=saw_score or g.deep.world.layer().damage.has(Deepworks.key(coal_face))
  if g.deep.world.at(coal_face)==0:break
 await mouse(false)
 g.replay_aim=Vector2.INF
 check(saw_score and g.deep.world.at(coal_face)==0,"Held pick scored and freed the natural seam")
 var h=g.handworks
 var loads=h.data().loose.filter(func(raw):return h.local(raw) and HoldHandworks.raw_item(raw)=="coal")
 if loads.size()!=1:
  push_error("Expected one released coal load");quit(1);return
 var load_id=loads[0].id
 await hold(12)
 await walk("right",stance.x+22)
 key(KEY_E)
 check(h.carry_action()=="lift_coal","The released coal enters the lift pose")
 await hold(13)
 check(h.data().carry.size()==1 and h.data().carry[0].id==load_id and h.carry_action()=="carry_coal","The same load rests on the shoulder")
 await walk("left",stance.x-154)
 await walk("down",stance.y+64)
 await hold(17)
 print("COAL REPLAY: ",passed," passed / ",failed," failed; ",frame_number," frames at ",FPS," fps")
 g.sound.stop_all();g.queue_free();await process_frame;quit(1 if failed else 0)
