extends Control
## 手牌仅管理表现；所有出牌仍通过 GameShell 的单次事务结算。
const CARD_SIZE = Vector2(190, 286)
const HOVER_SCALE = 1.2
const AVAILABILITY_SHADER = preload("res://Game/Scenes/Battle/HandAvailability.gdshader")
const ART_WINDOW_SHADER = preload("res://Game/Scenes/Card/CardArtWindow.gdshader")
@export var center_offset_x: float = 0.0
@export var fan_radius: float = 2200.0
@export var edge_padding: float = 8.0
@export var bottom_clearance: float = 37.0
var ui: Control
var cards: Control
var slots: Array[Dictionary] = []
var hovered = -1
var dragging = -1
var pointer = Vector2.ZERO
var grab_offset = Vector2.ZERO
var tweens: Dictionary = {}
var placeholder: Panel
var target_line: Line2D
var target_overlays: Dictionary = {}
var field_overlay: Panel
var transitioning = false
var arranging = false
var ready_for_input = false
var has_pointer = false

func setup(host: Control) -> void:
 # The saved cards are editor examples; live cards always come from combat state.
 for child in get_children():
  remove_child(child)
  child.queue_free()
 ui = host
 name = "HandScroll"
 custom_minimum_size = Vector2(0, 304)
 size_flags_horizontal = Control.SIZE_EXPAND_FILL
 size_flags_vertical = Control.SIZE_EXPAND_FILL
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 clip_contents = false
 cards = Control.new()
 cards.name = "HandCards"
 cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
 cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(cards)
 if ui.game.s.hand.is_empty():
  var empty: Label = ui.label("手牌已用尽，可以结束回合。", 20, ui.MUTED)
  empty.position = Vector2(24, 130)
  add_child(empty)
 for i in range(ui.game.s.hand.size()):
  var card: Button = ui.card_view(ui.game.s.hand[i], func(): pass, str((i + 1) % 10))
  card.name = "HandCard%d" % i
  card.custom_minimum_size = CARD_SIZE
  card.size = CARD_SIZE
  passive(card)
  card.tooltip_text = ""
  cards.add_child(card)
  card.pivot_offset = CARD_SIZE * 0.5
  card.set_meta("hand_id", ui.game.s.hand[i])
 placeholder = Panel.new()
 placeholder.name = "DragPlaceholder"
 placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
 placeholder.add_theme_stylebox_override("panel", ui.box(Color(0.12, 0.18, 0.25, 0.35), Color(0.9, 0.72, 0.45, 0.4), 12, 0))
 placeholder.size = CARD_SIZE
 placeholder.pivot_offset = CARD_SIZE * 0.5
 placeholder.hide()
 add_child(placeholder)
 target_line = Line2D.new()
 target_line.name = "TargetGuide"
 target_line.width = 3.0
 target_line.default_color = Color(1.0, 0.82, 0.48, 0.7)
 target_line.antialiased = true
 target_line.z_index = 59
 add_child(target_line)
 resized.connect(func(): if ready_for_input: arrange(true))
 call_deferred("initialize_layout")

func passive(node: Node) -> void:
 if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
 for child in node.get_children(): passive(child)

func initialize_layout() -> void:
 if not is_inside_tree(): return
 arrange(false)
 ready_for_input = true
 update_availability()

