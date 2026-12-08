class_name HoldFirstVisit99
extends RefCounted
# Optional opening; all work, stock and larger milestones remain in their existing owners.
const FORGE_BRIEF="WASD to walk · E to interact · J for your journal"
const TASKS=[
 ["Find your feet","Walk around the entrance bay with WASD or the arrow keys. The north stairs lead back to the High Trail."],
 ["Check your pack","Press I to see your tools and supplies. Close it with Escape. Menus pause the world."],
 ["A stone on your shoulder","Select the pick [1], face exposed stone and hold left mouse while standing still. Press E beside a freed stone load to lift it."],
 ["A place for raw stone","Carry your load to the borrowed rack on the WEST side of the entrance bay. Press E to put it down there. The eastern crew stock belongs to the hold."],
 ["Your first useful stone","Stand beside the western stonebreaker and hold E. It takes a load from the rack and works it into usable stone. New output enters your pack; E collects any older output left on a bench."]
]
static func active(s)->bool:return s.surface.has("first_visit99")
static func data(s)->Dictionary:return s.surface.get("first_visit99",{})
static func lodge_intro(s)->bool:return active(s) and bool(data(s).get("lodge_intro",false))
static func first_morning(s)->bool:
 if HoldFrontier103.family(s):return s.opening<=1 and not data(s).get("rewarded",false) and not HoldFrontier103.data(s).permit and int(HoldAncestralClaim.data(s).get("stage",0))==0 and not HoldFrontier103.data(s).home169.visited
 if not lodge_intro(s) or data(s).get("rewarded",false) or s.opening>1:return false
 if int(HoldAncestralClaim.data(s).get("stage",0))>0:return false
 if HoldFrontier103.active(s):
  var town=HoldFrontier103.data(s)
  if town.get("permit",false) or town.get("home_reward",false):return false
 return true
static func begin(g):
 var s=g.state
 s.surface.first_visit99={"done":{},"guided":true,"focus":"lodge","rewarded":false,"bay_found":false,"bay_warm":false,"bay_worked":false,"lodge_intro":true,"intro_pending":not g.skip_arrival and g.capture_mode=="","intro_beat":0,"ivar_spoken":false,"ivar_departed":false,"room_seen":false,"work_started":false,"home_made":false,"origin":[0.0,0.0]}
 HoldStory183.data(s).arrivals=true
 HoldGreatClaim102.begin(s)
 HoldFrontier103.begin(g)
 HoldFrontier103.settle_home(g,true)
 HoldCampaign138.begin(s)
 HoldRestoration139.begin(s)
 s.opening=1;s.tracked_npc=""
 var q=HoldOnboarding.ensure(s)
 q.fresh=false;q.stage=3;q.arrival_seen=true;q.escort_pending=false;q.settle_required=false;q.combat=true
 s.add("wood",6)
 HoldFirstShift.data(g).accepted=false;HoldFirstShift.data(g).kit=true;HoldFirstShift.data(g).guided=true
 g.surface.enter(HoldFrontier103.lodge(s),Vector2(480,490))
 g.notify(FORGE_BRIEF)
 g.save_game()
static func meet_ivar(g):
 if not lodge_intro(g.state):return
 var q=data(g.state)
 if not q.get("ivar_spoken",false):q.ivar_spoken=true;g.save_game()
static func leave_lodge(g):
 if not lodge_intro(g.state):return
 data(g.state).ivar_departed=true
static func room_entered(g):
 if not lodge_intro(g.state):return
 var q=data(g.state)
 if not q.get("room_seen",false):
  q.room_seen=true;q.ivar_departed=true
  g.notify("Your room in the lodge · bed, chest and desk are ready · O opens furnishing plans.")
static func mine_entered(g):
 if HoldFrontier103.family(g.state) and g.state.active_site!="hold":return
 if not lodge_intro(g.state):return
 var q=data(g.state)
 if q.get("work_started",false):return
 q.work_started=true;q.origin=[g.player.x,g.player.y];q.ivar_departed=true
 if not q.get("morning_choice",false) and q.focus in ["lodge","homestead"]:q.focus="basics"
 if g.depth_nav.explore.enabled:g.depth_nav.toggle_view()
 g.notify("Old Workings · the western rack and stonebreaker are on loan. J has Ivar’s work steps.")
