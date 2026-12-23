extends RefCounted

const DESIGN = Vector2(1600,900)

static func enabled() -> bool:
 return OS.has_feature("mobile") or "--phone-preview" in OS.get_cmdline_user_args()

static func prepare(window: Window) -> void:
 if not enabled(): return
 # Let the engine reserve black bars outside the same canvas from the CG to results.
 window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
 window.min_size = Vector2i.ZERO
 Input.emulate_mouse_from_touch = false

static func content_rect(window_size: Vector2, safe: Rect2) -> Rect2:
 # Convert physical insets only where a cutout actually enters the letterboxed game.
 if window_size.x<=0 or window_size.y<=0 or not safe.has_area(): return Rect2(Vector2.ZERO,DESIGN)
 var ratio := minf(window_size.x/DESIGN.x,window_size.y/DESIGN.y)
 var canvas := Rect2((window_size-DESIGN*ratio)*.5,DESIGN*ratio)
 if safe.grow(0.001).encloses(canvas): return Rect2(Vector2.ZERO,DESIGN)
 var available := safe.intersection(canvas)
 if not available.has_area(): return Rect2(Vector2.ZERO,DESIGN)
 var k := minf(available.size.x/canvas.size.x,available.size.y/canvas.size.y)
 var extent := DESIGN*k
 return Rect2((available.get_center()-canvas.position)/ratio-extent*.5,extent)

static func fit(ui: Control) -> void:
 var bounds := Rect2(Vector2.ZERO,DESIGN)
 if OS.has_feature("mobile"):
  bounds=content_rect(Vector2(ui.get_window().size),Rect2(DisplayServer.get_display_safe_area()))
 ui.set_anchors_preset(Control.PRESET_TOP_LEFT)
 ui.size=DESIGN
 ui.scale=Vector2.ONE*(bounds.size.x/DESIGN.x)
 ui.position=bounds.position
 ui.clip_contents=true
