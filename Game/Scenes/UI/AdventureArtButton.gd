extends "res://Game/Scenes/MainMenu/HomeMenuButton.gd"
## 对话框按钮保持固定轮廓；按下只改变内部受光与文字深度。

const Slice = preload("res://Game/Scenes/UI/NineSlice.gd")
var face := Slice.new()
var hit_mask: BitMap

func set_face(art: AtlasTexture, masks: Dictionary = {}) -> void:
 face.configure(art)
 add_child(face)
 resized.connect(_resize_face)
 var key = art.atlas.resource_path
 if not masks.has(key):
  var mask = BitMap.new()
  mask.create_from_image_alpha(art.get_image(), 0.5)
  masks[key] = mask
 hit_mask = masks[key]
 _resize_face()

func _resize_face() -> void:
 face.fit(size)

func _has_point(point: Vector2) -> bool:
 if not Rect2(Vector2.ZERO,size).has_point(point): return false
 var pixel = face.source_pixel(point)
 return Rect2i(Vector2i.ZERO,hit_mask.get_size()).has_point(pixel) and hit_mask.get_bitv(pixel)

func update_feedback(pressed: bool = false) -> void:
 if is_instance_valid(feedback_tween): feedback_tween.kill()
 scale = Vector2.ONE
 var tint = base_tint
 mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
 if disabled:
  tint = Color(0.63, 0.60, 0.55, 0.83)
 elif pressed:
  tint = base_tint * Color(0.83, 0.80, 0.76, 1.0)
 elif hovered or has_focus():
  tint = base_tint * Color(1.10, 1.075, 1.025, 1.0)
 feedback_tween = create_tween().set_parallel(true)
 feedback_tween.tween_property(face, "self_modulate", tint, 0.10)
 if is_instance_valid(caption_label):
  var inset = -1.0 if pressed and not disabled else -3.0
  feedback_tween.tween_property(caption_label, "offset_top", inset, 0.10)
  feedback_tween.tween_property(caption_label, "offset_bottom", inset, 0.10)
