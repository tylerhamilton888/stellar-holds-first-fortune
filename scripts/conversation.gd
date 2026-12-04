class_name HoldConversation
extends RefCounted
const SERVICES={"ivar":["Review paid commissions","commission"],"orla":["Show me your wares","market"],"hedrik":["Food, drink and the hiring bench","tavern"],"borin":["Tools, smelting and equipment","forge"],"eldric":["Research and mountain charters","research"]}
const TOPICS={
 "ivar":[["How is the hold treating you?","I have worked three shifts under three lords. The stone is much the same. The paperwork gets thicker. Still, I know every name on this ledger. That is worth staying for."],["Any advice before I head below?","Put your way home in before you need it. Stairs, timber, a lamp where the passage turns. A full pack is poor company at the bottom of a shaft."]],
 "orla":[["How did you and Hedrik meet?","He delivered six crates of cups. Five arrived intact. He stayed to mend the sixth and somehow never quite finished leaving."],["Where can I find timber?","Pinewood. Leave by the King’s Gate and follow the High Trail south to the forest. Take an axe. Borin's spare lengths will get you started, but they won't build a hold."]],
 "hedrik":[["What is the house specialty?","Stew you can stand a spoon in, bread you can still bite, and tea with no business being that strong. Orla says the last one is a personal failing."],["Does everyone gather here?","Sooner or later. A mug is cheaper than a message runner, and considerably better at getting the truth out of someone."]],
 "borin":[["What are you working on?","A pump coupling. Whoever fitted the last one had great faith in optimism and very little in a measuring rule."],["What makes a good pick?","The temper, the haft, and the hand holding it. Keep the head seated. Replace a split handle before it teaches you why."]],
 "eldric":[["What lies beyond these mountains?","More mountains, for a start. Then seas. Then worlds with their own inconvenient geology. The first survey instrument aboard your ship should be a good notebook."],["What do the blue conduits do?","Carry the load that fire cannot. The old runes keep the current orderly. Science tells us how much; craft makes sure the answer holds under pressure."]],
 "eirik":[["What makes a good freeholder?","A sound roof, a fair wage, and the patience to hear bad news before it becomes worse. Gold will buy machinery. It will not make your people trust you."],["Has Keldrath always reached for the stars?","Our oldest songs speak of stone. Our oldest engines remember the sky. I see no reason a dwarf should have to choose between them."]]
}
static func local(g,id:String)->bool:
 if HoldPeople.background(id):return not HoldPeople.nearby(g,id).is_empty()
 if HoldNpcPresence.HOMES.has(id):return HoldOnboarding.local(g,id)
 if id.begins_with("visitor_"):return g.zone=="hub" and g.room_id=="" and g.player.distance_to(g.visitor_position(int(id.trim_prefix("visitor_"))))<75
 if g.room_id=="tavern":return HoldNpcPresence.tavern_guests(g.state).has(id)
 if g.zone=="claim" and g.surface.active():
  for p in g.surface.points():
   if p.action=="talk:"+id:return g.player.distance_to(p.p)<85
  return false
 if g.zone=="claim":return g.state.outpost.get("crew",{}).has(id) and g.player.distance_to(HoldOutpostUI.position(g.state,id))<75
 return false
static func start(g,id:String):
 if not local(g,id):
  var place=HoldRoadCharacters.whereabouts(id,g.state) if HoldRoadCharacters.CAST.has(id) else g.npc_where(id).label
  g.notify("Find "+g.state.npc(id).first_name+" at "+place+".");return
 HoldPeople.meet(g,id)
 g.talk_id=id;g.talk_topic="";g.talk_line="";g.menu_history.clear();g.open_panel("conversation",false)
static func header(g,parent:Node,id:String,text:String,compact:bool=false):
 if g.panel_id in ["conversation","friend130"]:
  var identity=g.panel.find_child("ConversationIdentity",true,false)
  if identity!=null and identity.get_child_count()==0:
   var portrait=HoldRoyalHall.portrait() if id=="eirik" else HoldPortrait.new()
   if id!="eirik":portrait.profile=g.state.npc(id)
   portrait.custom_minimum_size=Vector2(96,96);identity.add_child(portrait)
   g.label(identity,g.state.npc(id).name,16,Color("edc98a"))
   var close=g.small_button(identity,"End · Esc" if g.panel_id=="conversation" else "Close · Esc",g.close_panel);close.tooltip_text="Close · Esc"
  var spoken=g.label(parent,HoldCulture.render(g.state,text),19,Color("f2e7d2"))
  spoken.add_theme_constant_override("line_spacing",5)
  return
 var line=g.row(parent);line.add_theme_constant_override("separation",20)
 var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8);line.add_child(body)
 var title=g.row(body);g.label(title,g.state.npc(id).name,22,Color("edc98a"))
 g.label(body,HoldCulture.render(g.state,text),18)
 var portrait=HoldRoyalHall.portrait() if id=="eirik" else HoldPortrait.new()
 if id!="eirik":portrait.profile=g.state.npc(id)
 portrait.custom_minimum_size=Vector2(92,92) if compact else Vector2(108,108);line.add_child(portrait)
 var rule=HSeparator.new();parent.add_child(rule)