static func furnished(g,kind:String):
 if not lodge_intro(g.state):return
 var q=data(g.state)
 if q.get("home_made",false):return
 q.home_made=true
 if q.get("rewarded",false) and q.focus=="home":q.focus="bay"
 g.notify("A place of your own: "+HoldFurnishings.ITEMS[kind].title+" built. J has your next leads.")
static func step(s)->int:
 var q=data(s)
 for i in TASKS.size():
  if not q.get("done",{}).get(str(i),false):return i
 return TASKS.size()
static func seen_pack(s):
 if active(s):data(s).pack_seen=true
static func tick(g):
 if not active(g.state):return
 var q=data(g.state);var changed=false;var f=HoldFirstShift.data(g).facts
 if lodge_intro(g.state) and not q.get("work_started",false):
  if g.zone == "mine":
   if HoldFrontier103.family(g.state) and g.state.active_site!="hold":return
   if g.deep.world.data.get("headworks_arrival", false) and g.player.distance_to(Deepworks.center(Deepworks.ENTRY)) > 240: return
   mine_entered(g);changed = true
  else:return
 var origin=Vector2(q.origin[0],q.origin[1])
 var checks=[g.zone!="mine" or g.player.distance_to(origin)>80,q.get("pack_seen",false),f.get("lift",false),f.get("stock",false),q.get("stone_finished",false) if q.get("morning_choice",false) else f.get("collect",false)]
 for i in checks.size():
  if checks[i] and not q.done.get(str(i),false):q.done[str(i)]=true;changed=true
 if step(g.state)==TASKS.size() and not q.rewarded and (not q.get("morning_choice",false) or HoldFirstShift.data(g).get("accepted",false)):
  q.rewarded=true
  if q.focus=="basics" and not q.get("morning_choice",false):q.focus="homestead" if HoldFrontier103.family(g.state) else "home" if lodge_intro(g.state) and not q.get("home_made",false) else "bay"
  for item in {"stone":4,"iron":3,"coal":2}:g.state.add(item,{"stone":4,"iron":3,"coal":2}[item])
  if lodge_intro(g.state):
   g.state.money+=20;g.state.add("wood",4)
   g.notify("First shift complete · 20 crowns and supplies for your home earned. "+("J has your next lead." if q.get("home_made",false) or HoldFrontier103.family(g.state) else "Return to your quarters · O opens plans."))
  else:g.notify("First shift learned. Your repair allowance: 4 stone, 3 iron, 2 coal. J has a lead on an old workplace.")
  g.sound.effect("quest",-18);changed=true
 if g.state.active_site=="hold" and HoldWorkplace98.active(g):
  var bay=HoldWorkplace98.data(g)
  for pair in [["bay_found",bay.get("found",false)],["bay_warm",HoldWorkplace98.warm(g)],["bay_worked",int(bay.get("cuts",0))>0]]:
   if pair[1] and not q.get(pair[0],false):q[pair[0]]=true;changed=true
  if q.bay_worked and q.focus=="bay":
   q.focus="free";g.notify("Hammering in the old bay again. You have made a place useful. J holds longer ambitions whenever you want them.")
 if changed:g.save_game()
static func bay_hint(g)->String:
 var q=data(g.state)
 if not q.bay_found:return "Find the old cutters' bay · south of the entrance, through the fallen passage · J"
 if not q.bay_warm:return "Repair the old hearth · O → Furnish → Forge hearth & anvil, then E to add coal · J"
 return "Supply the old bay's rack with raw stone, then give Odrin room to work · J"
static func opening_route(g)->bool:
 # Presentation only: completed work and a deliberately chosen trade take precedence.
 var s=g.state
 if not HoldFrontier103.active(s) or not lodge_intro(s) or s.opening>=2:return false
 var q=data(s);var town=HoldFrontier103.data(s)
 if HoldFrontier103.family(s):return not town.permit and q.get("focus","")!="work" and int(HoldAncestralClaim.data(s).get("stage",0))==0
 return q.get("focus","")!="work" and not HoldFrontier103.provisional(s) and not town.get("permit",false) and not town.get("home_reward",false) and HoldWork132.contributions(s)<2 and int(HoldAncestralClaim.data(s).get("stage",0))==0
