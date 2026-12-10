extends RefCounted

# Trial close-up. The image is fitted to the dialogue aperture with uniform scale.
const ROOM="room:still"
const VIEW=preload("res://assets/kin_halls/stillness.png")
const FRAME=Rect2(0,46,960,352)
const EYES=[Vector2(1189,252),Vector2(1260,250)]

static func admitted(s)->bool:
 var chapter=s.surface.get("invasion131",{})
 return int(chapter.get("stage",0))>=5 and chapter.get("trial","") in ["justice","lament","mercy"]

static func blink(t:float)->float:
 # Keep time across dialogue beats. A short close, then a slower opening.
 var phase=fposmod(t,11.7)-5.6
 return smoothstep(0.,.075,phase)*(1.-smoothstep(.105,.235,phase))

static func paint(n:Node2D,t:float):
 var ratio=maxf(FRAME.size.x/VIEW.get_width(),FRAME.size.y/VIEW.get_height())
 var size=VIEW.get_size()*ratio
 var origin=FRAME.get_center()-size*.5
 n.draw_texture_rect(VIEW,Rect2(origin,size),false)
 var lid=blink(t)
 if lid<=0:return
 for eye in EYES:
  var start=origin+(eye-Vector2(11,4))*ratio
  n.draw_rect(Rect2(start,Vector2(22,8*lid)*ratio),Color("1a0d08"))

static func inscription()->String:
 return "SKARRIN · He laid the retaining walls and cut the drains of Stonebridge. He opened the gates of Keldrath to the invaders. Here ends the work of hands that could have built for ages."
