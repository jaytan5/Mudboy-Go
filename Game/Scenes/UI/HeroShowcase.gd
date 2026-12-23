extends Control
## Independent 3D portrait. The viewport redraws only when the view changes.

const PORTRAIT_SHADER = preload("res://Game/Scenes/UI/HeroPortrait.gdshader")
const START_YAW = 30.8
const START_PITCH = 8.4
const CAMERA_DISTANCE = 4.70
const START_HEIGHT = 0.534
const GOLD = Color("edc27c")

@onready var studio: SubViewport = $Studio
@onready var camera: Camera3D = $Studio/Camera
@onready var turntable: Node3D = $Studio/Turntable
@onready var status: Label = $Overlay/Stack/Status
@onready var footer: HBoxContainer = $Overlay/Stack/Footer
@onready var hint: Label = $Overlay/Stack/Footer/Hint

var spin_button: TextureButton
var yaw := START_YAW
var pitch := START_PITCH
var zoom := 1.0
var height := START_HEIGHT
var dragging := false
var spinning := false
var loaded := false

func setup(ui: Control, close_button: TextureButton) -> void:
 set_process(false)
 focus_mode = FOCUS_ALL
 grab_focus()
 $Backdrop.show_behind_parent = true
 var header = $Overlay/Stack/Header
 var emblem = Control.new()
 emblem.mouse_filter = MOUSE_FILTER_IGNORE
 emblem.custom_minimum_size.x = 54
 header.add_child(emblem)
 header.add_child(ui.label("主人公 3D 展示", 35, Color("ffedce")))
 ui.spacer(header)
 close_button.tooltip_text = "返回  (Esc)"
 header.add_child(close_button)
 ui.spacer(footer)
 spin_button = ui.ADVENTURE_UI.button(ui, "自动旋转", _toggle_spin, true, Vector2(176, 55))
 spin_button.name = "SpinHero"
 footer.add_child(spin_button)
 var reset_button = ui.ADVENTURE_UI.button(ui, "复位", _reset, false, Vector2(147, 55))
 reset_button.name = "ResetHero"
 footer.add_child(reset_button)
 if ui.phone:
  close_button.custom_minimum_size=Vector2(104,104)
  hint.add_theme_font_size_override("font_size",30)
  for button in [spin_button,reset_button]:
   button.custom_minimum_size=Vector2(248,98)
   button.caption_label.add_theme_font_size_override("font_size",32)
 footer.hide()
 resized.connect(queue_redraw)
 queue_redraw()

func display(scene: PackedScene) -> void:
 var model = scene.instantiate()
 var meshes = model.find_children("*", "MeshInstance3D", true, false)
 var mesh: MeshInstance3D = null if meshes.is_empty() else meshes.front()
 if mesh == null or not mesh.get_active_material(0) is StandardMaterial3D:
  model.free()
  show_error()
  return
 var original: StandardMaterial3D = mesh.get_active_material(0)
 var surface = ShaderMaterial.new()
 surface.shader = PORTRAIT_SHADER
 surface.set_shader_parameter("albedo_map", original.albedo_texture)
 surface.set_shader_parameter("normal_map", original.normal_texture)
 surface.set_shader_parameter("surface_map", original.get_meta("surface_map") if original.has_meta("surface_map") else load("res://Game/Assets/Characters/HeroSurface.png"))
 mesh.material_override = surface
 turntable.add_child(model)
 status.text = ""
 $Portrait.show()
 footer.show()
 loaded = true
 _refresh()

func show_error() -> void:
 status.text = "主人公模型载入失败，请返回重试。"

func _refresh() -> void:
 turntable.rotation_degrees.y = yaw
 var target = Vector3(0.035 / zoom, height, 0)
 var direction = Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
 # Pull back slightly from above so the entire turntable stays inside the frame.
 var distance = CAMERA_DISTANCE + 0.25 * smoothstep(START_PITCH, 20.0, pitch)
 camera.position = target + direction * distance / zoom
 camera.look_at(target)
 hint.visible = zoom < 2.75
 studio.render_target_update_mode = SubViewport.UPDATE_ONCE

func _set_spin(enabled: bool) -> void:
 spinning = enabled
 set_process(spinning)
 spin_button.caption_label.text = "暂停旋转" if spinning else "自动旋转"

func _toggle_spin() -> void:
 _set_spin(not spinning)

func _process(delta: float) -> void:
 yaw = fposmod(yaw + 25.0 * delta, 360.0)
 _refresh()

func _reset() -> void:
 _set_spin(false)
 yaw = START_YAW
 pitch = START_PITCH
 zoom = 1.0
 height = START_HEIGHT
 _refresh()

func _zoom(steps: float) -> void:
 var next = clampf(zoom * pow(1.14, steps), 1.0, 3.2)
 if next == zoom: return
 # Raise the focal point towards the face when moving in from the full portrait.
 var offset = height - lerpf(START_HEIGHT, 0.89, smoothstep(1.0, 2.45, zoom))
 var focus_height = lerpf(START_HEIGHT, 0.89, smoothstep(1.0, 2.45, next))
 height = START_HEIGHT if next == 1.0 else clampf(focus_height + offset, 0.52 / next, 1.12 - 0.52 / next)
 zoom = next
 _refresh()

func _gui_input(event: InputEvent) -> void:
 if not loaded: return
 if event is InputEventMouseButton:
  if event.button_index == MOUSE_BUTTON_LEFT:
   dragging = event.pressed
   if dragging:
    grab_focus()
    _set_spin(false)
  elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
   _zoom(event.factor * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0))
  accept_event()
 elif event is InputEventMouseMotion and dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
  yaw = fposmod(yaw + event.relative.x * 0.39, 360.0)
  if zoom > 1.0:
   height = clampf(height + event.relative.y * 1.26 / (size.y * zoom), 0.52 / zoom, 1.12 - 0.52 / zoom)
  else:
   pitch = clampf(pitch + event.relative.y * 0.12, -3.0, 27.0)
  _refresh()
  accept_event()
 elif event is InputEventKey and event.pressed:
  match event.keycode:
   KEY_LEFT, KEY_RIGHT:
    _set_spin(false)
    yaw += 10 if event.keycode == KEY_RIGHT else -10
    _refresh()
   KEY_UP: _zoom(1)
   KEY_DOWN: _zoom(-1)
   KEY_HOME: _reset()
   _: return
  accept_event()

func _draw() -> void:
 var border = Rect2(Vector2(23, 23), size - Vector2(46, 46))
 draw_rect(border, Color(GOLD, 0.38), false, 1.5, true)
 for corner in [border.position, border.end, Vector2(border.end.x, border.position.y), Vector2(border.position.x, border.end.y)]:
  var inward = (border.get_center() - corner).sign()
  draw_line(corner, corner + Vector2(inward.x * 43, 0), GOLD, 2.5, true)
  draw_line(corner, corner + Vector2(0, inward.y * 43), GOLD, 2.5, true)
  draw_circle(corner + inward * 7.0, 2.5, GOLD, true, -1, true)
 var center = Vector2(91, 75)
 draw_arc(center, 19, 0, TAU, 64, GOLD, 1.6, true)
 for i in range(4):
  var axis = Vector2.UP.rotated(i * PI / 2.0)
  var tip = center + axis * 26
  var side = axis.orthogonal() * 5
  draw_colored_polygon([center, tip, center + side], GOLD)
  draw_colored_polygon([center, tip, center - side], Color("9c6033"))
 draw_circle(center, 4, Color("fff0c3"), true, -1, true)