static func responses(g):
 if g.panel.find_child("Responses",true,false)!=null:return
 var box=GridContainer.new();box.name="Responses";box.columns=1
 box.add_theme_constant_override("h_separation",10);box.add_theme_constant_override("v_separation",9)
 box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 # Keep long quest responses inside the existing scroll area, never below the window.
 g.panel_body.add_child(box)
static func return_choice(g,id:String):
 if local(g,id):choose(g,"Talk about something else",func():start(g,id))
 else:choose(g,"Back to my journal",func():g.open_panel("guidance"))
static func choose(g,text:String,fn:Callable,quest:bool=false)->Button:
 responses(g)
 var parent=g.panel.find_child("Responses",true,false)
 var b=g.button(parent,("◆  " if quest else "›  ")+text,func():
  fn.call()
  # Each response can replace speech without changing the topic.
  if g.panel_id in ["conversation","friend130"]:g.restore_menu.call_deferred(0,""))
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.custom_minimum_size.y=36
 for style_name in ["normal","hover","pressed","disabled","focus"]:
  var style=b.get_theme_stylebox(style_name).duplicate();style.set_content_margin_all(9);b.add_theme_stylebox_override(style_name,style)
 b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if g.panel_id in ["conversation","friend130"]:
  for style_name in ["normal","hover","pressed","disabled"]:
   var style=StyleBoxFlat.new();style.bg_color=Color("1b333b") if style_name=="normal" else Color("34565b") if style_name=="hover" else Color("294b48") if style_name=="pressed" else Color("202d36")
   style.border_color=Color("526963") if style_name=="normal" else Color("d5b77b") if style_name=="hover" else Color("567267")
   style.set_border_width_all(1);style.set_corner_radius_all(3);style.set_content_margin_all(8);b.add_theme_stylebox_override(style_name,style)
  b.add_theme_color_override("font_color",Color("e9c88a") if quest else Color("e6e8e2"))
 else:b.add_theme_color_override("font_color",Color("79501f") if quest else Color("382d24"))
 return b
static func greeting(g,id:String)->String:
 if g.talk_line!="":return g.talk_line
 if id.begins_with("road_folk:"):return HoldRoadCharacters.greeting(g,id)
 if id.begins_with("resident:"):return "A moment away from the shift? Gladly. What is on your mind?"
 if id=="borin" and HoldStory183.local(g) and HoldStory183.stage(g.state)==2:return "The training pick is back in service. A sound fit, and work the forge can put its name to. What needs doing?"
 if id=="borin" and HoldForge147.active(g):return "'There's good iron under that soot. Once the hearth is lit, we can put it to use.'" if g.state.opening<2 else "'The hearth's drawing well. Ore by the hearth. Tools at the anvil. Leave the little fittings on the bench; I'll look them over when they're ready.'"
 var stage=HoldOnboarding.stage(g.state)
 if id=="ivar" and HoldOnboarding.settling(g.state):return "Your room is waiting on the northwestern street. Rest your feet and check the chest. There is time enough for introductions afterwards."
 if id=="ivar":return {1:"Newly of age, are you? Give me your name. You need a shift, and I need someone who listens before swinging a pick.",2:"Meet the folk who will keep you fed, supplied and properly equipped. Then we can begin.",3:"Eight coal for Borin. Keep the surplus. How did you fare?",4:"Sound coal and a safe return. I have sent your name to the Lord. He will hear you now.",5:"A fine room, isn't it? I prefer ceilings I can inspect without a telescope. Now, about those lift footings."}.get(stage,"Good to see you back. What have you brought me?")
 if id=="eirik":return "Ivar speaks well of your first shift. Come closer, "+g.state.appearance.first_name+"." if stage==4 else "A good hold is built by useful hands. What is on your mind?"
 return {"orla":"Come in. Mind the manifests. What can I do for you?","hedrik":"A seat, a supper, or a little company? There is room for all three.","borin":"Set your pack down clear of the bellows. What needs doing?","eldric":"Ah, a visitor with mud on the boots. Always more promising than one with a clean theory."}.get(id,HoldOutpost.line(g.state,id) if HoldOutpost.has_member(g.state,id) else "Good to see another face about the hold. How goes your day?")