static func opening_lead(g)->Dictionary:
 var q=data(g.state)
 if HoldFrontier103.family(g.state):return family_lead(g)
 if q.get("rewarded",false):
  if not q.get("home_made",false) and q.get("focus","")=="home":
   return {"title":"A corner that is yours","art":"wood","hint":"Your first twenty crowns are yours, along with timber and stone for your room. Upstairs in the bunkhouse, press O and place a chair, lamp or table on a green position. Right-click cancels without spending.","goal":"Your own corner · O: place a chair, lamp or table" if HoldFrontier103.private_room(g) else "First wages earned · return to your room above the bunkhouse · J"}
  return HoldLedger137.forge_lead(g.state)
 if g.zone=="mine" and q.get("work_started",false):
  var n=mini(step(g.state),4)
  return {"title":TASKS[n][0],"art":"stone","hint":TASKS[n][1],"goal":TASKS[n][0]+" · J: help"}
 if not q.get("ivar_spoken",false):return {"title":"A word with Ivar","art":"wood","hint":"Ivar is beside the bunkhouse hearth. Walk over and press E to introduce yourself.","goal":"Speak with Ivar by the bunkhouse hearth · E"}
 if not q.get("room_seen",false):return {"title":"A room upstairs","art":"wood","hint":"Take the stairs inside the bunkhouse. Your bed, chest and desk are ready; you can leave your things and look around before work.","goal":"Bunkhouse stairs → your room above · J"}
 return {"title":"The path to Old Workings","art":"stone","hint":"Leave the bunkhouse and follow the northern town path to Old Workings. At the mine entrance, press E. The borrowed rack and stonebreaker are on the west side of the entrance bay.","goal":"Northern town path → Old Workings · J"}
static func opening_card(g):
 if HoldFrontier103.family(g.state):family_card(g);return
 var lead=opening_lead(g);var q=data(g.state)
 var card=HoldMenuView.section(g.panel_body,"Your first wages" if q.get("rewarded",false) and not q.get("home_made",false) and q.get("focus","")=="home" else "Your next step")
 HoldMenuView.illustrated_text(card,lead.art,lead.title,lead.hint)
 if not q.get("rewarded",false) and q.get("ivar_spoken",false):g.label(card,"First shift pay: 20 crowns and room supplies. Take your time; there is no deadline.",15,Color("a7dfcb"))
 if q.get("rewarded",false) and not q.get("home_made",false) and q.get("focus","")=="home":
  g.label(card,"Furnishing can wait. Your room and supplies will still be here.",15)
  g.small_button(card,"See what Borin needs first",func():q.focus="bay";g.save_game();g.refresh_panel())
  g.small_button(card,"Choose a trade instead",func():q.focus="work";g.save_game();g.refresh_panel())
 elif q.get("rewarded",false):
  g.small_button(card,"Review the Hold’s Ledger",func():g.open_panel("great_claim102"))