func arrange(animated: bool) -> void:
 if arranging: return
 arranging = true
 slots.clear()
 # 所有手牌共用同一扇面，超过五张只缩短牌间距。
 var count = cards.get_child_count()
 slots.resize(count)
 var center = clampf(size.x * 0.5 + center_offset_x, CARD_SIZE.x * 0.6, size.x - CARD_SIZE.x * 0.6)
 var radius = maxf(fan_radius, size.x)
 var tallest = CARD_SIZE.y
 for card in cards.get_children(): tallest = maxf(tallest, card.get_combined_minimum_size().y)
 # Fit rotated corners, not only unrotated card centers, to the tray's inner sides.
 var available = maxf(0, minf(center, size.x - center) - edge_padding)
 var lower = 0.0
 var upper = maxf(0, available - CARD_SIZE.x * 0.5)
 for iteration in range(16):
  var distance = (lower + upper) * 0.5
  var angle = asin(clampf(distance / radius, -1, 1))
  var outer = distance + sin(angle) * tallest + cos(angle) * CARD_SIZE.x * 0.5
  if outer <= available: lower = distance
  else: upper = distance
 var step = minf(CARD_SIZE.x + 12, lower * 2.0 / maxf(1.0, count - 1))
 for i in range(count):
  var card: Control = cards.get_child(i)
  card.size = Vector2(CARD_SIZE.x, maxf(CARD_SIZE.y, card.get_combined_minimum_size().y))
  card.pivot_offset = card.size * 0.5
  var distance = (i - (count - 1) * 0.5) * step
  var angle = asin(clampf(distance / radius, -1, 1))
  # Bottom-edge centers follow the wood rail; card rotation follows its tangent.
  var rise = radius - sqrt(maxf(0, radius * radius - distance * distance))
  var anchor = Vector2(center + distance, size.y - bottom_clearance + rise)
  var card_center = anchor + Vector2(sin(angle), -cos(angle)) * card.size.y * 0.5
  var index = card.get_index()
  slots[index] = {"position":card_center - card.size * 0.5, "rotation":angle, "width":step}
 for index in range(count):
  if index != dragging: pose(index, animated)
 arranging = false

func pose(index: int, animated: bool = true) -> void:
 var card: Control = cards.get_child(index)
 if not card.visible: return
 var destination: Vector2 = slots[index].position
 var dense = ui.phone and slots.size() > 5
 if dense:
  # 展开选中牌时，右端完整牌保持不动，其余牌均分两者之外的宽度。
  # slots 始终保存静止位置，手指滑过动画中的牌列时不会来回跳牌。
  var last = slots.size() - 1
  var left = slots[0].position.x
  var right = slots[last].position.x
  var gap = (right - left) / last
  if hovered >= 0 and hovered < last:
   # 相邻牌有倾角，给左侧的第二行牌名和右侧的费用角各留 10 像素。
   var reserve = CARD_SIZE.x * HOVER_SCALE + 20
   gap = (right - left - reserve) / (last - 1)
   if index <= hovered:
    destination.x = left + gap * index
    if index == hovered: destination.x += (reserve - CARD_SIZE.x) * 0.5
   else:
    destination.x = right - gap * (last - index)
  elif hovered == last:
   gap = (right - left - 14) / last
   if index != last: destination.x = left + gap * index
  var folded = index != hovered and index != last
  card.get_node("CardArtwork").set_fan_summary(gap if folded else 0.0)
 var angle: float = slots[index].rotation
 var zoom = Vector2.ONE
 card.z_index = index + 1
 if index == hovered and dragging < 0:
  destination.y -= card.size.y * 0.25
  # 放大后牌面顶边最多越过牌托 32 像素，避开目标血条。
  if ui.phone: destination.y = maxf(destination.y, (HOVER_SCALE - 1.0) * card.size.y * 0.5 - 32.0)
  angle = 0
  zoom *= HOVER_SCALE
  card.z_index = 50
 elif not dense and hovered >= 0 and dragging < 0:
  var distance = absi(index - hovered)
  if distance <= 2:
   var spread = (18.0 if ui.phone else 28.0) if distance == 1 else 10.0
   destination.x += signi(index - hovered) * spread
 var half_extent = (absf(cos(angle)) * card.size.x + absf(sin(angle)) * card.size.y) * zoom.x * 0.5
 destination.x = clampf(destination.x + card.size.x * 0.5, edge_padding + half_extent, size.x - edge_padding - half_extent) - card.size.x * 0.5
 if tweens.has(index): tweens[index].kill()
 if not animated:
  card.position = destination
  card.rotation = angle
  card.scale = zoom
  return
 var tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 tween.tween_property(card, "position", destination, 0.2)
 tween.tween_property(card, "rotation", angle, 0.2)
 tween.tween_property(card, "scale", zoom, 0.2)
 tweens[index] = tween

