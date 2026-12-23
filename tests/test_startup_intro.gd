extends SceneTree
## Run with --audio-driver Dummy. Use real time so the CG audio and video stay in sync.

var completed := false
var failures := 0
var resize_count := 0

func _initialize() -> void:
 call_deferred("run")

func expect(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  printerr("FAIL: ", message)

func capture(label: String) -> void:
 if DisplayServer.get_name() == "headless": return
 await RenderingServer.frame_post_draw
 var path := "res://test-results/startup-" + label + ".png"
 expect(root.get_texture().get_image().save_png(path) == OK, path)

func press_key(code: Key) -> void:
 for pressed in [true, false]:
  var event := InputEventKey.new()
  event.keycode = code
  event.pressed = pressed
  root.push_input(event)

func run() -> void:
 if "--phone-preview" in OS.get_cmdline_user_args():
  root.size=Vector2i(1600,720)
  await process_frame
 var entry = ProjectSettings.get_setting("application/run/main_scene")
 var tracking := "user://test-cg-%s.cfg" % Time.get_ticks_usec()
 var launch = load(entry).instantiate()
 launch.progress_path = tracking
 if change_scene_to_node(launch) != OK:
  quit(1)
  return
 await scene_changed
 var intro := current_scene as VideoStreamPlayer
 if not intro or not intro.is_playing():
  printerr("FAIL: CG did not start")
  quit(1)
  return
 intro.finished.connect(func(): completed = true)
 if "--phone-preview" in OS.get_cmdline_user_args():
  expect(intro.size==Vector2(1600,900),"16:9 video")
  expect(root.get_final_transform().origin==Vector2(160,0),"black bars at launch")
 expect(not intro.loop and intro.volume > 0, "CG plays once with audio")
 expect(intro.stream.resource_path.ends_with("Mobile/intro.ogv" if "--phone-preview" in OS.get_cmdline_user_args() else "破阵_开场CG.ogv"), "correct video")
 var start := Time.get_ticks_msec()
 for seconds in [2, 30, 58]:
  while is_instance_valid(intro) and intro.stream_position < seconds and Time.get_ticks_msec() - start < 70000:
   await process_frame
  if not is_instance_valid(intro) or intro.stream_position < seconds:
   expect(false, "CG stopped early or stalled")
   break
  print("CG ", intro.stream_position, "s")
  expect(root.find_child("MenuBGM", true, false) == null, "no menu music during CG")
  await capture(str(seconds))
  expect(not intro.has_node("SkipIntro") and not FileAccess.file_exists(tracking), "first viewing cannot be skipped")
  if seconds == 2:
   press_key(KEY_ESCAPE)
   press_key(KEY_ENTER)
 var initial_mode := root.mode
 var initial_size := root.size
 var initial_screen := root.current_screen
 root.size_changed.connect(func(): resize_count += 1)
 while (current_scene == null or current_scene is VideoStreamPlayer) and Time.get_ticks_msec() - start < 75000:
  await process_frame
 print("Transition at ", (Time.get_ticks_msec() - start) / 1000.0, "s")
 expect(completed, "natural end of CG")
 var progress := ConfigFile.new()
 expect(progress.load(tracking) == OK and progress.get_value("intro","completed",false) == true, "natural end enables future skips")
 if FileAccess.file_exists(tracking): DirAccess.remove_absolute(tracking)
 if not current_scene or not current_scene.has_node("TitleScreen/TitlePrompt"):
  printerr("FAIL: title did not appear")
  quit(1)
  return
 var cover = root.get_node_or_null("TitleTransition")
 if not cover:
  printerr("FAIL: missing title transition")
  quit(1)
  return
 if "--phone-preview" in OS.get_cmdline_user_args():
  expect(cover.get_global_rect()==current_scene.get_global_rect(),"same frame at transition")
  expect(root.get_final_transform().origin==Vector2(160,0),"unchanged bars")
 var logo = current_scene.get_node("TitleScreen/TitleLogo")
 var prompt = current_scene.get_node("TitleScreen/TitlePrompt")
 var music = current_scene.settings.menu_music_player
 await capture("handoff")
 await create_timer(0.24).timeout
 expect(cover.modulate.a > 0 and cover.modulate.a < 1, "CG gently dissolves")
 expect(logo.scale.x > 1.8 and prompt.modulate.a == 0, "title matches CG before moving")
 expect(logo.get_global_rect().get_center().is_equal_approx(current_scene.size * 0.5), "logos aligned during blend")
 expect(music.volume_linear > 0 and music.volume_db < -12, "menu music fades in")
 await capture("blend")
 press_key(KEY_ENTER)
 expect(current_scene.screen == "title", "input during transition is ignored")
 await create_timer(0.62).timeout
 expect(logo.scale.x > 1 and logo.scale.x < 1.9, "logo moves into place")
 await capture("motion")
 await create_timer(1.0).timeout
 expect(not is_instance_valid(cover) and logo.scale.is_equal_approx(Vector2.ONE), "transition removed")
 expect(is_equal_approx(prompt.modulate.a, 1.0) and is_equal_approx(music.volume_db, -12.0), "normal prompt and music restored")
 expect(current_scene.settings.menu_music_player.playing, "title music starts")
 expect(current_scene.home_view_component.video.is_playing(), "title background starts")
 await capture("title")
 press_key(KEY_ENTER)
 await process_frame
 expect(current_scene.has_node("HomeScreen/HomeNew"), "menu opens on first title input")
 print("CG to menu: ", initial_mode, " ", initial_size, " -> ", root.mode, " ", root.size, " resize events=", resize_count)
 expect(root.mode == initial_mode and root.size == initial_size and root.current_screen == initial_screen and resize_count == 0, "display unchanged from CG to menu")
 await capture("menu")
 current_scene.settings.menu_music_player.stop()
 await create_timer(0.25).timeout
 print("Startup failures: ", failures)
 quit(1 if failures else 0)