static func goal(g)->String:
 if not active(g.state):return ""
 var q=data(g.state)
 if HoldFrontier103.family(g.state) and q.guided and not HoldFrontier103.data(g.state).permit and int(HoldAncestralClaim.data(g.state).get("stage",0))==0:
  return HoldWork132.goal(g.state) if q.focus=="work" and HoldWork132.goal(g.state)!="" else family_lead(g).goal
 if HoldFrontier103.active(g.state) and q.guided:
  if opening_route(g):return opening_lead(g).goal
  if g.zone=="mine" and q.get("work_started",false) and not q.get("rewarded",false):
   var n=step(g.state)
   return "First shift · %d/5 · %s · J: help" % [mini(n+1,5),TASKS[mini(n,4)][0]]
  if q.get("rewarded",false) and not q.get("home_made",false) and q.focus=="home" and not HoldFrontier103.family(g.state):
   return "Your own corner · O: place a chair, lamp or table" if HoldFrontier103.private_room(g) else "First wages earned · return to your room above the bunkhouse · J"
  if not q.get("ivar_spoken",false) and not HoldFrontier103.family(g.state):return "First morning · speak with Ivar by the bunkhouse hearth · E"
  if not q.get("room_seen",false) and not HoldFrontier103.family(g.state):return "First morning · bunkhouse stairs → your room above · J"
  if not q.get("rewarded",false) and not HoldFrontier103.family(g.state):return "First shift · northern town path → Old Workings · J"
  if q.focus=="work" and not HoldMountain104.eligible(g.state) and HoldWork132.goal(g.state)!="":return HoldWork132.goal(g.state)
  if not HoldFrontier103.data(g.state).permit:return "Household recognition · two civic projects or trade seals → Ivar’s shift book · J"
  if HoldMountain104.eligible(g.state):
   var stage=int(HoldAncestralClaim.data(g.state).stage)
   if stage==0:return "A runner from the mine · visit Ivar’s shift book · J"
   if stage<3:return "The mountain remembers · rescue the trapped survey crew · J"
   if stage in [3,4] and not HoldRestoration139.witnessed(g.state):return "The North Crossing · "+HoldRestoration139.goal(g.state)+" · M"
   if stage<5:return "The mountain remembers · survivors and ancestral evidence · J"
  if HoldCampaign138.recognized(g.state):return "Hands of the hold · campaign foundations %d/%d · M: Ledger" % [HoldCampaign138.progress(g.state),HoldCampaign138.foundations(g.state).size()]
  return "Your household plot · east road · O: design and build your home · J"
 if not q.guided:return "Explore at your own pace · J: resume guidance or choose a goal"
 match str(q.focus):
  "lodge":
   if not q.get("ivar_spoken",false) and not q.get("ivar_departed",false):return "First morning · Speak with Ivar by the lodge hearth · E"
   if not q.get("room_seen",false):return "First morning · Visit your room through the lodge's north door · E"
   return "First shift · King's Gate → High Trail → Old Workings · J: directions"
  "home":
   if g.surface.area=="room:home" and g.zone!="mine":return "Your own corner · O: furnish your room · choose a chair, lamp or table"
   return "Your own corner · return to the miners' lodge in Hearthward · J: directions"
  "basics":
   var n=step(g.state)
   return "First visit · %d/%d · %s · J: help" % [mini(n+1,5),5,TASKS[n][0]] if n<5 else "The basics are yours · J: choose what comes next"
  "bay":return bay_hint(g)
  "reference":return "Earn Ivar's reference · three hold commissions · J: requirements"
  "charter":return "A mountain of your own · survey office after Ivar's reference · J"
  "hold":return "A home and a working hold · your claim ledger [M] · J"
  "ship":return "The First Fortune · build your hold and launchyard · M: requirements"
 return "Make yourself at home · mine, build, explore or meet the hold · J: ambitions"
static func focus(g,id:String):
 var q=data(g.state);q.focus=id;q.guided=true;g.save_game();g.refresh_panel()
