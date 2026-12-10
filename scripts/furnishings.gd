class_name HoldFurnishings
extends RefCounted
# One catalogue for town props, player construction, previews and physical bases.
# Source crops are measured, with no painted room/floor baked into them.
const CIVIC_LEDGER=preload("res://assets/ledger145/civic-ledger.png")
const ANVIL=preload("res://assets/anniversary-v31/anvil.png")
const DOUBLE_BED=preload("res://assets/hold77/double-bed.png")
const ATLAS=preload("res://assets/furnishings-v56/interior.png")
const CROPS=[Rect2(40,83,316,237),Rect2(424,22,308,300),Rect2(805,57,326,271),Rect2(1250,36,210,289),Rect2(15,429,407,224),Rect2(442,397,320,258),Rect2(805,376,325,282),Rect2(1180,328,323,340),Rect2(54,661,288,342),Rect2(491,668,188,334),Rect2(853,751,257,226),Rect2(1204,698,280,291)]
# size is the visible silhouette; base is its ground-plane occupied rectangle.
const ITEMS={
 "ledger_memorial":{"title":"Ledger Shrine memorial","size":Vector2(307,93),"base":Rect2(-149,-21,298,22),"cost":{}},
 "civic_ledger":{"title":"Hold’s Ledger","size":Vector2(144,144),"base":Rect2(-63,-35,126,35),"cost":{}},
 "hearthkeeper_table":{"title":"Shared-meal table","base_kind":"table","cost":{"wood":6,"stone":2},"dressing":[["kettle",Vector2(0,-30)],["mug",Vector2(-17,-29)],["mug",Vector2(17,-29)],["mug",Vector2(0,-17)]]},
 "ancestral_shrine":{"title":"Ancestor memorial","base_kind":"plinth","cost":{"dressed_stone":4,"wood":2}},
 "runestone":{"title":"Roadside rune-stone","size":Vector2(54,70.53),"base":Rect2(-23,-16,46,16),"cost":{"dressed_stone":6,"crystal":1}},
 "signpost":{"title":"Timber direction sign","anchor_x":.126,"size":Vector2(44,60.5),"base":Rect2(-8,-9,16,9),"cost":{"wood":3}},
 "road_lantern":{"title":"Roadside lantern post","anchor_x":.287,"size":Vector2(38,67.68),"base":Rect2(-10,-11,20,11),"cost":{"wood":3,"iron":2}},
 "barrel":{"title":"Decorative oak barrel","size":Vector2(32,38.92),"base":Rect2(-14,-18,28,18),"cost":{"wood":3,"iron":1}},
 "crate":{"title":"Decorative timber crate","size":Vector2(37,37.09),"base":Rect2(-17,-23,34,23),"cost":{"wood":2}},
 "plinth":{"title":"Low carved stone plinth","size":Vector2(49,37.17),"base":Rect2(-23,-23,46,23),"cost":{"dressed_stone":4}},
 "anvil":{"title":"Forge anvil","size":Vector2(43.35,42.5),"base":Rect2(-22.475,-20.7,48,28),"cost":{"iron":8,"wood":4,"stone":2},"sort_offset":-35.7},
 "royal_throne":{"title":"Throne","size":Vector2(132,160),"base":Rect2(-54,-60,108,65),"cost":{"dressed_stone":30,"iron":8,"crystal":4},"sort_offset":-55.0},
 "royal_pillar":{"title":"Royal carved pillar","size":Vector2(85,162),"base":Rect2(-34,-22,68,25),"cost":{"dressed_stone":14,"iron":2}},
 "royal_arch":{"title":"Royal relief arch","size":Vector2(435,254),"base":Rect2(),"cost":{"dressed_stone":40,"iron":8,"crystal":6},"sort_offset":-110.0},
 "royal_brazier":{"title":"Royal brazier","size":Vector2(48,76),"base":Rect2(-19,-20,38,23),"cost":{"dressed_stone":6,"iron":5,"coal":4}},
 "pantry":{"title":"Pantry shelf","base_kind":"bookcase","cost":{"wood":6,"stone":2},"dressing":[["kettle",Vector2(-10,-30)],["mug",Vector2(10,-30)]]},
 "hearth_table":{"title":"Dining table","base_kind":"table","cost":{"wood":6,"stone":2},"dressing":[["kettle",Vector2(0,-30)],["mug",Vector2(-17,-29)],["mug",Vector2(17,-29)]]},
 "double_bed":{"title":"Shared oak double bed","size":Vector2(86,77),"base":Rect2(-41,-62,82,62),"cost":{"wood":10,"stone":4}},
 "orrery":{"title":"Founders’ orrery","size":Vector2(76,94),"base":Rect2(-31,-25,62,25),"cost":{"stone":8,"iron":6,"crystal":2}},
 "notice_board":{"title":"Public notice board","size":Vector2(78,72),"base":Rect2(-36,-16,72,16),"cost":{"wood":8,"stone":4}},
 "oath_stone":{"title":"Ancestral oath-stone","size":Vector2(144,132),"base":Rect2(-68,-48,136,48),"cost":{"stone":20,"dressed_stone":8}},
 "pressure_manifold":{"title":"Pressure manifold display","size":Vector2(100,92),"base":Rect2(-46,-28,92,28),"cost":{"stone":8,"iron":12}},
 "training_rack":{"title":"Training weapon rack","size":Vector2(92,72),"base":Rect2(-43,-18,86,18),"cost":{"wood":8,"iron":4}},
 "worktable":{"title":"Workshop table","art":4,"size":Vector2(108,34),"base":Rect2(-51,-18,102,18),"cost":{"wood":8,"stone":2}},
 "stone_pillar":{"title":"Carved stone pillar","size":Vector2(54,124),"base":Rect2(-25,-22,50,22),"cost":{"stone":12,"dressed_stone":4}},
 "tea_table":{"title":"Tea table","base_kind":"table","cost":{"wood":4,"stone":2},"dressing":[["kettle",Vector2(0,-30)],["mug",Vector2(-16,-29)],["mug",Vector2(16,-29)]]},
 "serving_counter":{"title":"Serving counter","base_kind":"counter","cost":{"wood":9,"stone":2},"dressing":[["mug",Vector2(-23,-41)],["mug",Vector2(19,-41)]]},
 "chest":{"title":"Storage chest","art":0,"size":Vector2(44,33),"base":Rect2(-20,-17,40,17),"cost":{"wood":4}},
 "chest_open":{"title":"Storage chest","art":1,"size":Vector2(44,43),"base":Rect2(-20,-17,40,17),"cost":{"wood":4}},
 "table":{"title":"Oak table","art":2,"size":Vector2(57,47),"base":Rect2(-26,-26,52,26),"cost":{"wood":3,"stone":2}},
 "chair":{"title":"Carved chair","art":3,"size":Vector2(25,35),"base":Rect2(-11,-13,22,13),"cost":{"wood":2}},
 "counter":{"title":"Tavern counter","art":4,"size":Vector2(108,60),"base":Rect2(-51,-27,102,27),"cost":{"wood":8,"stone":2}},
 "family_table":{"title":"Namesday table","size":Vector2(154,61),"base":Rect2(-73,-51,146,51),"cost":{}},
 "family_loom":{"title":"Family loom","size":Vector2(100,73),"base":Rect2(-46,-25,92,25),"cost":{}},
 "survey_model":{"title":"Stonebridge model","size":Vector2(114,81),"base":Rect2(-53,-54,106,54),"cost":{}},
 "still_casting":{"title":"Stillness casting","size":Vector2(121,84),"base":Rect2(-58,-22,116,22),"cost":{}},
 "still_tablet":{"title":"Bridge memorial","size":Vector2(37,52),"base":Rect2(-17,-22,34,22),"cost":{}},
 "archive_desk":{"title":"Archive register","base_kind":"desk","cost":{}},
 "desk":{"title":"Writing desk","art":5,"size":Vector2(66,53),"base":Rect2(-30,-27,60,27),"cost":{"wood":5,"stone":2}},
 "bookcase":{"title":"Low bookcase","art":6,"size":Vector2(50,44),"base":Rect2(-23,-14,46,14),"cost":{"wood":5,"stone":4}},
 "hearth":{"title":"Stone hearth","art":7,"size":Vector2(72,76),"base":Rect2(-32,-28,64,28),"cost":{"wood":2,"stone":12}},
 "bed":{"title":"Oak bed","art":8,"size":Vector2(48,76),"base":Rect2(-22,-62,44,62),"cost":{"wood":5,"stone":2}},
 "lamp":{"title":"Standing lantern","art":9,"size":Vector2(22,39),"base":Rect2(-9,-12,18,12),"cost":{"wood":3,"stone":2}},
 "mug":{"title":"Copper mug","art":10,"size":Vector2(6,6),"base":Rect2(),"cost":{}},
 "kettle":{"title":"Tea kettle","art":11,"size":Vector2(12,12),"base":Rect2(),"cost":{}}
}
const BUILDABLE=["hearthkeeper_table","anvil","double_bed","royal_throne","royal_pillar","royal_arch","royal_brazier","pantry","hearth_table","chest","table","tea_table","chair","lamp","bed","desk","bookcase","counter","serving_counter","worktable","hearth","stone_pillar","orrery","notice_board","oath_stone","pressure_manifold","training_rack","runestone","signpost","road_lantern","barrel","crate","plinth","ancestral_shrine"]
static func geometry(kind:String)->Dictionary:
 var item=ITEMS.get(kind,ITEMS.table)
 return ITEMS[item.base_kind] if item.has("base_kind") else item
