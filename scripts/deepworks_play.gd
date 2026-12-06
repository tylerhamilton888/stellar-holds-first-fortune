class_name DeepworksPlay
extends RefCounted
const Headworks=preload("res://scripts/pinewood_headworks.gd")
const CavernFloor=preload("res://scripts/cavern_floor.gd")
const Quarry=preload("res://quarry/buried_quarry.gd")
var quarry_art=Quarry.new()
const TunnelSkin=preload("res://tunnel/tunnel_skin.gd")
var tunnel_skin=TunnelSkin.new()
const Slope=preload("res://quarry/quarry_slope.gd")
var slope_art=Slope.new()
var ladder_art=preload("res://quarry/ladder_art.gd").new()
var common_stair=preload("res://stair/common_stair.gd").new()
const STONE=preload("res://assets/animation-v51/geology.png")
const A=preload("res://scripts/art.gd")
var g
var world:Deepworks
var haul:DeepHaul
var works:LivingPlay
var mining_method="pick"
var swing_duration=SWING
var rubble:Array=[]
var unload_flash=0.0
const SWING=.64
const IMPACT=.45 # Fraction remaining when the authored contact drawing lands.
var site=""
var survey_open=false
var pulse=0.0
var contact=Vector2.ZERO
var target=Vector2i(-1,-1)
var strike_left=0.0
var struck=false
var contact_hold=0.0
var impact_point=Vector2.ZERO
var reveal_clock=0.0
var sparks:Array=[]
var messages:Array=[]
var stair_work=0.0
var passage_kind="stair"
var arrival_up_held=false
func _init(game):g=game
func ensure():
 if world==null or site!=g.state.active_site or not is_same(world.data,g.state.deepworks.get(g.state.active_site,{})):
  site=g.state.active_site;world=Deepworks.new(g.state);haul=DeepHaul.new(g.state,world);works=LivingPlay.new(g,world)
  if site=="claim":Quarry.furnish(g,world)
func enter(resume:bool=false,landing:Vector2=Vector2.INF):
 ensure()
 arrival_up_held=not resume and Input.is_action_pressed("up")
 if not resume:
  haul.park();world.data.depth=0
  var arrival=HoldMineEntrance.inside_arrival(world) if landing==Vector2.INF else landing
  world.data.position=[arrival.x,arrival.y]
  if landing==Vector2.INF:world.data.erase("headworks_arrival")
  else:world.data.headworks_arrival=true
 works.cancel()
 g.player=Vector2(world.data.position[0],world.data.position[1]);g.grounded=true
 g.player=world.safe_position(g.player)
 world.data.position=[g.player.x,g.player.y]
 g.velocity=Vector2.ZERO;g.camera=camera_target();g.combat.armed=false;g.combat.reset_actions();g.construction.selected="";strike_left=0;contact_hold=0;rubble.clear();sparks.clear();messages.clear()
 world.survey(g.player)
 HoldFirstShift.enter(g)
 HoldAncestralClaim.enter(g)
 HoldWorkplace98.enter(g)
 HoldMineworks143.entrance(world)
func remember():
 ensure()
 if g.zone=="mine":world.data.position=[g.player.x,g.player.y]
func input(e:InputEvent)->bool:
 if g.zone=="mine" and g.panel_id=="" and works and works.input(e):return true
 if g.zone!="mine" or g.panel_id!="" or not e is InputEventKey or not e.pressed or e.echo:return false
 match e.keycode:
  KEY_E:
   use_stairs(e.shift_pressed,true);return true
  KEY_V:
   g.open_panel("deepworks");return true
  KEY_X,KEY_TAB,KEY_K:
   survey_open=not survey_open
   if survey_open and world.prepare_below(world.depth())>=0 and not world.data.get("survey_recorded",false):
    world.data.survey_recorded=true;HoldOnboarding.fact(g.state,"sample");g.save_game()
   return true
  KEY_O:
   g.open_panel("living");return true
  KEY_H:
   g.open_panel("haulage");return true
  KEY_L:
   g.open_panel("projects");return true
  KEY_C:
   g.notify(haul.toggle_cart(g.player));g.sound.effect("wood");g.save_game();return true
  KEY_U:
   if e.shift_pressed:
    var n=haul.load_pile(g.player);g.notify("Loaded %d units." % n);g.sound.effect("wood")
    if n>0:works.masonry.transfer_from=g.player+Vector2(0,10);works.masonry.transfer_to=g.player+Vector2(0,-24);works.masonry.transfer_time=.45
    g.save_game()
   else:unload()
   return true
  KEY_T:
   assign_crew();return true
  KEY_F,KEY_Q,KEY_P:
   g.notify("Deepworks: WASD move · Hold LMB excavate · V stairs / lamps · X survey below");return true
  KEY_R:
   g.open_panel("rescue");return true
 return false
func use_stairs(up:bool,from_key:bool=false):
 if not up and HoldMineworks143.interact(g):return
 if not up and HoldAncestralClaim.interact(g):return
 ensure();var c=Deepworks.cell(g.player);var old_depth=world.depth()
 if not up and not world.can_descend(c,world.depth()) and works.interact():return
 if not up and not world.can_descend(c,old_depth):
  var record=Deepworks.Strata.Court.near_record(world,g.player)
  if record in ["west_lit","east_lit"]:
   world.layer().features[0][record]=true
   g.notify("The old coals catch. Warm light climbs the carved stone.")
   g.sound.effect("build",-15);g.save_game();return
  if record!="":
   g.notify(Deepworks.Strata.Court.note(record));return
 var travelling_cart=g.handworks.attached()
 var link=world.data.links.get(world.link_key(c,Deepworks.above(old_depth) if up else old_depth),{})
 if link.get("kind","")=="ramp":return
 if from_key and not link.is_empty() and link.get("kind","stair")=="stair":return
 if link.get("kind","stair")=="ladder" and (not travelling_cart.is_empty() or (not haul.cart().is_empty() and haul.cart().get("hitched",false))):
  g.notify("Park the wheelbarrow [C], or widen this ladder into stairs from its upper landing [V].");return
 if world.traverse(c,up):
  works.cancel()
  haul.stairs(Deepworks.center(c),old_depth)
  g.player=Deepworks.center(c);g.handworks.arrive(travelling_cart);g.velocity=Vector2.ZERO;strike_left=0;contact_hold=0;rubble.clear();sparks.clear();messages.clear();pulse=0
  g.begin_transition(HoldMineworks143.label(world.depth()).to_upper());g.sound.effect("door",-16)
  world.survey(g.player);g.save_game();return
 if HoldMineEntrance.inside_near(world,g.player):
  unload();haul.park()
  if g.state.active_site=="hold":g.surface.enter("trail",Vector2(950,345))
  else:g.change_zone("claim")
 else:g.notify("Walk north up stairs or south down them. On mine ladders, E descends and Shift+E climbs.")