static func journal(g):
 if HoldFrontier103.active(g.state):
  frontier_journal(g);return
 var s=g.state;var q=data(s);var n=step(s)
 var before_shift=lodge_intro(s) and not q.get("work_started",false)
 g.label(g.panel_body,"FIRST VISIT TO THE HOLD",22,Color("edc98a"))
 g.label(g.panel_body,"A bunk by the shared hearth, a room to make your own, and honest work in the mountain. No deadlines; explore and return to any step whenever you like." if before_shift else "Ivar has put your name on the shift book and lent you a place at the western benches. Learn a little, then make this life your own. No deadlines; you can leave any task and return later." if n<5 else "The basics are yours. Follow a lead, choose a longer ambition, or take the afternoon for yourself.",16)
 var nav=g.row(g.panel_body)
 g.small_button(nav,"Take a break from guidance" if q.guided else "Resume guidance",func():q.guided=not q.guided;g.save_game();g.refresh_panel())
 g.small_button(nav,"Close journal · play",g.close_panel)
 if before_shift:
  var arrival=HoldMenuView.section(g.panel_body,"A place to begin")
  g.label(arrival,("✓ " if q.get("ivar_spoken",false) else "○ ")+"Speak with Ivar beside the lodge hearth. E talks; you may explore without waiting.",15)
  g.label(arrival,("✓ " if q.get("room_seen",false) else "○ ")+"Visit your private room through the north door. The bed, chest and desk are yours to use.",15)
  g.label(arrival,"First shift: leave the lodge into Hearthward, go through King's Gate to the High Trail, then enter Old Workings at the northern mine. G gives directions. The western rack and stonebreaker are loaned to you.",15)
  g.label(arrival,"Your first completed load earns 20 crowns and materials for a furnishing. Your own mountain and homestead are longer ambitions, not a deadline.",15)
  g.small_button(arrival,"Follow the first morning",func():focus(g,"lodge"))
 elif n<5:
  var card=HoldMenuView.section(g.panel_body,"A small beginning · task %d of 5" % (n+1))
  g.label(card,TASKS[n][0],19,Color("edc98a"));g.label(card,TASKS[n][1],16)
  g.label(card,"Take as long as you like. J reopens this page; G gives directions outside.",14)
  g.small_button(card,"Follow the basics",func():focus(g,"basics"))
 else:
  g.label(g.panel_body,goal(g),17,Color("edc98a"))
  g.label(g.panel_body,"✓ Repair allowance received: 4 stone, 3 iron and 2 coal.",14,Color("a7dfcb"))
 if n<5 and not before_shift:
  for i in TASKS.size():g.label(g.panel_body,("✓ " if q.done.get(str(i),false) else "○ ")+TASKS[i][0],14)
 elif n>=5:
  if lodge_intro(s):
   var home=HoldMenuView.section(g.panel_body,"A little place of your own")
   g.label(home,("✓ " if q.get("home_made",false) else "○ ")+"Furnish your room in the miners' lodge. From the mine, return to the High Trail, enter Keldrath, and find the lodge on Hearthward's northwestern street.",15)
   g.label(home,"In your room press O, choose a chair, lamp or table, and left-click a green position within reach. Right-click cancels without spending. Your first shift paid 20 crowns and supplied timber and stone.",15)
   if not q.get("home_made",false):g.small_button(home,"Follow the room project",func():focus(g,"home"))
  var bay=HoldMenuView.section(g.panel_body,"A hearth under the dust · a first project")
  g.label(bay,"Ivar's note: 'There was a cutters' bay south of the entrance, beyond the fallen supply passage. Slatehand's people worked there. If the old hearth survives, Odrin might know what to do with it.'",16)
  g.label(bay,("✓ " if q.bay_found else "○ ")+"Open the fallen passage and step into the bay. Follow the old corridor south from the entrance, mining the rock that blocks it.",15)
  g.label(bay,("✓ " if q.bay_warm else "○ ")+"At the damaged hearth: O → Furnish → Forge hearth & anvil. Place it on the old plinth (4 stone, 3 iron); close plans and press E there to add 1 coal.",15)
  g.label(bay,("✓ " if q.bay_worked else "○ ")+"Put a raw stone load into the bay's rack. Keep the passage and bench clear. Odrin works 08:00–18:00, with a noon break; return later if he is away.",15)
  g.label(bay,"Warmth lasts half an hour of active play. The furniture and work remain when it cools. No deadline or failure penalty. E beside Odrin lets you talk.",14)
  if not q.bay_worked:g.small_button(bay,"Follow the old bay lead",func():focus(g,"bay"))
 if HoldGreatClaim102.active(s):g.button(g.panel_body,"Great Claim · civic ledger",func():g.open_panel("great_claim102"))
 var goals=HoldMenuView.section(g.panel_body,"Longer ambitions · choose your own pace")
 for spec in [["reference","A trusted pair of hands",s.opening>=4,"Finish Ivar's three commissions: coal for the forge, stone and timber for the lift, then smelted metal for the conduits. These earn wages and a reference."],["charter","A mountain with your name on it",s.claim_id!="","With the reference, visit the survey office in Keldrath. Compare the mountains before buying a charter; prices begin at 240 crowns."],["hold","A place for your people",s.camp_stage>=3,"On your claim, M shows the foundation, workshop and freight beacon. Build at your pace; recruit help at the Copper Kettle when you can afford it."],["ship","The First Fortune",s.launched,"Establish your hold, recruit and assign an engineer, then work toward the keel and launchyard stages in M. A long-term ambition, not today's homework."]]:
  g.label(goals,("✓ " if spec[2] else "○ ")+spec[1],18,Color("a7dfcb") if spec[2] else Color("edc98a"))
  g.label(goals,spec[3],15)
  if spec[0]=="reference" and s.opening<4:
   var job=HoldCampaign.JOBS[s.opening-1]
   g.label(goals,"%d / 3 delivered · Next: %s · %s" % [s.opening-1,job.name,HoldData.cost_text(job.cost)],15)
  if not spec[2]:g.small_button(goals,"Track · "+spec[1],func():focus(g,spec[0]))
 g.button(g.panel_body,"Ivar's commissions · requirements & delivery",func():g.open_panel("commissions_detail"))
 g.button(g.panel_body,"Local lessons · timber, fishing, craft and more",func():g.open_panel("guidance"))
 g.label(g.panel_body,"Free afternoons: walk north out of the mine to the High Trail; Pinewood is south, Keldrath west. Talk to people, chop timber, try fishing or improve your worksite. F6 tries the optional mine exploration camera; F7 opens its controls. Combat never consumes work energy.",15)
 g.small_button(g.panel_body,"Just let me explore",func():focus(g,"free"))