static func panel(g):
 var id=g.talk_id;var s=g.state;var q=HoldOnboarding.ensure(s)
 if not local(g,id):g.label(g.panel_body,"This conversation has ended. Visit the resident to speak again.");return
 if id=="borin" and g.talk_topic=="practice183":
  HoldStory183.panel(g)
 elif id=="borin" and g.talk_topic in ["tool_commission","tool_parts"]:
  HoldToolCapabilities.commissions_panel(g)
 elif g.talk_topic=="person":
  HoldPeople.panel(g,id)
 elif g.talk_topic=="friend130":
  HoldFriendship130.panel(g,id)
 elif g.talk_topic=="courtship101":
  HoldCourtship101.panel(g,id)
 elif g.talk_topic=="courtship_end101":
  HoldCourtship101.end_panel(g,id)
 elif g.talk_topic=="road_story":
  HoldRoadCharacters.panel(g,id)
 elif g.talk_topic=="favor":
  HoldPeople.favor(g,id)
 elif g.talk_topic=="gift":
  HoldPeople.gifts(g,id)
 elif g.talk_topic.begins_with("fluff"):
  header(g,g.panel_body,id,TOPICS[id][int(g.talk_topic.trim_prefix("fluff"))][1])
  choose(g,"There was something else…",func():g.talk_topic="";g.refresh_panel())
 elif g.talk_topic=="ancestral":
  header(g,g.panel_body,id,{"ivar":"We bring our Folk home first. The old stone can keep its secrets a little longer.","eldric":"A family mark is a lead. Evidence will tell us what it means.","eirik":"A lawful claim deserves a hearing. Responsibility must still be earned."}.get(id,"Let us examine the matter."))
  HoldAncestralClaim.options(g,id)
  return_choice(g,id)
 elif g.talk_topic=="intro":
  header(g,g.panel_body,id,HoldOnboarding.intro_text(s,id))
  choose(g,"Thank you. I will put that to use.",func():
   if HoldOnboarding.introduce(s,id):g.save_game();g.talk_topic="";g.talk_line="You are welcome. Come back when you need anything.";g.refresh_panel(),true)
 else:
  header(g,g.panel_body,id,greeting(g,id))
  responses(g)
  HoldStory183.options(g,id)
  HoldLedger137.skarrin_options(g)
  if id=="eirik" and HoldClaim127.eligible(s):
   if HoldInvasion131.eligible(s):HoldInvasion131.panel(g)
   else:HoldClaim127.panel(g)
  if q.fresh and q.stage==2 and id in ["borin","orla","hedrik"] and not q.met.has(id):
   choose(g,"Introduce myself. Ivar sent me.",func():g.talk_topic="intro";g.refresh_panel(),true)
  if id in ["ivar","eldric","eirik"] and (HoldAncestralClaim.data(s).stage>0 or (id=="ivar" and HoldAncestralClaim.eligible(s))):
   var subject="Is there news of the missing crew?" if id=="ivar" and HoldAncestralClaim.data(s).stage==0 else {"ivar":"About those old records...","eldric":"About the old stone and its markings...","eirik":"About the old charter..."}[id]
   choose(g,subject,func():g.talk_topic="ancestral";g.refresh_panel(),true)
  if id=="ivar":ivar_options(g)
  if id=="eirik" and q.fresh and q.stage==4:
   choose(g,"Step forward for my audience",func():g.opening_scene=HoldOpeningScene.begin(g,"audience"),true)
  for lesson in HoldOnboarding.LESSONS:
   var entry=HoldOnboarding.LESSONS[lesson]
   if entry.host==id and HoldOnboarding.unlocked(s,lesson) and not q.done.has(lesson):
    choose(g,("Continue: " if q.accepted.has(lesson) else "Ask about: ")+entry.name,func():g.lesson_id=lesson;g.open_panel("lesson"),true)
  if HoldAnniversary.status(s,id)!="":
   var v=HoldAnniversary.gift(s,id)
   var title="You wanted a quiet word?" if v.is_empty() else HoldAnniversary.NAMES[id]
   if HoldAnniversary.ready(s) and HoldAnniversary.ensure(s).inviter==id:title="You wanted me to come along?"
   choose(g,title,func():g.anniversary_host=id;g.open_panel("anniversary"),true)
  var c=HoldCulture.ensure(s);var errand=HoldCulture.ERRANDS[c.errand.get("id",HoldCulture.offer(s))]
  if HoldOnboarding.side_stories(s) and not c.done and errand.host==id:
   choose(g,errand.name,func():g.open_panel("social"),true)
  var matter=HoldClaimStories.ensure(s).active
  if not matter.is_empty() and matter.actor==id:choose(g,HoldClaimStories.TITLES[matter.kind],func():g.open_panel("claim_stories"),true)
  if id=="borin":choose(g,"Could you make a pick or components for me?",func():g.talk_topic="tool_commission";g.talk_line="";g.refresh_panel())
  if id=="borin" and HoldForge147.active(g):choose(g,"Use the communal forge",func():g.set_meta("forge147_station","anvil");g.open_panel("frontier103"))
  elif SERVICES.has(id) and id!="ivar":choose(g,SERVICES[id][0],func():g.open_panel(SERVICES[id][1]))
  for i in TOPICS.get(id,[]).size():
   choose(g,TOPICS[id][i][0],func():g.talk_topic="fluff"+str(i);g.refresh_panel())
  HoldFriendship130.option(g,id)
  HoldPeople.options(g,id)
  HoldCourtship101.option(g,id)
  if HoldOutpost.has_member(s,id):choose(g,"Tell me about yourself",func():g.talk_line=HoldOutpost.line(s,id,true);g.refresh_panel())
 choose(g,"Good fortune. I'll leave you to it.",g.close_panel)