func panel():
 ensure();g.label(g.panel_body,HoldMineworks143.label(world.depth()).to_upper(),20)
 g.button(g.panel_body,"Mineworks & districts · adits, bridge and district plans",func():works.page="Districts";g.open_panel("living"))
 g.label(g.panel_body,"Hold LMB at an exposed face: four planted pick contacts free ordinary rock. Opening a second face improves leverage. Pick [1] scores the joints; hammer [4] splits a face once it is 40% fractured. Moving cancels the stroke immediately.",16)
 g.label(g.panel_body,"Rock and minerals become substantial physical loads. E lifts; Q sets down. Hold Shift+E away from equipment to dress a small batch in the field. Shift+B crafts stockpiles, carts and stonebreakers for larger operations.",16)
 g.label(g.panel_body,"A lamp within 180 units improves clean contacts and careful recovery [Shift+LMB]. Existing masonry pillars [O] brace work within 160 units: stronger joint fractures, and a tempered pick or master Miner can split a second exposed, weakened face with the hammer. No cave-ins or upkeep chores.",15)
 g.label(g.panel_body,"Survey [X] shows the ground immediately beneath your feet. Stairs connect the exact same location on both levels and stay open permanently. Walk south to descend and north to climb. On mine ladders, E descends and Shift+E climbs.",16)
 var why=world.descent_note(world.depth())
 if why!="":g.label(g.panel_body,why,16,Color("e8bf86"))
 if world.depth()>=8:
  var f=world.layer().features
  if not f.is_empty():
   var site=f[0];var section=("west" if site.x<40 else "east")
   var side=("north" if site.y<32 else "south")
   g.label(g.panel_body,("Recorded · " if site.found else "Survey traces in the "+side+section+" chamber · ")+str(site.name),15)
 g.button(g.panel_body,"Carve descending stair · free · hold still for 1.2 seconds",func():
  g.close_panel();passage_kind="stair";stair_work=1.2;g.notify("Carving a safe stair landing… stay still."))
 g.button(g.panel_body,"Fit timber ladder shaft · 2 timber · personal cargo and Dwarfs only",func():
  g.close_panel();passage_kind="ladder";stair_work=1.2;g.notify("Fitting an anchored ladder… stay still."))
 g.label(g.panel_body,"Ladders make a compact one-tile shaft. Stairs open a wider landing for carts and MOTE-1. Carve stairs at a ladder’s upper landing to upgrade it. Descend and return to prove a safe route for Ivar.",16)
 g.button(g.panel_body,"Place warm work lamp · 1 timber + 1 coal",func():
  var k=Deepworks.key(Deepworks.cell(g.player))
  if world.layer().fixtures.has(k):g.notify("A lamp already stands here.")
  elif g.state.pay({"wood":1,"coal":1}):world.layer().fixtures[k]="lamp";g.sound.effect("build");g.save_game()
  else:g.notify("A lamp needs 1 timber and 1 coal.")
  g.close_panel())
 g.button(g.panel_body,"Assign mining crew to this depth [T]",func():assign_crew();g.close_panel())
 g.label(g.panel_body,"Crew walk excavated tunnels and use connected stairs. Their existing mineral priorities, provisions, coal and industrial unlocks still apply. M manages recruitment and priorities. Basalt needs a forged steel pick. A reinforced pick recovers basalt blocks with careful contacts [Shift+LMB]. Lamps illuminate work areas.",16)
 g.button(g.panel_body,"Haulage [H] · personal cargo / wheelbarrow / stockpiles",func():g.open_panel("haulage"))
 g.button(g.panel_body,"Living Works [O] · rooms / finishing / furnishings",func():g.open_panel("living"))
 g.button(g.panel_body,"Project ledger [L]",func():g.open_panel("projects"))
 g.label(g.panel_body,"Discoveries: "+(", ".join(world.data.discoveries) if not world.data.discoveries.is_empty() else "Follow seams into untouched rock."),16)
 g.label(g.panel_body,"MINER · %d productive faces · %s" % [int(g.handworks.data().skills.miner),["Apprentice: free 12 faces for strong shoulders and joint reading","Journeyman: free 40 faces for controlled sections and cart packing","Master: four extra raw loads in each cart or wagon"][world.mastery()]],16)
 for note in world.data.get("prospects",{}).values():
  var depths=[]
  for d in note.depths:depths.append(str(int(d)+1))
  g.label(g.panel_body,"%s · depths %s · %d loads / %d recoverable units" % [note.name,", ".join(depths),note.loads,note.units],14)
 g.label(g.panel_body,"IVAR’S WORKSITE LESSON · Free a load → lift or field-dress it → place a rack and breaker → hold E to work → output enters your pack → follow your seam down a surveyed stair. Existing workshop lesson progress is recorded on Shift+B.",15)
func assign_crew():
 ensure()
 if g.agents.is_empty():g.notify("Recruit and assign miners at your claimed mountain first. M opens your crew ledger.");return
 for agent in g.agents:
  var entry=crew_entry(agent);entry.assigned=world.depth();agent.path=[];agent.target=Vector2i(-1,-1)
 g.notify("Crew assigned to %s. They will follow your excavated tunnels and stairs." % Deepworks.floor_tag(world.depth()));g.save_game()
func crew_entry(agent:Dictionary)->Dictionary:
 ensure()
 if not world.data.crew.has(agent.id):world.data.crew[agent.id]={"depth":0,"assigned":0,"x":Deepworks.center(Deepworks.ENTRY).x,"y":Deepworks.center(Deepworks.ENTRY).y}
 return world.data.crew[agent.id]
func poll_arrival_input():
 if not Input.is_action_pressed("up"):arrival_up_held=false
func walk_stair(before:Vector2,after:Vector2)->bool:
 var c=world.cell(after);var up=after.y<before.y;var z=world.depth()
 if not preload("res://stair/flight.gd").crossed(before,after,Deepworks.center(c),14):return false
 var link=world.data.links.get(world.link_key(c,Deepworks.above(z) if up else z),{})
 if link.is_empty() or link.get("kind","stair")!="stair":return false
 var dest=int(link.upper if up else link.lower)
 if world.solid(after,dest) or not world.traverse(c,up):return true
 var cart=g.handworks.attached()
 g.player=after;works.cancel();haul.stairs(after,z);g.handworks.arrive(cart)
 strike_left=0;contact_hold=0;rubble.clear();sparks.clear();messages.clear();pulse=0
 world.survey(after);remember();g.autosave=maxf(g.autosave,42.)
 return true
func move(dt:float):
 if world!=null and site=="claim" and Quarry.notice(world,world.cell(g.player)):
  g.notify("Old stone quarry · recorded in discoveries");g.save_game()
 if g.handworks.approaching:return
 ensure();var axis=g.depth_nav.explore.movement(Input.get_vector("left","right","up","down"))
 if not Input.is_action_pressed("up") or g.player.distance_to(HoldMineEntrance.inside_position(world))>140:arrival_up_held=false
 if axis!=Vector2.ZERO and strike_left>0 and works.pending.is_empty():strike_left=0;contact_hold=0
 if axis!=Vector2.ZERO and not g.combat.armed:g.surface.direction=axis
 g.velocity=Vector2.ZERO if strike_left>0 and not g.combat.armed else g.fight.movement(axis);var old=g.player
 var slope_anchor=Slope.anchor(world)
 if Slope.on_grade(g.player,slope_anchor) and (world.depth()==0 or g.player.x>=slope_anchor.x):
  g.velocity*=lerpf(1.,.80 if g.velocity.x<0 else .94,absf(axis.x))
 for i in maxi(1,int(ceil(dt*120))):
  var step=g.velocity*dt/maxi(1,int(ceil(dt*120)))
  var next=g.player+Vector2(step.x,0)
  if Slope.on_grade(g.player,slope_anchor) and (world.depth()==0 or g.player.x>=slope_anchor.x):
   next.y+=Slope.road_y(next.x,slope_anchor)-Slope.road_y(g.player.x,slope_anchor)
  if world.solid(next) or Slope.face_blocks(world,g.player,next,slope_anchor):next=g.player
  if Slope.crossing(g.player,next,slope_anchor,world.depth()):
   var old_depth=world.depth()
   if world.solid(next,1-old_depth):continue
   var cart=g.handworks.attached()
   if not world.traverse(world.cell(slope_anchor),old_depth==1):continue
   g.player=next
   works.cancel();haul.stairs(next,old_depth);g.handworks.arrive(cart)
   strike_left=0;contact_hold=0;rubble.clear();sparks.clear();messages.clear()
   world.survey(next);world.data.position=[next.x,next.y];g.autosave=maxf(g.autosave,42.)
  else:g.player=next
  next=g.player+Vector2(0,step.y)
  if not world.solid(next) and not Slope.face_blocks(world,g.player,next,slope_anchor):
   var from=g.player
   if not walk_stair(from,next):g.player=next
   if HoldEstateCellar.moved(g,from):return
 # The cave's north exit faces the same input as its outdoor arch. Continuing
 # that entry key must not immediately undo the crossing; release to return.
 if arrival_up_held and world.depth()==0 and absf(g.player.x-HoldMineEntrance.inside_position(world).x)<34:g.player.y=maxf(HoldMineEntrance.inside_position(world).y+40,g.player.y)
 g.grounded=true;g.walking_pose=g.player.distance_to(old)>.01
 if absf(axis.x)>.05:g.face=1 if axis.x>0 else -1
 g.handworks.turn_load(dt,g.surface.direction)
 if g.walking_pose:
  HoldDrawnLocomotion.advance(g,g.player.distance_to(old),"stone")
 if HoldMineEntrance.inside_crossed(world,old,g.player):
  unload();haul.park()
  if g.state.active_site=="hold":g.surface.enter("trail",Vector2(950,355))
  else:g.surface.enter("claim",Vector2(1280,400))
  g.surface.roads.hold_return("mine")
  g.transition_left=.18;g.surface.roads.portal_cooldown=.35;return
 if stair_work>0:
  if g.walking_pose:stair_work=0;g.notify("Passage work cancelled. Stand still to finish.")
  else:
   stair_work-=dt
   if stair_work<=0:g.notify(world.carve_stairs(Deepworks.cell(g.player),passage_kind));g.sound.effect("build");g.save_game()
 reveal_clock-=dt
 if reveal_clock<=0:
  reveal_clock=.13
  Slope.peek(world,g.player,slope_anchor)
  for name in world.survey(g.player):g.notify("DISCOVERY · "+name);g.sound.effect("crystal",-12)
 haul.follow(g.player)
 haul.scavenge(g.player)
 remember()