static func frontier_journal(g):
 var q=data(g.state)
 if HoldFrontier103.family(g.state) and not HoldFrontier103.data(g.state).permit and int(HoldAncestralClaim.data(g.state).get("stage",0))==0:
  family_card(g)
  if q.focus=="work":HoldWorkView132.summary(g)
  g.small_button(g.panel_body,"Take a break from guidance" if q.guided else "Resume guidance",func():q.guided=not q.guided;g.save_game();g.refresh_panel())
  return
 if opening_route(g):
  opening_card(g)
  var nav=g.row(g.panel_body)
  g.small_button(nav,"Take a break from guidance" if q.guided else "Resume guidance",func():q.guided=not q.guided;g.save_game();g.refresh_panel())
  g.small_button(nav,"Close journal",g.close_panel)
  if q.get("rewarded",false):
   g.small_button(g.panel_body,"Town services",func():g.open_panel("frontier103"))
   var other=HoldMenuView.disclosure(g,g.panel_body,"Other plans, when you are ready","first_hour_other_plans")
   if other!=null:
    g.label(other,"The town has other work, and your room remains yours. Choose a trade or browse the book whenever you like.",15)
    g.small_button(other,"Choose a trade",func():q.focus="work";g.save_game();HoldWorkView132.open(g))
    g.small_button(other,"Browse the Hold’s Ledger",func():g.open_panel("great_claim102"))
  return
 HoldClaim127.panel(g)
 if HoldMountain104.eligible(g.state) or int(HoldAncestralClaim.data(g.state).stage)>0:HoldMountain104.panel(g)
 HoldWorkView132.summary(g)
 var s=g.state
 var nav=g.row(g.panel_body)
 g.small_button(nav,"Town services",func():g.open_panel("frontier103"))
 g.small_button(nav,"Take a break from guidance" if q.guided else "Resume guidance",func():q.guided=not q.guided;g.save_game();g.refresh_panel())
 if not HoldFrontier103.opportunities(g.state):return
 HoldFrontier103.letter(g)
 var ambitions=HoldMenuView.disclosure(g,g.panel_body,"Longer ambitions","journal135_ambitions")
 if ambitions!=null:
  HoldMenuView.illustrated_text(ambitions,"wood","A home you build","Your home is yours to develop. Two civic projects or trade seals earn household recognition from Ivar. Your upstairs room stays available.")
  g.label(ambitions,"Build a home with a bed and a nearby lamp or hearth. Register it for 60 marks. The campaign milestones in the Hold’s Ledger lead to Ivar’s rescue.",15)
  g.small_button(ambitions,"View Hold’s Ledger",func():g.open_panel("great_claim102"))