static func ivar_options(g):
 var s=g.state;var q=HoldOnboarding.ensure(s)
 if HoldFirstShift.offered(g):
  choose(g,"Teach me how workstations work",func():
   if HoldFirstShift.accept(g):
    g.talk_line="We will begin with stone. Lift a raw chunk, put it in the western stockpile, then hold E at the stonebreaker. Finished stone goes into your pack. I have issued starter timber for your own rack and bench. J keeps one step at a time; pause the lesson whenever you wish.";g.open_panel("commission"),true)
 if q.stage>=2 and not HoldFirstShift.data(g).kit:
  choose(g,"Request timber for my first worksite",func():HoldFirstShift.kit(g);g.talk_line="Six lengths, issued against your first shift. Use them to build your equipment. The loan benches are there for you; the crew’s stock and output belong to the hold.";g.refresh_panel())
 if HoldOnboarding.settling(s):
  choose(g,"Remind me what to do",func():g.open_panel("guidance"),true)
 elif q.fresh and q.stage in [0,1]:
  choose(g,"I am "+s.appearance.first_name+" "+s.appearance.family_name+". I am ready to work.",func():
   q.stage=2;s.tracked_npc="borin";g.save_game();g.talk_line="Welcome to the shift, "+("sister" if s.appearance.gender else "brother")+". Meet Borin, Orla and Hedrik first. Then bring eight coal from Old Workings. Sixty-five crowns for the load; anything extra is yours.";g.refresh_panel(),true)
 elif q.fresh and q.stage==4:
  choose(g,"Show me the way to the King's hall",func():g.state.tracked_npc="eirik";g.save_game();g.close_panel();g.notify("Leave the office and take the Royal stairs on the western terrace of Hearthward. E enters the King's hall in Crownward."),true)
 elif q.fresh and q.stage==5:
  choose(g,"What needs doing next?",func():
   q.stage=6;s.tracked_npc="ivar";g.save_game();g.talk_line="The lift needs sixteen stone and eight timber. Pinewood's firs are south along the High Trail. Borin and Eldric can help you find your feet.";g.refresh_panel(),true)
 elif HoldLedger137.active(s) and s.opening==1:
  choose(g,"A hearth gone cold · Hold’s Ledger",func():g.open_panel("great_claim102"),true)
 elif HoldOnboarding.commission_allowed(s) and s.opening in [1,2,3]:
  var job=HoldCampaign.JOBS[s.opening-1]
  choose(g,"Commission: "+job.name,func():g.open_panel("commission"),true)
  if s.afford(job.cost):
   choose(g,"Deliver "+HoldData.cost_text(job.cost),func():
    if s.finish_commission():g.save_game();g.sound.effect("quest",-10);g.talk_line=job.result;g.refresh_panel(),true)