func mine(dt:float):
 if g.combat.armed:strike_left=0;return
 ensure();works.masonry.tick(dt);pulse=maxf(0,pulse-dt);unload_flash=maxf(0,unload_flash-dt)
 for i in range(rubble.size()-1,-1,-1):
  rubble[i].life-=dt
  if rubble[i].life<=0:rubble.remove_at(i)
 for i in range(sparks.size()-1,-1,-1):
  sparks[i].life-=dt;sparks[i].p+=sparks[i].v*dt;sparks[i].v*=exp(-dt*4)
  if sparks[i].life<=0:sparks.remove_at(i)
 for i in range(messages.size()-1,-1,-1):
  messages[i].life-=dt;messages[i].p.y-=dt*20
  if messages[i].life<=0:messages.remove_at(i)
 if g.handworks.working or g.handworks.approaching:strike_left=0;contact_hold=0;return
 if contact_hold>0:contact_hold=maxf(0,contact_hold-dt);return
 if strike_left>0:
  strike_left=maxf(0,strike_left-dt)
  if strike_left<=swing_duration*IMPACT and not struck:
   struck=true
   if not works.pending.is_empty():works.impact()
   elif target.x>=0 and contact.distance_to(g.player)<(200 if g.mining_gun.selected else 58) and world.visible(g.player,contact):hit(target,g.mining_gun.selected)
  return
 if not g.depth_nav.explore.actions_allowed() or g.hotbar.blocked_work() or g.handworks.working or Input.get_vector("left","right","up","down")!=Vector2.ZERO:return
 if works.mode!="":works.begin();return
 if stair_work>0:return
 if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and g.mining_buffer<=0:return
 g.mining_buffer=0
 if g.tool not in [0,1,3] and not g.mining_gun.selected:g.notify("Equip pick [1], shovel [2], or fracture hammer [4].");return
 var aim=g.world_mouse()
 target=world.target(g.player,aim,180 if g.mining_gun.selected else 52)
 if target.x<0:return
 # The collision surface is authoritative; the player chooses their own stance.
 contact=g.player
 for i in range(1,190):
  contact=g.player+(Deepworks.center(target)-g.player).normalized()*i
  if Deepworks.cell(contact)==target:break
 # Mining never moves the player. WASD advances the next planted stance.
 g.face=1 if contact.x>=g.player.x else -1
 mining_method="hammer" if g.tool==3 else ("careful" if Input.is_key_pressed(KEY_SHIFT) else "pick")
 swing_duration=.78 if mining_method=="careful" else (.72 if mining_method=="hammer" else SWING)
 swing_duration/=HoldWorkEnergy.speed(g.state)
 strike_left=swing_duration;struck=false;g.sound.effect("swing",-20)
func worksite(c:Vector2i)->Dictionary:
 var lit=false;var braced=false;var p=Deepworks.center(c)
 for id in world.layer().fixtures:
  var xy=id.split(",");var q=Deepworks.center(Vector2i(int(xy[0]),int(xy[1])))
  if q.distance_to(p)<=180 and world.visible(q,p):lit=true
 for f in works.model.data.furniture.values():
  if int(f.depth)!=world.depth():continue
  var q=Deepworks.center(Vector2i(f.x,f.y))
  if q.distance_to(p)<=180 and f.kind=="lamp" and world.visible(q,p):lit=true
  if q.distance_to(p)<=160 and f.kind in ["pillar","rune"] and world.visible(q,p):braced=true
 var rank=world.mastery()
 return {"lit":lit,"braced":braced,"focus":.15 if lit else 0.0,"fracture":(.35 if rank>=1 else 0.0)+(.55 if braced else 0.0),"recovery":(1 if lit else 0)+(1 if rank>=2 else 0),"section":braced and (g.state.steel or rank>=2)}
func hit(c:Vector2i,thermal:bool=false):
 if thermal:
  if not g.state.outpost.get("mining_gun",false):return
  var charge=int(g.state.outpost.get("gun_charge",0))
  if charge<=0:
   if not g.state.pay({"energy_cell":1}):g.notify("No energy cells. Craft cells at a powered forge.");return
   charge=24 if maxi(HoldIndustry.tier(g.state),HoldIndustry.tier(g.state,"hold"))>=2 else 16
  g.state.outpost.gun_charge=charge-1;g.sound.effect("thermal_pulse",-12)
 var work=worksite(c);var result=world.strike(c,-1,thermal,false,mining_method,work)
 if result.is_empty():return
 if result.has("blocked"):g.notify(HoldToolCapabilities.basalt_hint(g.state));return
 HoldWorkEnergy.spend(g.state,.08)
 impact_point=contact
 if not thermal and g.tool==0:
  # The exposed face has depth. Mark the facet touched by the painted steel.
  var aim=(contact-g.player).normalized()
  var tip=g.player+Vector2(0,12)+HoldWholeFrames.tool_tip(g.state.appearance,aim,"mine_pick",.6)
  var center=Deepworks.center(c)
  var half_tile=Vector2.ONE*(Deepworks.TILE*.5-1)
  impact_point=tip.clamp(center-half_tile,center+half_tile)
 g.sound.impact(result.kind,result.broken);pulse=.18 if result.broken else .14;contact_hold=.09 if result.broken else .055
 var color=ore_color(result.kind) if result.kind in [3,4,5,6] else color(result.kind,world.depth()).lightened(.25)
 var outward=Deepworks.center(c).direction_to(g.player)
 if outward==Vector2.ZERO:outward=Vector2.UP
 for i in (15 if result.broken else 7):
  var velocity=outward.rotated(randf_range(-1.2,1.2))*randf_range(30,140)
  var tint=Color("444957").lightened(randf_range(0,.18)) if result.kind==5 else color
  sparks.append({"p":impact_point,"v":velocity,"life":randf_range(.15,.5),"color":tint,"kind":result.kind,"size":randf_range(2,5)})
 if result.broken:
  recover_face(c,result,thermal)
  if not thermal and mining_method=="hammer" and work.section:
   for dir in Deepworks.DIRS:
    var next=c+dir;var k=world.at(next)
    if k!=result.kind or Deepworks.center(next).distance_to(g.player)>70 or world.exposed(next)<2 or not world.visible(g.player,Deepworks.center(next)):continue
    if float(world.layer().damage.get(Deepworks.key(next),0))<world.resistance(k)*.65:continue
    var section=world.strike(next,-1,false,false,"hammer",work)
    if section.get("broken",false):recover_face(next,section);g.handworks.data().facts.section=true
    break
  works.model.refresh()
  for name in world.survey(g.player):g.notify("DISCOVERY · "+name);g.sound.effect("crystal",-12)
func recover_face(c:Vector2i,result:Dictionary,thermal:bool=false):
 if result.item in ["food","water"] and result.count>0:
  HoldDisciplines.award(g.state,"gathering")
  if HoldDisciplines.has(g.state,"field_lore"):result.count+=1
 var loose=not thermal and g.handworks.rock(result,c)
 if not loose:haul.collect(result.item,result.count,g.player)
 var units=int(g.handworks.data().loose.back().units) if loose else int(result.count)
 var caption="%d %s · E to lift" if loose else "+%d %s"
 var fracture={"p":Vector2(c)*40,"kind":result.kind,"life":.42}
 if loose and result.kind==5:
  var chunk=g.handworks.data().loose.back()
  var exposed=Deepworks.center(c).direction_to(g.player)
  var toe=Deepworks.center(c)+exposed*17
  chunk.x=toe.x;chunk.y=toe.y
  fracture.raw_id=chunk.id
  fracture.lip=Deepworks.center(c)+exposed*8
 rubble.append(fracture)
 for message in messages:
  if not loose and message.get("item","")==result.item and message.get("loose",false)==loose and message.p.distance_to(Deepworks.center(c))<90:
   message.units=int(message.units)+units;message.text=caption % [message.units,HoldData.ITEMS[result.item].name];message.life=1.25;return
 messages.append({"p":Deepworks.center(c)+Vector2(0,-63),"raw_id":g.handworks.data().loose.back().id if loose else -1,"item":result.item,"units":units,"loose":loose,"text":caption % [units,HoldData.ITEMS[result.item].name],"life":1.25})
 while messages.size()>3:messages.pop_front()