func enabled() -> bool:
 return ready_for_input and not transitioning and not ui.busy and not is_instance_valid(ui.modal) and ui.screen == "run" and ui.game.s.get("phase") == "battle"

func hit_card(point: Vector2, tap: bool = false) -> int:
 # 放大卡片优先命中，避免点击其可见牌面却选中下面的邻牌。
 if hovered >= 0:
  var card: Control = cards.get_child(hovered)
  if Rect2(Vector2.ZERO, card.size).has_point(card.get_global_transform_with_canvas().affine_inverse() * point): return hovered
  # 二次点按命中让位后的可见部分，连续横滑仍使用固定槽位。
  if tap and ui.phone and slots.size() > 5:
   for i in range(slots.size() - 1, -1, -1):
    var other: Control = cards.get_child(i)
    if Rect2(Vector2.ZERO, other.size).has_point(other.get_global_transform_with_canvas().affine_inverse() * point): return i
   return -1
 return hit_slot(point)

func hit_slot(point: Vector2) -> int:
 # 固定槽位为回弹和悬停提供稳定入口，避免动画移动导致反复切换。
 for i in range(slots.size() - 1, -1, -1):
  if not cards.get_child(i).visible: continue
  var local = get_global_transform_with_canvas().affine_inverse() * point - slots[i].position - CARD_SIZE * 0.5
  local = local.rotated(-slots[i].rotation) + CARD_SIZE * 0.5
  if Rect2(Vector2.ZERO, CARD_SIZE).has_point(local): return i
 return -1

func set_hover(index: int) -> void:
 if hovered == index: return
 hovered = index
 for i in range(slots.size()): pose(i)

func _input(event: InputEvent) -> void:
 if ui and ui.phone: return
 if event is InputEventMouseMotion or event is InputEventMouseButton:
  pointer = event.position
  has_pointer = true
 if not enabled():
  if dragging >= 0: cancel_drag()
  elif hovered >= 0: set_hover(-1)
  return
 if event is InputEventKey and dragging >= 0:
  if event.pressed and event.keycode == KEY_ESCAPE: cancel_drag()
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion:
  pointer = event.position
  if dragging >= 0:
   move_drag()
   get_viewport().set_input_as_handled()
  else: set_hover(hit_card(pointer))
 elif event is InputEventMouseButton:
  pointer = event.position
  if event.button_index == MOUSE_BUTTON_RIGHT and dragging >= 0:
   cancel_drag()
   get_viewport().set_input_as_handled()
  elif event.button_index == MOUSE_BUTTON_LEFT:
   if event.pressed:
    var index = hit_card(pointer)
    if index >= 0:
     begin_drag(index)
     get_viewport().set_input_as_handled()
   elif dragging >= 0:
    finish_drag()
    get_viewport().set_input_as_handled()

func begin_drag(index: int) -> void:
 dragging = index
 hovered = -1
 var card: Control = cards.get_child(index)
 if tweens.has(index): tweens[index].kill()
 grab_offset = Vector2(0, -card.size.y * 0.16)
 card.rotation = 0
 card.scale = Vector2.ONE * HOVER_SCALE
 card.z_index = 60
 placeholder.position = slots[index].position
 placeholder.rotation = slots[index].rotation
 placeholder.size = card.size
 placeholder.show()
 for i in range(slots.size()):
  if i != index: pose(i)
 move_drag()

