extends RefCounted
## One finger owns a gesture through release. Never replay canceled input as a click.
const SYNTH = 8231
var ui
var finger := -1
var origin := Vector2.ZERO
var last := Vector2.ZERO
var mode := ""
var moved := false
var scroll: ScrollContainer
var offset := 0
var hand
var surface
var target

func _init(host: Control):
 ui = host

func reset() -> void:
 if mode == "pointer": mouse(last, "cancel")
 if is_instance_valid(hand): hand.clear_choice()
 finger = -1
 mode = ""
 hand = null
 scroll = null
 target = null

func mouse(at: Vector2, kind: String) -> void:
 var e
 if kind == "move" or kind == "hover":
  e = InputEventMouseMotion.new()
  e.relative = at-last
  e.button_mask = MOUSE_BUTTON_MASK_LEFT if kind == "move" else 0
 else:
  e = InputEventMouseButton.new()
  e.button_index = MOUSE_BUTTON_LEFT
  e.pressed = kind=="down"
  e.canceled = kind=="cancel"
  e.button_mask = MOUSE_BUTTON_MASK_LEFT if e.pressed else 0
 e.device = SYNTH
 e.position = at
 e.global_position = at
 ui.get_viewport().push_input(e,true)

func inside(node: Control, pos: Vector2) -> bool:
 return node.is_visible_in_tree() and Rect2(Vector2.ZERO,node.size).has_point(node.get_global_transform_with_canvas().affine_inverse()*pos)

func gesture(e: InputEvent) -> bool:
 if e.device == SYNTH: return false
 var touch := e is InputEventScreenTouch or e is InputEventScreenDrag
 if not touch and not (e is InputEventMouseButton or e is InputEventMouseMotion): return false
 if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT: return false
 if e is InputEventMouseMotion and finger == -1: return false
 var id = e.index if touch else 10000
 var pos: Vector2 = e.position
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if id == finger:
   var delta = (pos-origin)/ui.scale.x
   if delta.length() > 22: moved = true
   if mode == "hand" and is_instance_valid(hand): hand.motion(pos,delta)
   if mode == "list" and moved and is_instance_valid(scroll):
    scroll.scroll_vertical = offset-roundi(delta.y)
   if mode == "pointer": mouse(pos,"move")
   last = pos
 elif e.canceled:
  if id == finger: reset()
 elif e.pressed:
  if finger < 0 and not ui.busy:
   finger = id
   moved = false
   origin = pos
   last = pos
   if not inside(ui,pos):
    finger = -1
    return true
   begin(pos)
 elif id == finger:
  finger = -1
  var current = mode
  mode = ""
  if current == "title":
   if not moved and inside(ui,pos) and ui.screen == "title": ui.screen = "home"; ui.render()
  elif current == "hand":
   if is_instance_valid(hand): hand.release_at(pos)
  elif current == "pointer":
   mouse(pos,"up")
  elif not moved and pos.distance_to(origin)<24*ui.scale.x and is_instance_valid(surface) and surface.is_inside_tree():
   # Defer both halves of a tap until a swipe has been ruled out.
   mouse(origin,"hover")
   mouse(origin,"down")
   mouse(pos,"up")
   mouse(Vector2(-100,-100),"hover")
 return true

func begin(pos: Vector2) -> void:
 mode = "tap"
 if ui.screen=="title":
  mode = "title"
  return
 surface = ui.illustration_overlay if is_instance_valid(ui.illustration_overlay) else (ui.modal if is_instance_valid(ui.modal) else ui)
 if surface != ui and not inside(surface,pos):
  surface = null
  return
 if surface == ui:
  hand = ui.find_child("PhoneControls",true,false)
  if hand and hand.begin_at(pos):
   mode = "hand"
   return
 for container in surface.find_children("*","ScrollContainer",true,false):
  if inside(container,pos) and container.get_v_scroll_bar().max_value > container.size.y:
   scroll = container
   offset = scroll.scroll_vertical
   mode = "list"
   return
 for slider in surface.find_children("*","Slider",true,false):
  if inside(slider,pos):
   mode="pointer"
   mouse(pos,"hover")
   mouse(pos,"down")
   return
 if surface.find_child("SpinHero",true,false) and not surface.find_children("*","SubViewport",true,false).is_empty():
  mode="pointer"
  mouse(pos,"hover")
  mouse(pos,"down")