func agents(dt:float):
 ensure()
 if not g.state.agents_enabled or (g.state.claim_id!="legacy" and g.state.active_site!="claim"):return
 var budget=1
 for a in g.agents:
  var saved=crew_entry(a);var z=int(saved.depth)
  a.cool-=dt
  if HoldEstateFreight.tick(g,a,saved,dt):continue
  if HoldEstateWorkers.tick(g,a,saved,dt):continue
  var room=works.model.destination(a.id) if a.type=="worker" else {}
  var task=str(room.get("id",""))
  if str(saved.get("room_task",""))!=task:
   saved.room_task=task;a.path=[];a.target=Vector2i(-1,-1)
  if not room.is_empty():saved.assigned=int(room.depth)
  if works.model.data.assignments.has(a.id):works.model.data.assignments[a.id].present=""
  a.p=Vector2(saved.x,saved.y);a.work=false
  if a.fuel<=0:
   var item="food" if a.type=="worker" else "coal"
   if not g.state.pay({item:1}):a.status="Needs "+item;continue
   a.fuel=12 if a.type=="worker" else 18
  if not a.path.is_empty():
   # Recheck terrain so saved/reassigned paths cannot cross a wall.
   var next:Vector2=a.p.move_toward(a.path[0],100*dt)
   if world.solid(next,z):a.path=[];a.target=Vector2i(-1,-1)
   else:
    a.facing=(next-a.p).normalized();a.gait=float(a.get("gait",0))+next.distance_to(a.p)/150.0
    a.p=next;saved.x=next.x;saved.y=next.y;a.status="Walking "+Deepworks.floor_tag(z)
    if next.distance_to(a.path[0])<1:a.path.pop_front()
   continue
  var c=Deepworks.cell(a.p)
  if int(saved.assigned)!=z:
   if a.cool>0 or budget<=0:continue
   budget-=1;a.cool=.4
   var best={};var distance=world.zone_distance(z,int(saved.assigned),a.type!="bot")
   for link in world.connections(z):
    if a.type=="bot" and link.kind=="ladder":continue
    if world.zone_distance(int(link.to),int(saved.assigned),a.type!="bot")>=distance:continue
    if not world.walkable(link.target,int(link.to)):continue
    var route=world.route(c,z,"",link.c)
    if route.is_empty():continue
    if best.is_empty() or route.path.size()<best.path.size():best=route;best.link=link
   if best.is_empty():a.status="No open route to assigned worksite";continue
   if best.path.is_empty():
    saved.depth=int(best.link.to);var arrival=Deepworks.center(best.link.target);saved.x=arrival.x;saved.y=arrival.y;a.p=arrival;a.target=Vector2i(-1,-1)
   else:a.path=best.path
   continue
  if a.type=="worker" and works.masonry.worker(a,dt):continue
  if not room.is_empty():
   var stand=works.model.stand(room)
   if c==stand:
    a.work=LivingWorks.room_role(room,works.model.data.furniture)=="workshop";a.status="At "+room.name
    works.model.arrived(a.id,room)
    if a.work and a.cool<=0:
     a.cool=1.2
     if z==world.depth() and g.zone=="mine" and a.p.distance_to(g.player)<280:g.sound.effect("metal_0",-28)
    saved.service_time=float(saved.get("service_time",0))+dt
    if saved.service_time>=30:saved.service_time=0;a.fuel=maxi(0,a.fuel-1)
   elif a.cool<=0 and budget>0:
    budget-=1;a.cool=.5
    var room_route=world.route(c,z,"",stand)
    if room_route.is_empty():a.status="No clear route to "+room.name
    else:a.path=room_route.path
   continue
  if a.target.x<0 or world.at(a.target,z)==0:
   if a.cool>0 or budget<=0:continue
   budget-=1;a.cool=.3
   var priority=g.state.outpost.crew[a.id].priority if a.type=="worker" else g.state.priority
   var route=world.route(c,z,priority)
   if route.is_empty():a.status="Open a tunnel to more deposits";a.cool=1.5;continue
   a.target=route.target;a.path=route.path;continue
  if a.p.distance_to(Deepworks.center(a.target))>65:a.target=Vector2i(-1,-1);continue
  a.work=true;a.facing=(Deepworks.center(a.target)-a.p).normalized();a.status="Mining "+Deepworks.floor_tag(z)
  if a.cool<=0:
   a.cool=.6 if a.type=="worker" else .4
   if a.type=="worker":a.cool/=1.0+HoldClaimStories.trust(g.state,a.id)+works.model.morale_bonus(a.id)
   a.swing=a.cool
   var result=world.strike(a.target,z)
   if result.get("broken",false):
    a.fuel-=1
    if z==world.depth() and g.zone=="mine":messages.append({"p":Deepworks.center(a.target),"text":"Crew +%d %s" % [result.count,result.item],"life":1.2})
 g.remember_agents()
static func ore_color(k:int)->Color:return {3:Color("d9aa7e"),4:Color("f2a566"),5:Color("8b9ba9"),6:Color("79efdb")}.get(k,Color("9aa9ac"))
func color(k:int,z:int)->Color:
 if k==0:return [Color("343e40"),Color("413d3c"),Color("293d43"),Color("393c4c"),Color("303e49")][z%5]
 return {1:Color("807059"),2:Color("64777e"),7:Color("424e65"),3:Color("65737b"),4:Color("756c64"),5:Color("475663"),6:Color("456c75"),8:Color("27313b")}.get(k,Color("63767a"))
# The grid remains authoritative; only the exposed rock silhouette changes.
# Shape and fracture paths are derived from the world seed, never from frame RNG.
func rock_outline(c:Vector2i,damage:float=0.0)->PackedVector2Array:
 var h=posmod(c.x*731+c.y*337+int(world.data.seed),997)
 var a=3+h%7;var b=4+(h/7)%6
 var points=PackedVector2Array([Vector2(a,1),Vector2(28+h%7,0),Vector2(39,b),Vector2(40,25+h%7),Vector2(32,38),Vector2(b,39),Vector2(0,30-h%6),Vector2(1,9+h%5)])
 match h%4:
  1:points=PackedVector2Array([Vector2(2,6),Vector2(27,1),Vector2(39,11),Vector2(37,32),Vector2(25,39),Vector2(4,36),Vector2(0,24),Vector2(1,15)])
  2:points=PackedVector2Array([Vector2(10,0),Vector2(35,3),Vector2(40,15),Vector2(35,28),Vector2(28,40),Vector2(9,37),Vector2(1,26),Vector2(3,9)])
  3:points=PackedVector2Array([Vector2(4,3),Vector2(24,0),Vector2(38,7),Vector2(40,29),Vector2(34,36),Vector2(13,40),Vector2(0,32),Vector2(2,16)])
 if damage>=.3:points[2]+=Vector2(-3,3);points.insert(3,Vector2(35,17+h%5))
 if damage>=.65:points[0]+=Vector2(3,4);points[points.size()-2]+=Vector2(4,-3)
 return points
func rock_face(c:Vector2i,k:int,base:Color,damage:float):
 var p=Vector2(c)*Deepworks.TILE;var h=posmod(c.x*731+c.y*337+int(world.data.seed),997)
 var points=rock_outline(c,damage);var uv=PackedVector2Array();var poly=PackedVector2Array()
 for v in points:
  poly.append(p+v);uv.append(Vector2(.16,.12)+v/40.0*Vector2(.68,.72))
 g.draw_colored_polygon(poly,base)
 g.draw_polygon(poly,PackedColorArray([Color(base.r*1.65,base.g*1.65,base.b*1.65,1)]),uv,g.handworks.texture(6))
 var center=p+Vector2(16+h%9,15+h%7)
 # Broad lit facets and an undercut edge make each face read as a substantial lump.
 for j in [0,3,5]:
  var a=poly[j];var b=poly[(j+1)%poly.size()]
  g.draw_colored_polygon(PackedVector2Array([a,b,center]),Color(1,1,1,.07) if j==0 else Color(0,0,0,.10 if j==3 else .05))
  g.draw_line(a,b,base.lightened(.23) if j==0 else base.darkened(.35),1.5)
 if damage<=0:return
 var stage=1 if damage<.3 else (2 if damage<.65 else 3)
 var joints=[Vector2(-14,-9),Vector2(15,-5),Vector2(-5,19),Vector2(14,14)]
 for j in stage+1:
  var end=center+joints[(j+h)%4];var bend=center.lerp(end,.53)+Vector2(3 if h%2 else -3,2)
  var path=PackedVector2Array([center,end.lerp(bend,.85),end])
  g.draw_polyline(path,base.darkened(.72),1.2+stage*.55)
  g.draw_line(bend+Vector2(1,-1),end+Vector2(1,-1),base.lightened(.22),.8)
 if stage>=2:
  for j in stage:
   var q=p+Vector2(5+j*12,36+(j%2)*2)
   g.draw_colored_polygon(PackedVector2Array([q,q+Vector2(3,-4),q+Vector2(6,0),q+Vector2(2,3)]),base.lightened(.18))
func shadow_oval(center:Vector2, radii:Vector2, opacity:float, offset:Vector2):
 g.draw_set_transform(offset+center,0,Vector2(1,radii.y/radii.x))
 g.draw_circle(Vector2.ZERO,radii.x,Color(.08,.07,.065,opacity),true,-1,true)
 g.draw_set_transform(offset)

func draw_contact_shadow(actor:Dictionary, offset:Vector2):
 var p:Vector2=actor.p
 if actor.get("kind","")=="handwork":
  if actor.has("raw"):
   # Two overlapping contact patches follow the irregular base of the painted load.
   shadow_oval(p+Vector2(-3,-2),Vector2(14,4),.19,offset)
   shadow_oval(p+Vector2(7,-1),Vector2(8,2.5),.14,offset)
  elif actor.has("facility"):
   var f:Dictionary=actor.facility
   if g.handworks.vehicle(f) and f.hitched:return
   var half_span=42.0 if f.kind=="wagon" else 34.0 if f.kind in ["breaker","saw","cart"] else 30.0
   shadow_oval(p+Vector2(1,-3),Vector2(half_span+6,6),.15,offset)
   for side in [-1,1]:
    shadow_oval(p+Vector2(side*half_span,-1),Vector2(6,2.5),.36,offset)
  return
 var soles=Vector2(0,11) if actor.has("player") or actor.has("agent") or actor.get("kind","")=="workplace98" else Vector2.ZERO
 shadow_oval(p+soles,Vector2(16,4.5),.24,offset)

