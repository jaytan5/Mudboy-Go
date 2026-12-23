extends SceneTree
## Run with a graphical display and --audio-driver Dummy. No user settings are written.

var failures := 0
var changes := 0

func _initialize() -> void:
 call_deferred("run")

func display_state() -> Array:
 return [root.mode, root.size, root.current_screen, root.get_visible_rect().size]

func resized() -> void:
 changes += 1

func run() -> void:
 if DisplayServer.get_name() == "headless":
  printerr("This test needs a window.")
  quit(1)
  return
 var tracking := "user://test-display-%s.cfg" % Time.get_ticks_usec()
 for mode in [Window.MODE_MAXIMIZED, Window.MODE_FULLSCREEN, Window.MODE_WINDOWED]:
  var scene = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
  scene.progress_path = tracking
  change_scene_to_node(scene)
  await scene_changed
  var intro := current_scene as VideoStreamPlayer
  root.mode = mode
  if mode == Window.MODE_WINDOWED:
   root.size = Vector2i(1152, 648)
  await create_timer(0.65).timeout
  var before := display_state()
  changes = 0
  root.size_changed.connect(resized)
  # Exercise the same signal as the real video without waiting a minute per mode.
  intro.finished.emit()
  await scene_changed
  await create_timer(1.85).timeout
  var after := display_state()
  var matches: bool = current_scene.settings.fullscreen == (mode == Window.MODE_FULLSCREEN)
  root.size_changed.disconnect(resized)
  print("CG ", before, " -> title ", after, " resize events=", changes, " settings match=", matches)
  if before[0] != mode or before != after or changes != 0 or not matches:
   failures += 1
  current_scene.settings.menu_music_player.stop()
  await create_timer(0.2).timeout
 if FileAccess.file_exists(tracking): DirAccess.remove_absolute(tracking)
 print("Display failures: ", failures)
 quit(1 if failures else 0)
