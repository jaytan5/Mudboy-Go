extends TextureRect
## Keep the final CG frame across the scene change, then match its logo to the title.

const BLEND_TIME := 0.58
const MOVE_START := 0.53
const MOVE_TIME := 1.0
const CG_LOGO_SCALE := 1.947
const PROMPT_TIME := 0.42
var music_level: float

func begin(frame: Texture2D, menu: Control, mouse_mode: Input.MouseMode) -> void:
 name = "TitleTransition"
 texture = frame
 expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 if menu.phone:
  _fit_cover()
  get_viewport().size_changed.connect(_fit_cover)
 z_index = 100
 # AppSettings is ready just before GameShell starts the first music buffer.
 menu.settings.ready.connect(_prepare_music.bind(menu.settings), CONNECT_ONE_SHOT)
 await get_tree().scene_changed
 menu.set_process_input(false)
 menu.set_process_unhandled_key_input(false)
 menu.game_cursor.set_process_input(false)
 var logo: TextureRect = menu.get_node("TitleScreen/TitleLogo")
 var prompt: Label = menu.get_node("TitleScreen/TitlePrompt")
 var music: AudioStreamPlayer = menu.settings.menu_music_player
 prompt.modulate.a = 0.0
 # Wait for layout and the first decoded background frame behind the opaque cover.
 await get_tree().process_frame
 var resting_position := logo.position
 logo.pivot_offset = logo.size * 0.5
 logo.position = menu.size * 0.5 - logo.pivot_offset
 logo.scale = Vector2.ONE * CG_LOGO_SCALE
 var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 tween.tween_property(self, "modulate:a", 0.0, BLEND_TIME)
 tween.tween_property(music, "volume_linear", music_level, 1.5)
 tween.tween_property(logo, "position", resting_position, MOVE_TIME).set_delay(MOVE_START)
 tween.tween_property(logo, "scale", Vector2.ONE, MOVE_TIME).set_delay(MOVE_START)
 tween.tween_property(prompt, "modulate:a", 1.0, PROMPT_TIME).set_delay(1.22)
 await tween.finished
 menu.set_process_input(true)
 menu.set_process_unhandled_key_input(true)
 menu.game_cursor.set_process_input(true)
 Input.mouse_mode = mouse_mode
 queue_free()

func _fit_cover() -> void:
 preload("res://Game/Scenes/Mobile/Mobile.gd").fit(self)

func _prepare_music(settings: Node) -> void:
 var music: AudioStreamPlayer = settings.menu_music_player
 music_level = music.volume_linear
 music.volume_linear = 0.0