# Dress the excavated north wall only where the arrival floor still meets rock.
# Preserve mined openings and the original positions of both passages.
func arrival_wall():
 var entrance=HoldMineEntrance.inside_position(world)
 if not Rect2(g.camera-Vector2(245,24),Vector2(1450,588)).has_point(entrance):return
 var door=Deepworks.cell(entrance)
 var seen=world.layer().seen
 for x in range(maxi(1,door.x-6),mini(Deepworks.W-1,door.x+6)):
  var cell=Vector2i(x,door.y)
  if not seen.has(Deepworks.key(cell)) or world.at(cell)!=0 or world.at(cell+Vector2i.UP)==0:continue
  var edge=Vector2(cell)*40
  var left=7.0+sin(x*2.3)*4
  var right=7.0+sin((x+1)*2.3)*4
  var crest=PackedVector2Array([edge+Vector2(0,left),edge+Vector2(13,left+4),edge+Vector2(27,right-3),edge+Vector2(40,right)])
  var face=PackedVector2Array([edge-Vector2(0,12),edge+Vector2(40,-12),crest[3],crest[2],crest[1],crest[0]])
  var uv=PackedVector2Array()
  for vertex in face:
   uv.append(Vector2(fposmod(edge.x,560)+vertex.x-edge.x,180+vertex.y-edge.y)/STONE.get_size())
  g.draw_polygon(face,PackedColorArray([Color("535963")]),uv,STONE)
  g.draw_polyline(crest,Color(.055,.065,.078,.68),2.0,true)