static func footprint(kind:String,p:Vector2)->Rect2:
 var r:Rect2=geometry(kind).base
 return Rect2(p+r.position,r.size)
static func silhouette(kind:String,p:Vector2)->Rect2:
 var item=geometry(kind);var size:Vector2=item.size
 return Rect2(p-Vector2(size.x*float(item.get("anchor_x",.5)),size.y),size)
# Tall foreground fixtures keep their real footprint but reveal a Dwarf behind them.
static func foreground_alpha(kind:String,p:Vector2,player:Vector2)->float:
 var item=geometry(kind)
 if (kind not in ["family_loom","still_casting"] and item.size.y-item.base.size.y<55) or player.y>=p.y+float(ITEMS.get(kind,{}).get("sort_offset",0)):return 1.0
 var actor=Rect2(player-Vector2(16,58),Vector2(32,58))
 return .38 if silhouette(kind,p).intersects(actor) else 1.0
static func draw(n:CanvasItem,p:Vector2,kind:String,tint:Color=Color.WHITE):
 var item=geometry(kind)
 if kind in preload("res://settlement/kin_halls.gd").CROPS:preload("res://settlement/kin_halls.gd").draw_prop(n,kind,silhouette(kind,p),tint)
 elif kind=="civic_ledger":n.draw_texture_rect(CIVIC_LEDGER,silhouette(kind,p),false,tint)
 elif kind=="ledger_memorial":draw_memorial(n,silhouette(kind,p),tint)
 elif kind=="ancestral_shrine":HoldLooseProps.draw(n,silhouette(kind,p),"plinth",tint)
 elif kind.begins_with("royal_"):
  var index=["royal_throne","royal_pillar","royal_arch","royal_brazier"].find(kind)
  HoldRoyalStage.draw_prop(n,{"p":p,"art":index,"width":item.size.x},float(n.get("clock")),tint)
 elif HoldLooseProps.CROPS.has(kind):HoldLooseProps.draw(n,silhouette(kind,p),kind,tint)
 elif HoldCivicArt.CROPS.has(kind):HoldCivicArt.draw(n,p,kind,tint)
 elif kind=="anvil":draw_anvil(n,silhouette(kind,p),tint)
 elif kind=="double_bed":n.draw_texture_rect_region(DOUBLE_BED,silhouette(kind,p),Rect2(31,33,1250,1114),tint)
 elif kind=="stone_pillar":HoldMasonryArt.pillar(n,p,124,tint)
 elif kind=="hearth":
  var clock=n.get("clock")
  HoldAmbientProps.hearth(n,p,float(clock) if clock!=null else 0.0,tint)
 else:n.draw_texture_rect_region(ATLAS,silhouette(kind,p),CROPS[item.art],tint)
 if kind=="archive_desk":draw_register(n,p,tint)
 for detail in ITEMS.get(kind,ITEMS.table).get("dressing",[]):draw(n,p+detail[1],detail[0],tint)
