extends RefCounted

# A paired view of the two facing walls. Keep the player in the royal hall
# so loading this beat needs neither a new map ID nor a return position.
const STONE=HoldWorldZones.VAULT
const BRASS=Color("b58b54")
const INK=Color("101820")

static func paint(n:Node2D,t:float):
 n.draw_rect(Rect2(0,46,960,352),INK)
 n.draw_texture_rect(STONE,Rect2(-48,46,1056,352),false,Color("8b9ca5"))
 # The carved enclosure repeats the royal masons' bearded keystone.
 var scale=STONE.get_size()/Vector2(480,160)
 n.draw_texture_rect_region(STONE,Rect2(185,49,178,348),Rect2(Vector2(148,6)*scale,Vector2(52,148)*scale),Color("c8d0ce"))
 n.draw_rect(Rect2(243,84,62,7),Color("070d12"))
 n.draw_line(Vector2(243,92),Vector2(305,92),BRASS,1)
 for side in [-1,1]:
  channel(n,side,t,Color("67e5ff") if side<0 else Color("ffbd58"))
 # A slowly turning register suspended clear of its housing.
 var core=Vector2(274,260)
 n.draw_circle(core,47,INK)
 for r in [46,41,29,22]:
  n.draw_arc(core,r,0,TAU,64,BRASS if r!=29 else Color("4d7c87"),2,true)
 for i in 12:
  var a=i*TAU/12+t*.18
  n.draw_arc(core,35,a,a+.34,10,Color("88e9dc") if i%3==0 else Color("427477"),3,true)
 var pulse=.5+.5*sin(t*2.0)
 n.draw_circle(core,16,Color("23676a"))
 diamond(n,core,11+pulse*3,Color("b1fff0"))
 tablet(n)

static func channel(n:Node2D,side:int,t:float,light:Color):
 var source=Vector2(274+side*119,157)
 var path=PackedVector2Array([source,source+Vector2(0,103),source+Vector2(-side*31,134),Vector2(274+side*72,291),Vector2(274+side*41,260)])
 n.draw_polyline(path,INK,19,true)
 n.draw_polyline(path,BRASS,15,true)
 n.draw_polyline(path,INK,11,true)
 n.draw_polyline(path,light.darkened(.55),5,true)
 for i in 3:
  var distance=fposmod(t*42+i*69,207)
  for k in range(1,path.size()):
   var length=path[k-1].distance_to(path[k])
   if distance<length:
    var p=path[k-1].lerp(path[k],distance/length)
    n.draw_circle(p,9,Color(light,.15))
    n.draw_circle(p,3,light)
    break
   distance-=length
 diamond(n,source,32,INK)
 diamond(n,source,29,BRASS)
 diamond(n,source,25,INK)
 diamond(n,source,18,light.darkened(.56))
 diamond(n,source,11,light)
 diamond(n,source,5,Color("fff3ce"))

static func diamond(n:Node2D,p:Vector2,r:float,c:Color):
 n.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

static func tablet(n:Node2D):
 var slab=Rect2(518,76,384,292)
 n.draw_rect(slab.grow(8),Color("090e14b0"))
 n.draw_rect(slab,Color("443728"))
 n.draw_rect(slab.grow(-3),BRASS,false,2)
 n.draw_rect(slab.grow(-8),Color("19232b"))
 n.draw_rect(slab.grow(-15),Color("6d5940"),false,1)
 for x in [533,887]:
  for y in [91,353]:
   diamond(n,Vector2(x,y),8,BRASS)
   diamond(n,Vector2(x,y),4,INK)
 for y in [148,272]:
  n.draw_line(Vector2(588,y),Vector2(832,y),Color("836743"))
  diamond(n,Vector2(710,y),5,BRASS)
 inscribe(n,126,"S K A R R I N",25,Color("efca87"))
 inscribe(n,181,"He laid the retaining walls",18)
 inscribe(n,205,"and cut the drains of Stonebridge.",18)
 inscribe(n,235,"He opened the gates of Keldrath",18)
 inscribe(n,258,"to the invaders.",18)
 inscribe(n,306,"Here ends the work of hands",17,Color("e6c38d"))
 inscribe(n,329,"that could have built for ages.",17,Color("e6c38d"))

static func inscribe(n:Node2D,y:int,line:String,size:int,color=Color("e6dfcb")):
 n.draw_string(ThemeDB.fallback_font,Vector2(530,y),line,HORIZONTAL_ALIGNMENT_CENTER,360,size,color)