func draw():
 ensure();g.backdrop.visible=false
 g.draw_set_transform(Vector2.ZERO);g.draw_rect(Rect2(0,0,960,540),Color("101b24"))
 var offset=-g.camera.round()
 if g.state.shake and pulse>0:offset+=Vector2(sin(g.clock*85),cos(g.clock*63))*pulse*12
 A.draw_offset=offset;g.draw_set_transform(offset)
 var waterworks=Headworks.data(g) if Headworks.in_mine(g) else {}
 var cave_bounds=Rect2i(Headworks.origin(waterworks)-Vector2i(10,7),Vector2i(20,13)) if not waterworks.is_empty() else Rect2i()
 var room_lamps=works.lamps()
 var z=world.depth();var l=world.layer();var start=Deepworks.cell(g.camera)-Vector2i.ONE
 var aim=Vector2i(-1,-1) if g.opening_scene is HoldQuestScene181 else world.target(g.player,g.world_mouse(),180 if g.mining_gun.selected else 52)
 var claim_tunnel=g.state.active_site=="claim" and (z>=8 or z==0 or (z==1 and world.data.has("quarry"))) and cave_bounds.size==Vector2i.ZERO
 if claim_tunnel:
  var light_sources=room_lamps.duplicate()
  for fixture in l.fixtures:
   var xy=fixture.split(",")
   light_sources.append(Deepworks.center(Vector2i(int(xy[0]),int(xy[1]))))
  tunnel_skin.ground(g,world,start,light_sources)
 for y in range(maxi(0,start.y),mini(Deepworks.H,start.y+17)):
  for x in range(maxi(0,start.x),mini(Deepworks.W,start.x+27)):
   var c=Vector2i(x,y);var id=Deepworks.key(c)
   var explored=l.seen.has(id)
   var k=world.at(c) if explored else int(l.strata[c.y*Deepworks.W+c.x]);var p=Vector2(c)*Deepworks.TILE;var r=Rect2(p,Vector2.ONE*Deepworks.TILE)
   if claim_tunnel:
    if explored:
     var a=Slope.anchor(world)
     var weight=Slope.lower_weight(world.center(c),a,Slope.joined_view(g.player,a,z),z)
     if z>=8 or (z==0 and weight<.15) or (z==1 and weight>.85):tunnel_skin.marks(g,world,c,k,aim,ore_color(k))
    continue
   var h=posmod(x*731+y*337+int(world.data.seed),997)
   var light=clampf(1.14-Deepworks.center(c).distance_to(g.player)/500,.35,1.0)
   for lamp_key in l.fixtures:
    var xy=lamp_key.split(",");var lp=Deepworks.center(Vector2i(int(xy[0]),int(xy[1])))
    light=maxf(light,clampf(1.0-lp.distance_to(Deepworks.center(c))/250,.0,.9))
   for lp in room_lamps:light=maxf(light,clampf(1.05-lp.distance_to(Deepworks.center(c))/290,0,.95))
   if not explored:light=.22
   var base=color(k,z).lightened((sin(x*.4+y*.2)*.035+.035) if k==0 else float(h%5)/100).darkened(1-light)
   g.draw_rect(r,base)
   var texture_rect=Rect2(posmod(x*40,600),posmod(y*40,600),40,40)
   if not explored:
    g.draw_texture_rect_region(STONE,r,texture_rect,Color(.16,.20,.24,1))
    continue
   if k==0:
    g.draw_texture_rect_region(STONE,r,Rect2(texture_rect.position+Vector2(0,627),texture_rect.size),Color(.48,.54,.56,1).darkened(1-light))
    if cave_bounds.has_point(c):
     g.draw_texture_rect_region(STONE,r,texture_rect,Color(.16,.20,.24,1))
    else:
     if world.at(c+Vector2i.UP)!=0:g.draw_rect(Rect2(p,Vector2(40,8)),Color(0,0,0,.22))
     if world.at(c+Vector2i.LEFT)!=0:g.draw_rect(Rect2(p,Vector2(5,40)),Color(0,0,0,.15))
   else:
    var damage=clampf(float(l.damage.get(id,0))/world.resistance(k),0,.99)
    # World-space strata are contiguous across solid cells. Only exposed boundaries
    # receive a cut edge; an unexcavated mountain never becomes a field of boulders.
    var source=texture_rect
    if z>=3:source.position+=Vector2(627,627)
    var wall_tint=Color(.16,.20,.24,1) if cave_bounds.has_point(c) else Color(.64,.74,.79,1).darkened(1-light)
    g.draw_texture_rect_region(STONE,r,source,wall_tint)
    if not cave_bounds.has_point(c) and world.at(c+Vector2i.DOWN)==0:
     var edge=Rect2(p+Vector2(0,22),Vector2(40,18))
     g.draw_texture_rect_region(STONE,edge,Rect2(Vector2(627+posmod(x*40,600),posmod(y*18,600)),Vector2(40,18)),Color(.59,.65,.68,1).darkened(1-light))
     g.draw_line(p+Vector2(0,22),p+Vector2(40,22),base.lightened(.27),1.5)
     g.draw_line(p+Vector2(0,40),p+Vector2(40,40),Color("131e25"),2)
    for side in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]:
     if not cave_bounds.has_point(c) and world.at(c+side)==0:
      var a=p+Vector2(40 if side==Vector2i.RIGHT else 0,0)
      var b=a+(Vector2(40,0) if side==Vector2i.UP else Vector2(0,40))
      g.draw_line(a,b,base.lightened(.22),2)
    if damage>0:
     var crack=PackedVector2Array([p+Vector2(9,3),p+Vector2(20,14),p+Vector2(15,22),p+Vector2(28,35)])
     g.draw_polyline(crack,Color("17242c"),1+damage*3)
     if damage>.4:g.draw_polyline(PackedVector2Array([p+Vector2(20,14),p+Vector2(30,13),p+Vector2(38,6)]),Color("17242c"),1+damage*2)
     if damage>.65:
      g.draw_polyline(PackedVector2Array([p+Vector2(15,22),p+Vector2(4,28),p+Vector2(0,25)]),Color("101d24"),2.5)
      for j in 3:
       var chip=p+Vector2(8+j*11,37)
       g.draw_colored_polygon(PackedVector2Array([chip,chip+Vector2(3,-4),chip+Vector2(7,0)]),base.lightened(.2))
    if k==5:
     # A dark band of bedded coal catches light along its sheared upper lip.
     var ridge=p+Vector2(0 if world.at(c+Vector2i.LEFT)==5 else 3+posmod(h,7),19+sin(x*.91+y*1.7)*7)
     var end=p+Vector2(40 if world.at(c+Vector2i.RIGHT)==5 else 35-posmod(h,4),19+sin((x+1)*.91+y*1.7)*7)
     var shoulder=ridge.lerp(end,.55)+Vector2(0,-3)
     g.draw_colored_polygon(PackedVector2Array([ridge,shoulder,end,end+Vector2(0,5),shoulder+Vector2(-4,8),ridge+Vector2(0,4)]),Color("171b23").darkened(1-light))
     g.draw_polyline(PackedVector2Array([ridge+Vector2(3,0),shoulder,end-Vector2(7,0)]),Color("66707c").darkened(1-light),1.1,true)
    elif k in [3,4,6]:
     var oc=ore_color(k).darkened(1-light)
     for j in [2,4,7][world.grade(c)]:
      var q=p+Vector2(9+(h+j*7)%24,9+(h/9+j*7)%20)
      var points=PackedVector2Array([q+Vector2(-3,1),q+Vector2(0,-7 if k==6 else -3),q+Vector2(4,0),q+Vector2(2,5)])
      g.draw_colored_polygon(points,oc);g.draw_line(q+Vector2(0,-4),q+Vector2(0,3),oc.lightened(.3),1)
    if c==aim and g.panel_id=="":
     # Highlight only the exposed cut face; the mountain remains one continuous mass.
     for side in Deepworks.DIRS:
      if world.at(c+side)!=0:continue
      var edge_a=p+Vector2(40 if side==Vector2i.RIGHT else 0,40 if side==Vector2i.DOWN else 0)
      var edge_b=edge_a+(Vector2(40,0) if side.y!=0 else Vector2(0,40))
      g.draw_line(edge_a,edge_b,Color("efd395"),2)
 if z==52:Deepworks.Strata.Court.draw_floor(g,world)
 if z==38 and not l.features.is_empty() and l.features[0].has("regulator_plan"):
  Deepworks.Strata.Court.Regulator.paint(g,world,l.features[0],Deepworks.Strata.Court.image_art("pavement"))
 if cave_bounds.has_area():CavernFloor.paint(g,world,cave_bounds,Headworks.LIMESTONE)
 var slope_anchor=Slope.anchor(world)
 var shared=Slope.joined_view(g.player,slope_anchor,z)
 var quarry=world.data.get("quarry",{})
 var upper_alpha=1. if z==0 else 0.
 if shared>0:
  upper_alpha=1.-Slope.lower_weight(world.center(Quarry.bench(quarry)),slope_anchor,shared,z)
 quarry_art.grooves(g,world,quarry,upper_alpha)
 if slope_anchor!=Vector2.INF:slope_art.paint(g,world,slope_anchor)
 # Large angular fragments briefly keep the broken face's volume before settling.
 for rock in rubble:
  var progress=1.0-rock.life/.42
  for j in 6:
   var q=rock.p+Vector2(8+j%3*12,8+j/3*18)+Vector2(j%3-1,j/3)*progress*14
   var size=(9.0+j%2*3)*(1-progress*.8)
   var tint=ore_color(rock.kind) if rock.kind in [3,4,5,6] and j%2==0 else color(rock.kind,z)
   g.draw_colored_polygon(PackedVector2Array([q+Vector2(-size,-size*.5),q+Vector2(size*.1,-size),q+Vector2(size,size*.2),q+Vector2(size*.2,size*.7)]),Color(tint,minf(1,rock.life*5)))
 # Inscriptions lie on the floor; landmark bodies join the actor depth sort below.
 for f in l.features:
  if f.found and Deepworks.landmark_type(f)==2:
   var x=0.0;var y=-INF;var count=0
   for part in world.landmarks():
    if is_same(part.feature,f):x+=part.p.x;y=maxf(y,part.p.y);count+=1
   if count>0:A.text(g,Vector2(x/count-60,y+30),"THE OATH STILL HOLDS",10,Color("b9b4a0"))
 var standing_ladders:Array=[]
 for link in world.data.links.values():
  if link.get("kind","")=="ramp" or z not in [int(link.upper),int(link.lower)]:continue
  var c=Vector2i(link.x,link.y)
  if not l.seen.has(Deepworks.key(c)):continue
  var p=Vector2(c)*40
  if link.get("kind","stair")=="ladder":
   var center=Deepworks.center(c)
   if z==int(link.upper):ladder_art.floor_hatch(g,center)
   else:standing_ladders.append({"kind":"standing_ladder","p":center+Vector2(0,-9)})
  else:preload("res://stair/flight.gd").draw(g,Rect2(p+Vector2(-3,1),Vector2(46,38)),1. if z==int(link.upper) else 0.)
  # Passage names and keys are shown in the contextual HUD, never over actors.
 HoldEstateCellar.draw(g)
 if z==0 and g.state.active_site=="hold":arrival_wall()
 HoldMineworks143.draw_floor(g)
 for prop in HoldMineworks143.props(world):HoldMineworks143.draw_prop(g,prop)
 for id in l.fixtures:
  var xy=id.split(",");lamp(Deepworks.center(Vector2i(int(xy[0]),int(xy[1]))))
 if z==0:
  if g.state.active_site=="claim":
   common_stair.paint(g,world,HoldMineEntrance.inside_position(world)+Vector2(0,39),118,true)
  else:HoldMineEntrance.draw_inside(g,HoldMineEntrance.inside_prop(world))
 works.draw()
 g.handworks.workshop.ground()
 for prop in HoldWorkplace98.props(g):HoldWorkplace98.draw_prop(g,prop)
 draw_haulage()
 var actors:Array=standing_ladders
 for part in world.landmarks():
  if part.feature.found or part.feature.has("court_plan") or part.feature.has("regulator_plan"):
   if (part.feature.has("court_plan") or part.feature.has("regulator_plan")) and not l.seen.has(world.key(world.cell(part.base))):continue
   var actor=part.duplicate();actor.p=part.base;actor.anchor=part.p;actors.append(actor)
 for a in g.agents:
  if crew_entry(a).get("estate_area160","mine")=="mine" and int(crew_entry(a).depth)==z:actors.append({"p":a.p,"agent":a})
 quarry_art.add_slab(actors,world,quarry,upper_alpha)
 if z==1 and upper_alpha>0 and not quarry.is_empty() and world.layer(0).seen.has(world.key(Quarry.bench(quarry))):
  for f in g.handworks.data().facilities:
   if f.get("quarry_bench",false):
    actors.append({"kind":"handwork","p":Vector2(f.x,f.y),"facility":f});break
 actors.append_array(Headworks.objects(g))
 actors.append_array(g.fight.objects())
 actors.append_array(g.handworks.objects())
 actors.append_array(HoldFirstShift.actors(g))
 actors.append_array(HoldWorkplace98.actors(g))
 actors.append_array(HoldAncestralClaim.actors(g))
 actors.append({"p":g.player,"player":true});actors.sort_custom(func(a,b):return a.p.y<b.p.y)
 for actor in actors:
  var p:Vector2=actor.p
  g.draw_set_transform(offset)
  if actor.get("kind","")=="standing_ladder":ladder_art.lower_ladder(g,p);continue
  if actor.get("kind","")=="quarry_slab":quarry_art.paint_slab(g,actor);continue
  if actor.get("kind","")=="handwork" and actor.get("facility",{}).get("quarry_bench",false):
   quarry_art.paint_bench(g,p,upper_alpha)
   var f=actor.facility
   if not f.job.is_empty():g.handworks.raw_sprite(f.job.raw,p+Vector2(10,-19),20)
   elif not f.raw.is_empty():g.handworks.raw_sprite(f.raw[0],p+Vector2(12,-16),15)
   continue
  if actor.get("kind","")=="headworks":Headworks.paint(g,actor);continue
  if actor.get("kind","")=="landmark":
   if actor.feature.has("court_plan") or actor.feature.has("regulator_plan"):
    Deepworks.Strata.Court.draw_prop(g,actor);continue
   if actor.feature.has("prop"):
    var prop=str(actor.prop)
    HoldFurnishings.draw(g,actor.anchor,prop,Color(1,1,1,HoldFurnishings.foreground_alpha(prop,actor.anchor,g.player)))
    continue
   g.surface.world.detail(int(actor.art),actor.anchor,float(actor.width),float(actor.height));continue
  if claim_tunnel and actor.get("kind","")=="handwork" and actor.has("raw") and actor.raw.kind=="stone":
   if z==1 and shared>.7 and slope_anchor!=Vector2.INF and p.x<slope_anchor.x:
    var toe=Slope.road_y(slope_anchor.x+Slope.RUN,slope_anchor)+Slope.FRONT
    if p.y<toe-40.:continue
   var size=16.5+posmod(int(actor.raw.id)*11,5)
   var foot=p+Vector2(posmod(int(actor.raw.id)*11,15)-7,6+posmod(int(actor.raw.id)*17,8))
   g.draw_set_transform(offset+foot,0,Vector2(1,.37))
   g.draw_circle(Vector2.ZERO,size*.51,Color(0,0,0,.35))
   g.draw_set_transform(offset)
   g.handworks.raw_sprite(actor.raw,foot,size)
   continue
  var elevation=0.0
  draw_contact_shadow(actor,offset)
  if actor.get("kind","")=="firstshift":HoldFirstShift.draw(g,actor,offset)
  elif actor.get("kind","")=="workplace98":HoldWorkplace98.draw_person(g,actor,offset)
  elif actor.get("kind","")=="rescue_crew":HoldAncestralClaim.draw(g,actor,offset)
  elif actor.get("kind","")=="fighter":g.fight.draw_enemy(actor.enemy)
  elif actor.get("kind","")=="handwork":
   var drawn=false
   if actor.has("raw") and not rubble.is_empty():
    for fracture in rubble:
     if fracture.get("raw_id",-1)!=actor.raw.id:continue
     var t=1.0-fracture.life/.42
     var base=Vector2(fracture.lip).lerp(p,smoothstep(0,1,t))-Vector2(0,sin(PI*t)*9)
     g.handworks.raw_sprite(actor.raw,base,lerpf(27,40,smoothstep(0,.65,t)))
     drawn=true;break
   if not drawn:g.handworks.draw_object(actor)
  elif actor.has("player"):
   if g.combat.armed:g.fight.draw_player(p+Vector2(0,12+elevation),1.0,offset);continue
   var profile=g.state.appearance.duplicate();profile.air_pose=0;profile.gait_time=g.gait_clock
   var pose=g.handworks.work_pose()+Vector2(0,12+elevation)
   var facing_dir=(contact-p).normalized() if strike_left>0 else g.surface.direction
   var action=1-strike_left/swing_duration if strike_left>0 else 0.0
   var animation=["mine_pick","shovel","axe","hammer"][g.tool] if strike_left>0 else ""
   if g.handworks.working:
    var station=g.handworks.facility()
    if not station.is_empty() and not station.job.is_empty():
     facing_dir=g.handworks.work_direction(station);action=fmod(float(station.job.progress),.42)/.42
     animation="saw" if station.kind=="saw" else "hammer"
    elif not g.handworks.field_raw.is_empty():
     facing_dir=Vector2(1,.45);action=fmod(float(g.handworks.field_raw.dressing),.7)/.7;animation="hammer"
     g.handworks.raw_sprite(g.handworks.field_raw,pose+Vector2(24,1),30)
   elif g.handworks.carry_action()!="":
    animation=g.handworks.drawn_carry();action=g.handworks.carry_phase();facing_dir=g.handworks.carry_direction(facing_dir)
   elif g.handworks.pushing():animation="push"
   if animation=="" or (strike_left>0 and g.mining_gun.selected):animation=g.hotbar.pose()
   HoldDrawnAnimation.paint(g,pose+offset,profile,facing_dir,g.walking_pose and strike_left<=0,g.gait_clock,1.0,offset,animation,action)
   g.draw_set_transform(offset)
   g.handworks.carried(pose)
   if strike_left>0 and g.mining_gun.selected:g.draw_line(pose+HoldFolk.muzzle(profile,facing_dir),contact,Color("c4f4e2"),3)
  else:
   var a=actor.agent
   if a.type=="bot":A.bot(g,p+Vector2(0,10),g.clock,a.work)
   else:
    var profile=g.state.npc(a.id);var assigned=works.model.destination(a.id)
    if a.work and not assigned.is_empty() and LivingWorks.room_role(assigned,works.model.data.furniture)=="workshop":
     var phase=fposmod(g.clock,.8)/.8
     HoldDrawnAnimation.paint(g,p+Vector2(0,12)+offset,profile,Vector2(1,.45),false,g.clock,1.0,offset,"hammer",phase)
    else:
     var phase=fposmod(1.5-float(a.cool)/maxf(.1,float(a.get("swing",.6))),1.0)
     HoldDrawnAnimation.paint(g,p+Vector2(0,12)+offset,profile,a.get("facing",Vector2.DOWN),not a.path.is_empty() or a.get("estate_walking160",false),float(a.get("gait",0)),1.0,offset,"pick" if a.work else "",phase)
    if g.state.active_site=="claim" and not HoldEstateFreight.orders(g).get(a.id,{}).get("cargo",{}).is_empty():HoldEstateFreight.draw_load(g,p)
    if works.masonry.data.jobs.has(a.id) and not a.work:works.masonry.carry(p,1,works.masonry.data.jobs[a.id].cargo)
    if works.model.data.assignments.has(a.id):A.text(g,p+Vector2(-35,-81),g.state.npc(a.id).first_name+" · "+works.model.data.folk[a.id].activity,10,Color("dfc695"))
 g.draw_set_transform(offset)
 if g.handworks.working:
  var station=g.handworks.facility()
  if not station.is_empty() and not station.job.is_empty():HoldDrawnAnimation.work_foreground(g,g.player+Vector2(0,12),g.state.appearance,g.handworks.work_direction(station),1.0,offset,"saw" if station.kind=="saw" else "hammer",fmod(float(station.job.progress),.42)/.42)
 works.masonry.foreground()
 for s in sparks:
  var tint=Color(s.color,clampf(s.life*4,0,1))
  if int(s.get("kind",2))==6:g.draw_line(s.p,s.p+s.v.normalized()*s.size*2,tint,2)
  elif int(s.get("kind",2))==1:g.draw_circle(s.p,s.size*1.8,Color(tint,.24*clampf(s.life*4,0,1)))
  else:g.draw_colored_polygon(PackedVector2Array([s.p,s.p+Vector2(s.size,-s.size*.6),s.p+Vector2(s.size*1.2,s.size*.5),s.p+Vector2(-s.size*.3,s.size*.4)]),tint)
 for m in messages:
  if m.get("raw_id",-1)>=0 and not g.handworks.data().loose.any(func(raw):return raw.id==m.raw_id):continue
  var label_pos:Vector2=m.p
  if absf(label_pos.x-g.player.x)<110:label_pos.y=minf(label_pos.y,g.player.y-64)
  A.text(g,label_pos,m.text,13,Color(1,.88,.62,minf(1,m.life)))
 if pulse>0:g.draw_arc(impact_point,4+(1-pulse/.14)*17,0,TAU,12,Color(1,.9,.7,pulse*5),2)
 g.draw_set_transform(Vector2.ZERO);A.draw_offset=Vector2.ZERO
 if not g.ui.visible or g.opening_scene is HoldQuestScene181:return
 g.draw_rect(Rect2(0,0,960,74),Color("0e202c"));g.draw_line(Vector2(24,73),Vector2(936,73),Color("63756c"))
 g.draw_rect(Rect2(0,462,960,36),Color(.04,.09,.12,.9));g.draw_rect(Rect2(0,498,960,42),Color("0e202c"))
 var district=HoldMineworks143.district_at(world,Deepworks.cell(g.player))
 var place=HoldMineworks143.label(z) if district.is_empty() else str(district.name)
 if cave_bounds.has_point(Deepworks.cell(g.player)):place=Headworks.JOURNAL
 # The quick bar starts at x=250; keep even wide custom names in this margin.
 var short_place=place
 while ThemeDB.fallback_font.get_string_size(short_place,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>218:
  place=place.left(place.length()-1);short_place=place+"…"
 A.text(g,Vector2(24,485),short_place,13,Color("eac98b"))
 var tool_name="Slagcaster" if g.mining_gun.selected else ["Pick","Shovel","Axe","Hammer"][clampi(g.tool,0,3)]
 if aim.x>=0 and g.panel_id=="" and not g.combat.armed:
  var k=world.at(aim);var d=float(l.damage.get(Deepworks.key(aim),0));var name=world.grade_label(aim)+" "+HoldData.TILES[k].name
  var stage="solid" if d<=0 else "scored" if d/world.resistance(k)<.4 else "split-ready" if d/world.resistance(k)<.65 else "deeply fractured"
  A.text(g,Vector2(720,480),(name.left(20)+"…" if name.length()>21 else name),11,ore_color(k))

 var headworks_target=Headworks.target(g)
 var court_record=Deepworks.Strata.Court.near_record(world,g.player)
 if g.panel_id=="" and court_record!="":
  g.draw_style_box(works.chip(),Rect2(20,82,242,25))
  A.text(g,Vector2(30,99),"E · Kindle the brazier" if court_record in ["west_lit","east_lit"] else "E · Inspect the gauge" if court_record=="pressure" else "E · Read the watch roll" if court_record=="desk" else "E · Inspect the supper tally",14,Color("f0d89f"))
 elif g.panel_id=="" and headworks_target!="":
  g.draw_style_box(works.chip(),Rect2(20,82,274,25))
  A.text(g,Vector2(30,99),Headworks.hint(g,headworks_target),14,Color("f0d89f"))
 elif g.panel_id=="" and HoldMineworks143.prompt(g)=="" and g.handworks.facility().is_empty() and g.handworks.closest(g.handworks.data().loose,65).is_empty() and g.handworks.data().carry.is_empty() and g.handworks.placing=="":
  g.draw_style_box(works.chip(),Rect2(20,82,470 if not haul.cart().is_empty() else 235,25))
  A.text(g,Vector2(30,99),"H · Cargo %d / %d%s" % [DeepHaul.amount(haul.bucket()),DeepHaul.BUCKET,"   Cart %d / %d · %s" % [DeepHaul.amount(haul.cart().cargo),DeepHaul.CART,"in hand" if haul.cart().hitched else "parked "+Deepworks.floor_tag(int(haul.cart().depth))] if not haul.cart().is_empty() else ""],12,Color("e3c993"))
 if stair_work>0:A.text(g,Vector2(360,400),"CARVING STAIRS… %d%%" % int((1-stair_work/1.2)*100),16,Color("ebcd8e"))
 if survey_open and g.panel_id=="":draw_survey()
 if not g.depth_nav.path.is_empty() and g.panel_id=="":
  A.text(g,Vector2(24,126),g.depth_nav.hint(),14,Color("ffe0a0"))
  for step in g.depth_nav.path:
   if step.z==z:g.draw_circle(Deepworks.center(Vector2i(step.x,step.y))-g.camera,3,Color("ffd27c"))
 works.hud()
 g.handworks.overlay();g.fight.overlay()
 if g.panel_id!="":g.draw_rect(Rect2(0,0,960,540),Color(.02,.045,.06,.55))
func lamp(p:Vector2):
 for r in [68,48,32,18]:g.draw_circle(p-Vector2(0,15),r,Color(1,.72,.35,.025))
 g.surface.prop(p+Vector2(0,12),3,42)
func draw_survey(canvas:Node2D=null):
 if canvas==null:canvas=g
 var z=world.depth();var c=Deepworks.cell(g.player)
 canvas.draw_rect(Rect2(708,112,228,270),Color("142934"));canvas.draw_rect(Rect2(708,112,228,270),Color("a58c5e"),false,1)
 A.text(canvas,Vector2(720,135),"SURVEY · LAYER BELOW",13,Color("edcc8c"))
 var lower=world.below(z)
 var why=world.descent_note(z)
 if why!="" or lower<0 or lower>=world.data.layers.size():
  var text=why if why!="" else "Close and reopen the survey to sound the next floor."
  canvas.draw_multiline_string(ThemeDB.fallback_font,Vector2(720,169),text,HORIZONTAL_ALIGNMENT_LEFT,198,14)
  return
 for y in range(-5,6):
  for x in range(-6,7):
   var k=world.at(c+Vector2i(x,y),lower)
   canvas.draw_rect(Rect2(720+(x+6)*16,150+(y+5)*16,15,15),ore_color(k) if k in [3,4,5,6] else color(k,lower))
 canvas.draw_rect(Rect2(720+6*16,150+5*16,15,15),Color("ffffff"),false,2)
 A.text(canvas,Vector2(720,347),"WHITE: YOUR X / Y",11,Color("c3d5c9"))
 A.text(canvas,Vector2(720,365),"V: CARVE   X: CLOSE",11,Color("c3d5c9"))

func camera_target()->Vector2:
 var near_wall=world!=null and world.depth()==0 and g.player.y<320
 var target=Vector2(clampf(g.player.x-480,0,Deepworks.W*40-960),clampf(g.player.y-(355 if near_wall or g.fight.giant_near() else 290),-200 if near_wall else 0,Deepworks.H*40-540))
 if world==null:return target
 var shared=Slope.joined_view(g.player,Slope.anchor(world),world.depth())
 if shared>0:
  var a=Slope.anchor(world)
  target.x=lerpf(target.x,clampf(a.x-480,0,Deepworks.W*40-960),shared*.93)
  target.y=lerpf(target.y,clampf(a.y-245,-200,Deepworks.H*40-540),shared*.93)
 return target

func unload():
 if g.zone!="mine":g.notify("Deliver cargo at the mine entrance.");return
 ensure();g.notify(haul.unload(g.player));unload_flash=.8;g.sound.effect("build");g.save_game()
func depart():
 ensure()
 if world.entrance(g.player):haul.unload(g.player)
 haul.park()
func haulage_panel():
 ensure()
 if g.zone!="mine":
  g.label(g.panel_body,"Enter the Deepworks to handle containers. Your personal cargo retains: "+DeepHaul.contents(haul.bucket()),16)
  return
 g.button(g.panel_body,"Raw loads · craft stockpiles, stonebreakers and handcarts [Shift+B]",func():g.open_panel("handworks"))
 g.label(g.panel_body,"Dress raw loads at a breaker or hold Shift+E in the field. This board handles finished loose materials and existing bulk wheelbarrows.",15)
 g.label(g.panel_body,"PERSONAL CARGO · %d / %d units" % [DeepHaul.amount(haul.bucket()),DeepHaul.BUCKET],20)
 g.label(g.panel_body,DeepHaul.contents(haul.bucket()),16)
 g.label(g.panel_body,"U: unload / cache · Shift+U: load piles · C: take / park cart. Overflow stays safe.",14)
 g.button(g.panel_body,"Unload [U]",func():unload();g.open_panel("haulage",false))
 if haul.cart().is_empty():
  g.button(g.panel_body,"Build wheelbarrow here · 6 timber + 2 iron · 320 units",func():
   if g.zone!="mine":g.notify("Build your wheelbarrow inside the mine.")
   elif haul.build_cart(g.player):g.notify("Wheelbarrow ready. C takes or parks it; nearby field dressing loads it.");g.sound.effect("build");g.save_game()
   else:g.notify("Needs 6 timber and 2 iron ingots in stores.")
   g.open_panel("haulage",false))
 else:
  var cart=haul.cart()
  g.label(g.panel_body,"WHEELBARROW · %d / %d · %s · (%d, %d)" % [DeepHaul.amount(cart.cargo),DeepHaul.CART,Deepworks.floor_tag(int(cart.depth)),cart.x/40,cart.y/40],20)
  g.label(g.panel_body,DeepHaul.contents(cart.cargo),16)
  g.button(g.panel_body,"Take / park wheelbarrow [C]",func():g.notify(haul.toggle_cart(g.player));g.save_game();g.close_panel())
  g.button(g.panel_body,"Tip nearby wheelbarrow into local stockpile",func():g.notify("Cached %d units." % haul.cache_cart(g.player));g.save_game();g.open_panel("haulage",false))
 g.button(g.panel_body,"Load nearby stockpiles into cart / personal cargo",func():g.notify("Loaded %d units." % haul.load_pile(g.player));g.save_game();g.open_panel("haulage",false))
 for a in haul.data.piles.values():
  if DeepHaul.amount(a.cargo)>0:g.label(g.panel_body,"Pile · %s (%d, %d) · %s" % [Deepworks.floor_tag(int(a.depth)),a.x,a.y,DeepHaul.contents(a.cargo)],14)
 g.label(g.panel_body,"Stores use the existing inventory and recipes. Entrance deliveries are available to forge, construction and trade. Returning home unloads your personal cargo and a nearby cart. Crews retain their provisioned delivery service. Parked equipment stays at its recorded location.",16)
 g.button(g.panel_body,"Living Works [O] · rooms / finishing / furnishings",func():g.open_panel("living"))
 g.button(g.panel_body,"Project ledger [L]",func():g.open_panel("projects"))
func project_panel():
 ensure();var project=haul.project()
 g.label(g.panel_body,"TRACKING · "+project.name,20)
 for item in project.cost:
  var need=int(project.cost[item]);var have=g.state.count(item)
  g.label(g.panel_body,"%s · %d / %d stored · %d in field · %d shortage" % [HoldData.ITEMS[item].name,have,need,haul.in_field(item),maxi(0,need-have)],16)
 if project.money>0:g.label(g.panel_body,"Crowns · %d / %d" % [g.state.money,project.money],16)
 g.label(g.panel_body,"Raw chunks need dressing at a breaker or in the field; processed cargo becomes usable on delivery. Tracking does not reserve or spend supplies. Existing research and workshop prerequisites still apply.",16)
 var choices=g.row(g.panel_body)
 for goal in [["cart","Wheelbarrow"],["iron","Iron"],["steel","Steel"],["assembly","Drive assembly"]]:
  g.small_button(choices,"Track · "+goal[1],func():g.state.hauling.project=goal[0];g.save_game();g.open_panel("projects",false))
 var building_choices=g.row(g.panel_body)
 for goal in [["bench","Workbench"],["anvil","Forge"],["rune","Ancestral pillar"],["stoneworking","Stoneworking"]]:
  g.small_button(building_choices,"Track · "+goal[1],func():g.state.hauling.project=goal[0];g.save_game();g.open_panel("projects",false))
 g.button(g.panel_body,"Open existing workshop / project",func():g.open_panel(project.panel))
func cargo_art(cargo:Dictionary,p:Vector2,limit:int=8):
 var slot=0
 for item in cargo:
  for j in mini(limit-slot,ceili(float(cargo[item])/20.0)):
   var at=p+Vector2((slot%3-1)*13,-int(slot/3)*8)
   if item in ["stone","dressed_stone"]:g.handworks.sprite(8,at,25)
   elif item=="rough_block":g.handworks.sprite(6,at,27)
   else:HoldItemArt.draw(g,Rect2(at-Vector2(12,22),Vector2(24,22)),HoldItemArt.item_index(item),HoldItemArt.tint(item))
   slot+=1
  if slot>=limit:break
func draw_haulage():
 for a in haul.data.piles.values():
  if int(a.depth)!=world.depth() or DeepHaul.amount(a.cargo)==0:continue
  var p=Deepworks.center(Vector2i(a.x,a.y))+Vector2(0,18)
  if not world.layer().seen.has(Deepworks.key(Vector2i(a.x,a.y))):continue
  g.handworks.sprite(2,p,58);cargo_art(a.cargo,p+Vector2(0,-10))
  A.text(g,p+Vector2(-18,18),str(DeepHaul.amount(a.cargo))+" units",10,Color("e1c997"))
 if not haul.cart().is_empty() and int(haul.cart().depth)==world.depth():
  var cart=haul.cart();var p=haul.cart_pos()+Vector2(28,10) if cart.hitched else haul.cart_pos()
  if not cart.hitched:
   g.handworks.sprite(5,p,90);cargo_art(cart.cargo,p+Vector2(15,-28))
  A.text(g,p+Vector2(-24,23),"%d / 320" % DeepHaul.amount(cart.cargo),10,Color("ecd39e"))

