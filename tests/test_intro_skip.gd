extends SceneTree
## Short regression. test_startup_intro.gd separately waits for the natural end.
var tracking := "user://test-skip-%s-%s.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
var failures := 0
var checks := 0

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL: ",message)

func launch():
 var scene = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
 scene.progress_path = tracking
 change_scene_to_node(scene)
 await scene_changed
 await create_timer(.32).timeout
 check(scene.is_playing(),"intro plays")
 return scene

func escape() -> void:
 for state in [true,false]:
  var event := InputEventKey.new()
  event.keycode = KEY_ESCAPE
  event.pressed = state
  root.push_input(event,true)

func click(point: Vector2) -> void:
 var move := InputEventMouseMotion.new()
 move.position = point
 root.push_input(move,true)
 for state in [true,false]:
  var event := InputEventMouseButton.new()
  event.position = point
  event.button_index = MOUSE_BUTTON_LEFT
  event.pressed = state
  root.push_input(event,true)

func touch(point:Vector2, canceled=false) -> void:
 for state in [true,false]:
  var event := InputEventScreenTouch.new()
  event.position=point
  event.pressed=state
  event.canceled=canceled and not state
  root.push_input(event,true)

func check_handoff() -> void:
 await create_timer(2.1).timeout
 check(current_scene != null and current_scene.has_node("TitleScreen/TitlePrompt"),"title appeared once")
 check(not root.has_node("TitleTransition"),"transition complete")
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,"pointer restored")
 if current_scene and not current_scene is VideoStreamPlayer:
  check(current_scene.settings.menu_music_player.playing,"title music restored")
  current_scene.settings.menu_music_player.stop()

func run() -> void:
 root.size = Vector2i(1600,720) if "--phone-preview" in OS.get_cmdline_user_args() else Vector2i(1600,900)
 var intro = await launch()
 check(not intro.has_node("SkipIntro"),"no skip on first launch")
 escape()
 click(Vector2(1463,836))
 touch(Vector2(1350,802))
 check(not intro.has_node("SkipIntro"),"no reveal during first play")
 await process_frame
 check(is_instance_valid(intro) and current_scene == intro and intro.is_playing(),"first launch ignores skip input")
 # Change scenes mid-playback to model an interrupted first launch.
 intro = await launch()
 check(not intro.has_node("SkipIntro") and not FileAccess.file_exists(tracking),"interrupted video is still locked")
 intro.finished.emit()
 await check_handoff()
 check(FileAccess.file_exists(tracking),"finished flag saved")
 for use_mouse in [true,false]:
  intro = await launch()
  check(not intro.has_node("SkipIntro"),"hidden at launch")
  escape()
  check(not intro.opening_title and not intro.has_node("SkipIntro"),"hidden shortcut cannot skip")
  touch(Vector2(800,450),true)
  click(Vector2(-80,320))
  check(not intro.has_node("SkipIntro"),"cancel and bars do not reveal")
  if use_mouse: click(Vector2(1463,810))
  else: touch(Vector2(1380,802))
  await process_frame
  check(not intro.opening_title and intro.is_playing(),"first tap over button only reveals")
  var button = intro.get_node_or_null("SkipIntro")
  check(button != null and button.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,"return launch shows skip")
  if not button: break
  if use_mouse:
   if DisplayServer.get_name() != "headless":
    DirAccess.make_dir_recursive_absolute("res://test-results")
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png("res://test-results/startup-skip.png")==OK,"capture")
   click(button.get_global_rect().get_center())
  else:
   touch(button.get_global_rect().get_center())
  check(intro.opening_title,"skip accepted")
  await check_handoff()
 if FileAccess.file_exists(tracking): DirAccess.remove_absolute(tracking)
 unload_current_scene()
 await create_timer(.45).timeout
 print("INTRO SKIP: ",checks," checks, ",failures," failed")
 quit(1 if failures else 0)