static func family_lead(g)->Dictionary:
 var s=g.state;var q=data(s);var home=HoldFrontier103.data(s).home169
 if q.focus=="free":return {"title":"Your morning in Stonebridge","art":"wood","hint":"Help Borin relight the forge, see the cottage your parents bought, or earn 20 crowns at the Old Workings. You can explore and choose later.","goal":""}
 if q.focus=="forge":
  var lead=HoldLedger137.forge_lead(s)
  if not HoldLedger137.data(s).inspected and not HoldLedger137.complete(s,"forge") and g.zone!="mine":
   if g.surface.area==HoldFrontier103.lodge(s):
    lead.goal="A hearth gone cold · Walk out the south door of the bunkhouse"
   elif g.surface.area=="trail":
    lead.goal="A hearth gone cold · Follow the main street to the communal forge"
   elif HoldForge147.active(g):
    lead.goal="A hearth gone cold · Press E at the hearth to inspect it"
  return lead
 if q.focus=="basics" and q.rewarded:return {"title":"First shift paid","art":"stone","hint":"You earned 20 crowns and supplies at the stonebreaker. Your pay is already in your pack.","goal":""}
 if q.focus=="basics" and not q.rewarded:
  var n=mini(step(s),4)
  return {"title":"Paid work · "+TASKS[n][0],"art":"stone","hint":shift_hint(g),"goal":("South bunkhouse door → north path to Old Workings" if g.surface.area==HoldFrontier103.lodge(s) else "North path → Old Workings entrance") if g.zone!="mine" or s.active_site!="hold" else TASKS[n][0]+" · J: help"}
 if not home.visited:
  return {"title":"Old Stonewright's Rise","art":"wood","hint":"Your parents bought the old holding for you. Ivar can show you around, or leave the bunkhouse and follow the eastern road across the bridge. The cottage stands farther east, beside the masonry yard.","goal":("Your own holding · south door, then east across the bridge" if g.surface.area==HoldFrontier103.lodge(s) else "Old Stonewright’s Rise · follow the masonry lane east to the cottage" if g.surface.area=="claim" else "Old Stonewright’s Rise · cross the east bridge")}
 if q.focus=="homestead" and home.visited:return {"title":"Old Stonewright’s Rise · visited","art":"wood","hint":"Your cottage is yours to return to. Step inside for your bed and storage chest. Furnish whenever you like.","goal":""}
 if not home.seeded:return {"title":"Your own holding","art":"wood","hint":"Your ground, buildings and belongings remain yours. O opens building plans. Improve or furnish at your own pace; a finished home with a bed and light can be registered with Ivar after two civic contributions.","goal":"Your own holding · O: build and furnish · J: choose an ambition"}
 return {"title":"A place to make your own","art":"wood","hint":"The cottage is yours. O opens your plans for furniture, lighting and storage. The road back to Stonebridge is there whenever you want company or paid work.","goal":"Old Stonewright's Rise · O: building plans · J: choose an ambition"}
static func shift_hint(g)->String:
 if data(g.state).rewarded:return "Your 20 crowns and supplies have been paid."
 var directions="Take the north path from Stonebridge to Old Workings. "
 if g.surface.area==HoldFrontier103.lodge(g.state):directions="Out the south bunkhouse door, then north to Old Workings. "
 if g.zone=="mine" and g.state.active_site=="hold":
  return TASKS[mini(step(g.state),4)][1]+" The western stonebreaker pays 20 crowns, 4 wood, 4 stone, 3 iron and 2 coal."
 var status="Your stone shift is underway. " if HoldFirstShift.data(g).get("accepted",false) else ""
 return status+directions+"Walk the entrance bay and check your pack (I). Use the pick on ordinary stone by the west wall, then lift the loose stone with E. Deposit it at the western rack with E, then hold E at the western stonebreaker. Finishing the work pays 20 crowns, 4 wood, 4 stone, 3 iron and 2 coal at the bench."