func move_drag() -> void:
 var card: Control = cards.get_child(dragging)
 var inverse = get_global_transform_with_canvas().affine_inverse()
 var center = inverse * pointer + grab_offset
 var lower = inverse * (ui.get_global_transform_with_canvas() * Vector2.ZERO)
 var upper = inverse * (ui.get_global_transform_with_canvas() * ui.size)
 center.x = clampf(center.x, lower.x + card.size.x * 0.6, upper.x - card.size.x * 0.6)
 center.y = clampf(center.y, lower.y + card.size.y * 0.6, upper.y - card.size.y * 0.6)
 card.position = center - card.size * 0.5
 update_targets()

func legal_target(index: int, target: int) -> bool:
 return ui.game.can_play_on(index, target)

func drop_target(index: int, point: Vector2) -> int:
 for target in range(ui.game.s.enemies.size()):
  var enemy: Control = ui.find_child("EnemyPanel%d" % target, true, false)
  if is_instance_valid(enemy) and Rect2(Vector2.ZERO, enemy.size).has_point(enemy.get_global_transform_with_canvas().affine_inverse() * point) and legal_target(index, target): return target
 return -1

func valid_drop(index: int, point: Vector2) -> bool:
 var data: Dictionary = ui.Data.card(ui.game.s.hand[index])
 if data.get("target", false): return drop_target(index, point) >= 0
 var field: Control = ui.find_child("Battlefield", true, false)
 return ui.game.can_play(index) and is_instance_valid(field) and Rect2(Vector2.ZERO, field.size).has_point(field.get_global_transform_with_canvas().affine_inverse() * point)

func overlay_for(control: Control) -> Panel:
 var overlay = Panel.new()
 overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var style = ui.box(Color(1.0, 0.8, 0.35, 0.04), ui.GOLD, 12, 0)
 style.set_border_width_all(3)
 style.shadow_color = Color(1.0, 0.7, 0.2, 0.22)
 style.shadow_size = 10
 overlay.add_theme_stylebox_override("panel", style)
 control.add_child(overlay)
 return overlay

func update_targets() -> void:
 clear_targets()
 var data: Dictionary = ui.Data.card(ui.game.s.hand[dragging])
 if data.get("target", false):
  for target in range(ui.game.s.enemies.size()):
   if legal_target(dragging, target):
    var enemy: Control = ui.find_child("EnemyPanel%d" % target, true, false)
    target_overlays[target] = overlay_for(enemy)
  var target = drop_target(dragging, pointer)
  if target >= 0:
   var enemy: Control = ui.find_child("EnemyPanel%d" % target, true, false)
   var card: Control = cards.get_child(dragging)
   var start = get_global_transform_with_canvas().affine_inverse() * (card.get_global_transform_with_canvas() * Vector2(card.size.x, card.size.y * 0.5))
   var end = get_global_transform_with_canvas().affine_inverse() * enemy.get_global_rect().get_center()
   var points = PackedVector2Array()
   var bend = Vector2(maxf(start.x, end.x) + 100, minf(start.y, end.y) - 70)
   for i in range(25):
    var t = i / 24.0
    points.append((1-t)*(1-t)*start + 2*(1-t)*t*bend + t*t*end)
   target_line.points = points
 else:
  var field: Control = ui.find_child("Battlefield", true, false)
  if ui.game.can_play(dragging): field_overlay = overlay_for(field)

func clear_targets() -> void:
 target_line.clear_points()
 for overlay in target_overlays.values():
  if is_instance_valid(overlay): overlay.free()
 target_overlays.clear()
 if is_instance_valid(field_overlay): field_overlay.free()

func cancel_drag() -> void:
 var previous = dragging
 dragging = -1
 hovered = -1
 placeholder.hide()
 clear_targets()
 for i in range(slots.size()): pose(i)
 if previous >= 0: feedback("已取消出牌。")

func feedback(value: String) -> void:
 ui.message = value
 var caption: Label = ui.find_child("StatusMessage", true, false)
 if is_instance_valid(caption): caption.text = value

