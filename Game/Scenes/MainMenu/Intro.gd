extends VideoStreamPlayer

const Mobile = preload("res://Game/Scenes/Mobile/Mobile.gd")
const INTRO_PATH = "res://Game/Assets/Videos/破阵_开场CG.ogv"
const MAIN = preload("res://Game/Scenes/Main.tscn")
const TitleTransition = preload("res://Game/Scenes/MainMenu/TitleTransition.gd")
const AppSettings = preload("res://Game/Scripts/SaveSystem/AppSettings.gd")

const SkipButton = preload("res://Game/Scenes/UI/AdventureArtButton.gd")
const MenuArt = preload("res://Game/Scenes/UI/SettingsView.gd")
# Independent of run saves and of the resettable sound/display preferences.
var progress_path := "user://intro.cfg"
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var skip_button: TextureButton
var opening_title := false
var watched := false
var pointer := -1
var start := Vector2.ZERO
var pressed_skip := false

func _ready() -> void:
 # Apply saved volume and fullscreen without starting the menu audio players.
 var settings = AppSettings.new()
 settings.load_settings(AppSettings.SETTINGS_PATH, DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED)
 settings.free()
 previous_mouse_mode = Input.mouse_mode
 Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
 var path = "res://Game/Assets/Videos/Mobile/intro.ogv" if Mobile.enabled() else INTRO_PATH
 if Mobile.enabled():
  get_tree().quit_on_go_back = false
  Mobile.prepare(get_window())
  Mobile.fit(self)
  get_viewport().size_changed.connect(_fit_intro)
 if ResourceLoader.exists(path):
  stream = load(path) as VideoStream
 if stream:
  finished.connect(_on_finished, CONNECT_ONE_SHOT)
  play()
  var progress := ConfigFile.new()
  watched = progress.load(progress_path) == OK and progress.get_value("intro","completed",false) == true
 if not is_playing():
  push_warning("开场 CG 无法播放，直接进入开始界面。")
  _open_title.call_deferred(false)

func _fit_intro() -> void:
 pointer = -1
 Mobile.fit(self)

func _show_skip() -> void:
 var art := AtlasTexture.new()
 art.atlas = MenuArt.SECONDARY_BUTTON_ART
 art.region = MenuArt.SECONDARY_BUTTON_REGION
 var button = SkipButton.new()
 button.name = "SkipIntro"
 button.set_face(art)
 button.set_caption("跳过" if Mobile.enabled() else "跳过   Esc")
 button.caption_label.add_theme_font_size_override("font_size", 36 if Mobile.enabled() else 25)
 button.pressed.connect(_skip)
 add_child(button)
 button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 button.offset_left = -238
 button.offset_right = -36
 button.offset_top = -96
 button.offset_bottom = -32
 if Mobile.enabled():
  button.offset_left = -338
  button.offset_right = -68
  button.offset_top = -164
  button.offset_bottom = -46
 skip_button = button
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
 if opening_title or not watched or paused: return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  if skip_button: _skip()
  return
 var finger := event is InputEventScreenTouch
 if not finger and not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT): return
 # Native touch and mouse must not both activate the revealed button.
 if not finger and event.device == InputEvent.DEVICE_ID_EMULATION:
  get_viewport().set_input_as_handled()
  return
 if not finger and skip_button: return
 get_viewport().set_input_as_handled()
 var id : int = event.index if finger else 10000
 var pos : Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
 var inside := Rect2(Vector2.ZERO,size).has_point(pos)
 if event.canceled:
  if pointer == id: pointer = -1
 elif event.pressed:
  if pointer >= 0 or not inside: return
  pointer = id
  start = pos
  pressed_skip = skip_button != null and skip_button.get_rect().has_point(pos)
 elif pointer == id:
  pointer = -1
  if not inside or start.distance_to(pos)>32: return
  if not skip_button: _show_skip()
  elif pressed_skip and skip_button.get_rect().has_point(pos): _skip()

func _skip() -> void:
 if not skip_button or opening_title or not is_playing(): return
 # Freeze the current frame for the title dissolve without signaling completion.
 paused = true
 _open_title()

func _on_finished() -> void:
 if opening_title: return
 if not watched:
  var progress := ConfigFile.new()
  progress.set_value("intro", "completed", true)
  if progress.save(progress_path) != OK:
   push_warning("无法记录开场动画播放进度，下次启动需重新观看。")
 _open_title()

func _open_title(with_transition: bool = true) -> void:
 if opening_title: return
 opening_title = true
 if skip_button: skip_button.hide()
 var menu = MAIN.instantiate()
 # Keep the live window, including changes made while the CG was playing.
 menu.settings.inherit_window_mode = true
 if with_transition:
  var transition = TitleTransition.new()
  get_tree().root.add_child(transition)
  transition.begin(get_video_texture(), menu, previous_mouse_mode)
  previous_mouse_mode = Input.MOUSE_MODE_HIDDEN
 get_tree().change_scene_to_node(menu)

func _notification(what: int) -> void:
 if not is_inside_tree() or opening_title or not Mobile.enabled(): return
 if what == NOTIFICATION_WM_GO_BACK_REQUEST: _skip()
 elif what == NOTIFICATION_APPLICATION_PAUSED:
  pointer=-1
  paused=true
 elif what == NOTIFICATION_APPLICATION_RESUMED:
  paused=false
  _fit_intro.call_deferred()

func _exit_tree() -> void:
 Input.mouse_mode = previous_mouse_mode