static func morning_marker(g)->Dictionary:
 var q=data(g.state)
 if g.zone=="mine" or not HoldFrontier103.family(g.state) or not q.guided:return {}
 if q.focus=="forge":return forge_marker(g)
 if q.focus not in ["basics","homestead"]:return {}
 var home=q.focus=="homestead"
 if (home and HoldFrontier103.data(g.state).home169.visited) or (not home and q.rewarded):return {}
 var label="Old Stonewright’s Rise" if home else "Old Workings"
 var area=g.surface.area
 if area==HoldFrontier103.lodge(g.state):return {"p":HoldRoomLayout.exit_point(area),"label":"South door · "+label}
 if area=="trail":
  for link in g.surface.roads.links(area):
   if link.target==("claim" if home else "mine"):return {"p":link.p,"label":label}
 if area=="claim" and home:return {"p":HoldFrontier103.HOME_DOOR,"label":"Your cottage"}
 return {}

static func forge_marker(g)->Dictionary:
 var s=g.state
 if g.zone=="mine" or not HoldFrontier103.family(s):return {}
 var q=data(s)
 if not q.guided or q.focus!="forge" or s.opening>=2 or HoldLedger137.data(s).inspected or not opening_route(g):return {}
 var area=g.surface.area
 if area==HoldFrontier103.lodge(s):
  return {"p":HoldRoomLayout.exit_point(area),"label":"Bunkhouse exit"}
 if area=="trail":
  var forge=g.surface.architecture.record(str(HoldFrontier103.data(s).buildings.forge))
  if not forge.is_empty():return {"p":Vector2(forge.x,forge.y),"label":"Communal forge","lift":108}
 if HoldForge147.active(g):
  var hearth=HoldForge147.forge_position(g)
  if hearth!=Vector2.INF:return {"p":hearth+HoldForge147.Layout.data.furnace_access,"label":"Cold hearth","lift":105}
 return {}

static func family_card(g):
 var q=data(g.state);var lead=family_lead(g)
 var title=HoldLedger137.PROJECTS.forge.title if q.focus=="forge" and not HoldLedger137.complete(g.state,"forge") else lead.title
 HoldMenuView.illustrated_text(g.panel_body,lead.art,title,lead.hint)
 if q.focus=="forge" and HoldLedger137.data(g.state).inspected and not HoldLedger137.complete(g.state,"forge"):
  g.label(g.panel_body,HoldLedger137.coal_summary(g.state),15)
 var s=g.state
 var home=HoldFrontier103.data(s).home169
 var tracks=g.row(g.panel_body)
 if not HoldLedger137.complete(s,"forge"):g.small_button(tracks,"Track Borin’s forge",func():focus(g,"forge"))
 if not home.visited:g.small_button(tracks,"Track the cottage visit",func():focus(g,"homestead"))
 if not q.rewarded:g.small_button(tracks,"Track the paid first shift",func():focus(g,"basics"))
 var forge=HoldLedger137.forge_lead(s)
 if q.focus!="forge":g.label(g.panel_body,forge.title+" · "+forge.hint,15)
 g.label(g.panel_body,"You have visited your cottage. The bed and chest are yours." if home.visited else "Your parents bought Old Stonewright’s Rise for you. Cross the east bridge and follow the masonry lane to your cottage.",15)
 if q.focus!="basics":g.label(g.panel_body,shift_hint(g),15)
 if q.focus!="free":g.small_button(g.panel_body,"Explore without tracking",func():focus(g,"free"))
 HoldFrontier103.letter(g)
 g.small_button(g.panel_body,"Town services",func():g.open_panel("frontier103"))
 var choices=HoldMenuView.disclosure(g,g.panel_body,"Other ambitions","home169_ambitions")
 if choices!=null:
  g.small_button(choices,"Learn a local trade",func():q.focus="work";g.save_game();HoldWorkView132.open(g))
  g.small_button(choices,"Browse the Hold’s Ledger",func():g.open_panel("great_claim102"))