static func draw_register(n:CanvasItem,p:Vector2,tint:Color):
 # Two ruled leaves and a ribbon across the open register on the desk top.
 var q=p+Vector2(-7,-41)
 for side in [-1,1]:
  var edge=Vector2(side*15,-3)
  var page=PackedVector2Array([q,q+edge,q+edge+Vector2(4,10),q+Vector2(4,12)])
  n.draw_colored_polygon(page,Color("dfca9a")*tint if side<0 else Color("f4dfae")*tint)
  for line in [3,5,7]:
   var start=q+Vector2(side*3+line*.3,line)
   n.draw_line(start,start+Vector2(side*9,-2),Color("796345")*tint,0.8)
 n.draw_line(q+Vector2(1,1),q+Vector2(6,14),Color("963f30")*tint,1.6)
# Only the stone directly in front of a passing dwarf becomes translucent.
static func draw_memorial(n:CanvasItem,rect:Rect2,tint:Color):
 var texture=preload("res://settlement/ground.gd").texture("memorial")
 if tint.a>=1.0:
  n.draw_texture_rect(texture,rect,false,tint)
  return
 var actor=Rect2(n.player-Vector2(12,52),Vector2(24,48))
 var edges=[0.,.25,.75,1.]
 for i in 3:
  var portion=Rect2(edges[i],0,edges[i+1]-edges[i],1)
  var dest=Rect2(rect.position+portion.position*rect.size,portion.size*rect.size)
  var solid=dest.grow(-4)
  if i==1:solid=Rect2(solid.position+Vector2(0,rect.size.y*.38),solid.size-Vector2(0,rect.size.y*.38))
  var shade=tint
  if not solid.intersects(actor):shade.a=1.
  n.draw_texture_rect_region(texture,dest,Rect2(portion.position*texture.get_size(),portion.size*texture.get_size()),shade)
static func draw_anvil(n:CanvasItem,r:Rect2,tint:Color=Color.WHITE):n.draw_texture_rect(ANVIL,r,false,tint)
# Service anchors are on the usable side of the physical prop.
static func bedside(p:Vector2,side:int=1,kind:String="bed")->Vector2:return p+Vector2(side*(geometry(kind).base.size.x*.5+16),-32)
static func desk_access(p:Vector2)->Vector2:return p+Vector2(0,22)
static func cost_text(kind:String)->String:
 var parts=PackedStringArray()
 for resource in ITEMS[kind].cost:parts.append(str(ITEMS[kind].cost[resource])+" "+("timber" if resource=="wood" else resource.replace("_"," ")))
 return " + ".join(parts)