func finish_drag() -> void:
 var index = dragging
 var legal = valid_drop(index, pointer)
 var target = drop_target(index, pointer) if ui.Data.card(ui.game.s.hand[index]).get("target", false) else -1
 if not legal:
  cancel_drag()
  feedback("能量不足，卡牌已返回手牌。" if ui.game.s.energy < ui.game.energy_cost(ui.Data.card(ui.game.s.hand[index])) else "落点或目标不合法，卡牌已返回手牌。")
  return
 dragging = -1
 placeholder.hide()
 clear_targets()
 ui.settings.play_click()
 ui.play_card(index, target)

func update_availability() -> void:
 for i in range(cards.get_child_count()):
  var data: Dictionary = ui.Data.card(ui.game.s.hand[i])
  var affordable: bool = ui.game.s.energy >= ui.game.energy_cost(data)
  var card: Control = cards.get_child(i)
  card.modulate = Color.WHITE if affordable else Color(0.57, 0.57, 0.6)
  var saturation = 1.0 if affordable else 0.35
  var material_value = ShaderMaterial.new()
  material_value.shader = AVAILABILITY_SHADER
  material_value.set_shader_parameter("saturation", saturation)
  card.material = material_value
  card.use_parent_material = false
  inherit_material(card, saturation)

func inherit_material(node: Node, saturation: float) -> void:
 for child in node.get_children():
  if child is CanvasItem:
   # The illustration keeps its rounded-window mask and applies the same desaturation itself.
   if child.material is ShaderMaterial and child.material.shader == ART_WINDOW_SHADER:
    child.material.set_shader_parameter("saturation", saturation)
   else:
    child.use_parent_material = true
  inherit_material(child, saturation)

func snapshot(excluding: int = -1) -> Array:
 var result: Array = []
 for i in range(cards.get_child_count()):
  if i == excluding: continue
  var card: Control = cards.get_child(i)
  result.append({"id":card.get_meta("hand_id"), "position":card.global_position, "rotation":card.rotation, "scale":card.scale, "visible":card.visible})
 return result

func animate_entry(previous: Array) -> void:
 transitioning = true
 await get_tree().process_frame
 if not is_inside_tree(): return
 initialize_layout()
 var pile: Control = ui.find_child("DrawPile", true, false)
 var from = get_global_transform_with_canvas().affine_inverse() * pile.get_global_rect().get_center() if is_instance_valid(pile) else Vector2(size.x, 0)
 for i in range(cards.get_child_count()):
  var card: Control = cards.get_child(i)
  if not card.visible: continue
  if i < previous.size() and previous[i].visible and previous[i].id == card.get_meta("hand_id"):
   card.position = get_global_transform_with_canvas().affine_inverse() * previous[i].position
   card.rotation = previous[i].rotation
   card.scale = previous[i].scale
  elif ui.phone:
   card.position.x = lerpf(card.position.x, (size.x - card.size.x) * 0.5, 0.24)
   card.position.y += 30
   card.rotation *= 0.4
   card.scale = Vector2.ONE * 0.90
  else:
   card.position = from - card.size * 0.5
   card.scale = Vector2.ONE * 0.3
   card.rotation = -0.25
  pose(i)
 if ui.phone:
  transitioning = false
  return
 await get_tree().create_timer(0.23).timeout
 transitioning = false
 if enabled() and has_pointer: set_hover(hit_card(pointer))

func fly_out(index: int) -> void:
 transitioning = true
 hovered = -1
 var card: Control = cards.get_child(index)
 if tweens.has(index): tweens[index].kill()
 card.z_index = 60
 var tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 tween.tween_property(card, "position", card.position + Vector2(0, -110), ui.battle_animator.duration(0.18))
 tween.tween_property(card, "modulate:a", 0.0, ui.battle_animator.duration(0.18))
 tween.tween_property(card, "scale", Vector2.ONE * 0.8, ui.battle_animator.duration(0.18))
 await tween.finished

func _notification(what: int) -> void:
 if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and dragging >= 0: cancel_drag()
