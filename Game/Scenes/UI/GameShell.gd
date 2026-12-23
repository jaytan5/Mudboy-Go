extends Control
const Mobile = preload("res://Game/Scenes/Mobile/Mobile.gd")
const TouchRouter = preload("res://Game/Scenes/Mobile/TouchRouter.gd")
const PhoneUI = preload("res://Game/Scenes/Mobile/PhoneUI.gd")
var phone := Mobile.enabled()
var touch
const Data = preload("res://Game/Scripts/CardSystem/CardCatalog.gd")
const Run = preload("res://Game/Scripts/Combat/CombatState.gd")
const SaveSystem = preload("res://Game/Scripts/SaveSystem/SaveSystem.gd")
const Sigil = preload("res://Game/Scenes/Enemy/Sigil.gd")
const DeckManager = preload("res://Game/Scripts/CardSystem/DeckManager.gd")
const BG = Color("0c1220")
const PANEL = Color("141f30")
const PANEL_LIGHT = Color("1c2b40")
const TEXT = Color("eef1f6")
const MUTED = Color("94a6bd")
const GOLD = Color("e7b777")
const GREEN = Color("75cbb3")
const RED = Color("f08e85")
const READING_FONT = preload("res://Game/Assets/Fonts/MiSans-Regular.ttf")
const DISPLAY_FONT = preload("res://Game/Assets/Fonts/方圆体-标题.tres")
const BATTLE_TITLE_FONT = preload("res://Game/Assets/Fonts/战斗界面标题粗体.tres")
const BATTLE_READING_FONT = preload("res://Game/Assets/Fonts/战斗界面正文粗体.tres")
const NEW_ADVENTURE_DIALOG = preload("res://Game/Scenes/UI/NewAdventureDialog.gd")
const ADVENTURE_UI = preload("res://Game/Scenes/UI/AdventureUI.gd")
const RELIC_EMBLEM = preload("res://Game/Assets/UI/BattleHD/relic_collection.svg")
const AFTER_BATTLE = preload("res://Game/Scenes/UI/AfterBattle.gd")
const RELIC_ICONS = {
 "battery": preload("res://Game/Assets/UI/BattleHD/energy_full.png"),
 "heart": preload("res://Game/Assets/UI/BattleHD/heart_icon.png"),
 "book": ADVENTURE_UI.BOOK_ICON,
 "coin": preload("res://Game/Assets/UI/BattleHD/coin.png"),
 "flask": preload("res://Game/Assets/UI/BattleHD/potion.png"),
 "iron_core": preload("res://Game/Assets/UI/BattleHD/shield.png"),
 "blade_core": preload("res://Game/Assets/UI/BattleHD/swords.png"),
 "venom_core": preload("res://Game/Assets/UI/BattleHD/talent_venom_v2.png"),
 "fang": preload("res://Game/Assets/UI/Adventure/遗物/进阶宝石.png"),
 "shell": preload("res://Game/Assets/UI/Adventure/遗物/连击齿轮.png"),
 "spikes": preload("res://Game/Assets/UI/Adventure/遗物/逆命护符.png"),
}
var mainmenu_view_component = preload("res://Game/Scenes/MainMenu/MainMenuView.tscn").instantiate()
var battle_view_component = preload("res://Game/Scenes/Battle/BattleView.tscn").instantiate()
var map_view_component = preload("res://Game/Scenes/Map/MapView.tscn").instantiate()
var card_view_component = preload("res://Game/Scenes/Card/CardView.tscn").instantiate()
var enemy_view_component = preload("res://Game/Scenes/Enemy/EnemyView.tscn").instantiate()
var ui_view_component = preload("res://Game/Scenes/UI/UIView.tscn").instantiate()
var home_view_component = preload("res://Game/Scenes/MainMenu/HomeView.tscn").instantiate()
var settings_view_component = preload("res://Game/Scenes/UI/SettingsView.tscn").instantiate()
var settings = preload("res://Game/Scripts/SaveSystem/AppSettings.gd").new()
var game = Run.new()
var deck_manager = DeckManager.new()
var layout: Control
var modal: Control
var illustration_overlay: Button
var screen = "title"
var resuming = false
var on_menu: bool:
 get: return screen in ["title", "home", "routes"]
 set(value): screen = "routes" if value else "run"
var selected_route = "venom"
var selected_difficulty = "easy"
var message = ""
var busy = false
var hand_transition_snapshot: Variant = null
var battle_animator = preload("res://Game/Scenes/Battle/BattleAnimator.gd").new()
var game_cursor = preload("res://Game/Scenes/UI/GameCursor.gd").new()
signal combat_animation_finished

func _ready() -> void:
 add_child(battle_animator)
 if phone:
  Mobile.prepare(get_window())
  touch = TouchRouter.new(self)
  get_tree().quit_on_go_back = false
  get_viewport().size_changed.connect(_fit_phone)
 add_child(game_cursor)
 add_child(settings)
 add_child(home_view_component)
 add_child(settings_view_component)
 add_child(mainmenu_view_component)
 add_child(battle_view_component)
 add_child(map_view_component)
 add_child(card_view_component)
 add_child(enemy_view_component)
 add_child(ui_view_component)
 var skin = Theme.new()
 skin.default_font = READING_FONT
 skin.set_font("font", "Button", DISPLAY_FONT)
 skin.default_font_size = 17
 skin.set_color("font_color", "Label", TEXT)
 skin.set_color("font_color", "Button", TEXT)
 skin.set_color("font_hover_color", "Button", TEXT)
 skin.set_color("font_disabled_color", "Button", Color("66768b"))
 skin.set_stylebox("normal", "Button", box(PANEL_LIGHT, Color("34455e"), 10, 10))
 skin.set_stylebox("hover", "Button", box(Color("283b54"), GOLD, 10, 10))
 skin.set_stylebox("pressed", "Button", box(Color("35475e"), GOLD, 10, 10))
 skin.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 10, 2))
 skin.set_stylebox("disabled", "Button", box(Color("141d2b"), Color("253047"), 10, 10))
 theme = skin
 if phone:
  _fit_phone()
 else:
  set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 render()

func _fit_phone() -> void:
 if phone and is_inside_tree(): Mobile.fit(self)

func _notification(what: int) -> void:
 if not phone or not touch or not is_inside_tree(): return
 if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  touch.reset()
  if what == NOTIFICATION_APPLICATION_PAUSED and screen in ["run","map"]: persist()
 elif what == NOTIFICATION_APPLICATION_RESUMED: _fit_phone.call_deferred()
 elif what == NOTIFICATION_WM_GO_BACK_REQUEST: phone_back()

func phone_back() -> void:
 if busy or not is_processing_input(): return
 var controls = find_child("PhoneControls",true,false)
 var had_selection = controls != null and controls.selected >= 0
 touch.reset()
 if is_instance_valid(illustration_overlay): close_card_illustration()
 elif is_instance_valid(modal):
  if modal.has_meta("back_action"): modal.get_meta("back_action").call()
  else: close_modal()
 elif had_selection: controls.clear_choice()
 elif screen in ["map","run"]: show_game_menu()
 elif screen == "routes": return_home()
 elif screen == "home": screen = "title"; render()
 elif OS.has_feature("android"): get_tree().quit()

func box(fill: Color, border: Color = Color.TRANSPARENT, radius: int = 14, padding: int = 18) -> StyleBoxFlat:
 var style = StyleBoxFlat.new()
 style.bg_color = fill
 style.border_color = border
 style.set_border_width_all(1)
 style.set_corner_radius_all(radius)
 style.content_margin_left = padding
 style.content_margin_right = padding
 style.content_margin_top = padding
 style.content_margin_bottom = padding
 return style

func battle_typography(node: Control, reading: bool = false) -> void:
 if is_instance_valid(modal) or screen != "run" or game.s.get("phase", "") != "battle": return
 node.add_theme_font_override("font", BATTLE_READING_FONT if reading else BATTLE_TITLE_FONT)
 preload("res://Game/Scenes/Battle/Components/BattleTypography.gd").apply(node,node.get_theme_color("font_color"))

func label(text_value: String, size_value: int = 17, color: Color = TEXT) -> Label:
 var node = Label.new()
 node.text = text_value
 node.add_theme_font_size_override("font_size", size_value)
 if size_value >= 22: node.add_theme_font_override("font", DISPLAY_FONT)
 node.add_theme_color_override("font_color", color)
 node.mouse_filter = Control.MOUSE_FILTER_IGNORE
 battle_typography(node, size_value < 22)
 return node

func paragraph(text_value: String, size_value: int = 17, color: Color = MUTED) -> Label:
 var node = label(text_value, size_value, color)
 node.add_theme_font_override("font", READING_FONT)
 battle_typography(node, true)
 node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 return node

func column(gap: int = 12) -> VBoxContainer:
 var node = VBoxContainer.new()
 node.add_theme_constant_override("separation", gap)
 return node

func row(gap: int = 12) -> HBoxContainer:
 var node = HBoxContainer.new()
 node.add_theme_constant_override("separation", gap)
 return node

func panel(fill: Color = PANEL, border: Color = Color("29374d"), padding: int = 20) -> PanelContainer:
 var node = PanelContainer.new()
 node.add_theme_stylebox_override("panel", box(fill, border, 14, padding))
 return node

func button(text_value: String, action: Callable, accent: bool = false) -> Button:
 var node = Button.new()
 node.text = text_value
 node.custom_minimum_size.y = 42
 node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 node.focus_mode = Control.FOCUS_NONE
 if accent:
  node.add_theme_stylebox_override("normal", box(Color("72573a"), GOLD, 10, 10))
  node.add_theme_stylebox_override("hover", box(Color("926d44"), Color("ffdb9c"), 10, 10))
 if action != settings.play_click: node.pressed.connect(settings.play_click)
 node.pressed.connect(action)
 battle_typography(node)
 return node

func spacer(parent: Control) -> void:
 var space = Control.new()
 space.mouse_filter = Control.MOUSE_FILTER_IGNORE
 space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 parent.add_child(space)

func render() -> void:
 if phone: touch.reset()
 var previous_hand: Array = []
 var old_hand = find_child("HandScroll", true, false)
 if is_instance_valid(old_hand): previous_hand = old_hand.snapshot()
 if hand_transition_snapshot != null: previous_hand = hand_transition_snapshot
 hand_transition_snapshot = null
 settings.set_menu_music_enabled(screen in ["title", "home", "routes"])
 modal = null
 for child in get_children():
  if child == home_view_component.background: continue
  if not child is Control: continue
  remove_child(child)
  child.queue_free()
 var background = ColorRect.new()
 background.color = BG
 background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 background.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(background)
 move_child(background, 0)
 home_view_component.update_background(self, screen in ["title", "home"])
 if screen == "title":
  layout = null
  home_view_component.build_title(self)
  return
 if screen == "home":
  layout = null
  home_view_component.build_home(self)
  return
 if screen == "routes":
  layout = null
  build_menu()
  return
 if screen == "map":
  layout = null
  build_map()
  return
 if screen == "run" and game.s.get("phase", "") == "battle":
  layout = null
  build_battle()
  if phone: _fit_phone()
  var battle_hand = find_child("HandScroll", true, false)
  if is_instance_valid(battle_hand): battle_hand.animate_entry(previous_hand)
  return
 layout = AFTER_BATTLE.new()
 add_child(layout)
 layout.setup(self)

func build_menu() -> void:
 mainmenu_view_component.build_menu(self)

func start_new() -> void:
 game.new_run(selected_route, 0, selected_difficulty)
 resuming = false
 screen = "map"
 message = "点击地图关卡查看，再点击进入关卡开始冒险。"
 commit()

func confirm_new_run() -> void:
 NEW_ADVENTURE_DIALOG.show(self)

func build_map() -> void:
 map_view_component.build_map(self)

func build_battle() -> void:
 battle_view_component.build_battle(self)

func enemy_view(index: int) -> Button:
 return enemy_view_component.enemy_view(self, index)

func health_bar(hp: int, maximum: int, tint: Color, width: int = 0) -> Control:
 return ui_view_component.health_bar(self, hp, maximum, tint, width)

func card_view(id: String, action: Callable, hint: String = "", locked: bool = false) -> Button:
 return card_view_component.card_view(self, id, action, hint, locked)

func show_unused_camp_warning() -> bool:
 if game.s.get("phase", "") != "camp": return false
 var offers := PackedStringArray()
 if not game.s.camp_used and game.rest_amount() > 0: offers.append("休息")
 if game.can_forge() and has_upgradeable(): offers.append("升级一张牌")
 if offers.is_empty(): return false
 var body = ADVENTURE_UI.begin(self, "营火机会还未使用", Vector2(780, 418), ADVENTURE_UI.CAMP_ICON)
 modal.name = "UnusedCampDialog"
 var paper = ADVENTURE_UI.paper(self, 22)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var content = column(16)
 paper.add_child(content)
 content.add_child(ADVENTURE_UI.heading(self, "休整之后，再出发。", 27))
 content.add_child(paragraph("你仍可以免费%s。\n也可以保留当前状态，直接进入下一关。" % "或".join(offers), 21, ADVENTURE_UI.WOOD))
 content.add_child(ADVENTURE_UI.note(self, "每关一次免费机会，休息与锻造二选一。", 16))
 var actions = row(18)
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 var back = ADVENTURE_UI.button(self, "返回营火", close_modal, true, Vector2(280, 68))
 back.name = "ReturnToCamp"
 actions.add_child(back)
 var proceed = ADVENTURE_UI.button(self, "直接进入下一关", advance, false, Vector2(280, 68))
 proceed.name = "ContinueWithoutCamp"
 actions.add_child(proceed)
 body.add_child(actions)
 back.grab_focus()
 return true

func has_upgradeable() -> bool:
 for id in game.s.deck:
  if not id.ends_with("+"): return true
 return false

func advance() -> void:
 if game.s.phase != "camp": return
 game.next_stage()
 screen = "map"
 message = "新的关卡已解锁，点击地图上的关卡进入。"
 commit()

func buy_shop_card(index: int) -> void:
 if game.buy_card(index):
  finish_card_acquisition("购买成功")

func take_reward_card(index: int) -> void:
 game.take_card(index)
 finish_card_acquisition("获得新卡")

func finish_card_acquisition(prefix: String) -> void:
 var reserved: bool = game.s.last_acquired_zone == "reserve"
 message = prefix + ("：出战已满 30 张，新卡已放入备用卡库，可拖动换牌。" if reserved else "：已加入出战卡组。")
 commit()
 if reserved: deck_manager.show_screen(self, message)

func show_deck_manager() -> void:
 deck_manager.show_screen(self)

func show_catalog(route_filter: String = "neutral") -> void:
 var body = ADVENTURE_UI.begin(self, "卡牌图鉴", Vector2(1430, 860) if phone else Vector2(1280, 820))
 var paper = ADVENTURE_UI.paper(self, 18)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var content = column(12)
 paper.add_child(content)
 var tabs = row(14)
 for id in ["neutral", "venom", "bastion", "fury"]:
  var tab = ADVENTURE_UI.button(self, ("通用" if id == "neutral" else Data.ROUTES[id].name) + " · %d" % Data.card_count(id), func(): show_catalog(id), id == route_filter, Vector2(265, 100) if phone else Vector2(170, 48))
  tab.name = "CatalogTab_" + id
  tabs.add_child(tab)
 spacer(tabs)
 tabs.add_child(ADVENTURE_UI.badge(self, "共 %d 种卡牌" % Data.CARDS.size()))
 content.add_child(tabs)
 if phone: content.add_child(ADVENTURE_UI.note(self,"轻点查看效果与升级对比，滑动浏览其他卡牌。",27))
 elif route_filter != "neutral": content.add_child(ADVENTURE_UI.note(self, Data.ROUTES[route_filter].tag + "；卡名带 + 为升级版，点击可查看升级效果。", 16))
 else: content.add_child(ADVENTURE_UI.note(self, "所有路线共享的攻击、防御、过牌与补给。点击查看升级效果；图鉴不会直接授予卡牌。", 16))
 content.add_child(ADVENTURE_UI.divider(self))
 var scroll = ScrollContainer.new()
 scroll.name = "CatalogScroll"
 scroll.custom_minimum_size.y = 360 if phone else 470
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 ADVENTURE_UI.scroll_skin(self, scroll)
 var grid = GridContainer.new()
 grid.columns = 4
 grid.add_theme_constant_override("h_separation", 14)
 grid.add_theme_constant_override("v_separation", 14)
 for id in Data.sorted_card_ids(route_filter):
  var view = ADVENTURE_UI.card(self, id, func(): show_catalog_card(id, route_filter), Vector2(306, 390) if phone else Vector2(273, 304))
  view.name = "CatalogCard_" + id
  grid.add_child(view)
 scroll.add_child(grid)
 content.add_child(scroll)
 var footer = row()
 footer.add_child(label("图鉴仅供查阅，不会改变卡组。" if phone else "卡牌图鉴仅供查阅；不改变当前卡组。", 26 if phone else 16, ADVENTURE_UI.PAPER))
 spacer(footer)
 footer.add_child(ADVENTURE_UI.button(self, "返回冒险", close_modal, false, Vector2(318, 96) if phone else Vector2(205, 52)))
 body.add_child(footer)

func show_catalog_card(id: String, route_filter: String) -> void:
 if phone:
  PhoneUI.details(self,id,"",Callable(),show_catalog.bind(route_filter),true)
  return
 var body = ADVENTURE_UI.begin(self, "卡牌详情与升级", Vector2(1000, 650), ADVENTURE_UI.CARD_ICON, func(): show_catalog(route_filter))
 modal.name = "CatalogCardDetails"
 var paper = ADVENTURE_UI.paper(self)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var pair = row(22)
 pair.alignment = BoxContainer.ALIGNMENT_CENTER
 paper.add_child(pair)
 for version in [id, id + "+"]:
  var stack = column(10)
  stack.custom_minimum_size.x = 385
  var caption = ADVENTURE_UI.heading(self, "升级效果" if version.ends_with("+") else "基础效果", 21)
  caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  caption.name = "UpgradeEffectCaption" if version.ends_with("+") else "BaseEffectCaption"
  stack.add_child(caption)
  var view = ADVENTURE_UI.card(self, version, func(): pass, Vector2(385, 332))
  stack.add_child(view)
  pair.add_child(stack)
 var actions = row()
 spacer(actions)
 var illustration = ADVENTURE_UI.button(self, "查看插画", func(): show_card_illustration(id), false, Vector2(230, 60))
 illustration.name = "ViewCardIllustration"
 actions.add_child(illustration)
 body.add_child(actions)

func show_card_illustration(id: String) -> void:
 close_card_illustration()
 var artwork = preload("res://Game/Scripts/CardSystem/CardArtCatalog.gd").illustration(id,true)
 if artwork == null: return
 illustration_overlay = Button.new()
 illustration_overlay.name = "FullscreenCardIllustration"
 illustration_overlay.z_as_relative = false
 illustration_overlay.z_index = 120
 illustration_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 illustration_overlay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 for state in ["normal", "hover", "pressed", "focus"]:
  var background = StyleBoxFlat.new()
  background.bg_color = Color("100e0c")
  illustration_overlay.add_theme_stylebox_override(state, background)
 illustration_overlay.pressed.connect(close_card_illustration)
 add_child(illustration_overlay)
 var view = TextureRect.new()
 view.name = "FullIllustrationArtwork"
 view.texture = artwork
 view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 view.mouse_filter = Control.MOUSE_FILTER_IGNORE
 illustration_overlay.add_child(view)
 view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 illustration_overlay.grab_focus()

func close_card_illustration() -> void:
 if is_instance_valid(illustration_overlay):
  remove_child(illustration_overlay)
  illustration_overlay.queue_free()
 illustration_overlay = null
 if is_instance_valid(modal): modal.grab_focus()

func exit_game() -> void:
 persist()
 for audio in [settings.player, settings.card_motion_player, settings.menu_music_player]:
  if is_instance_valid(audio): audio.stop()
 await get_tree().process_frame
 get_tree().quit()

func retry_current_battle() -> void:
 if busy or not game.retry_battle(): return
 screen = "run"
 message = "已重新开始第 %d 关。" % game.s.stage
 commit()

func play_card(index: int, target: int = -1) -> void:
 if busy or screen != "run" or is_instance_valid(modal): return
 var chosen = game.s.get("target", -1) if target < 0 else target
 if not game.can_play_on(index, chosen): return
 await animate_combat_action("card", index, chosen)

func end_player_turn() -> void:
 if busy or screen != "run" or is_instance_valid(modal) or game.s.phase != "battle": return
 await animate_combat_action("end_turn")

func use_battle_potion() -> void:
 if busy or game.s.phase != "battle" or game.s.potions <= 0 or game.s.hp >= game.s.max_hp: return
 await animate_combat_action("potion")

func animate_combat_action(action: String, index: int = -1, target: int = -1) -> void:
 # Resolve on an isolated copy; live state, RNG, saving and reward screens wait.
 var prepared = Run.new()
 prepared.s = game.s.duplicate(true)
 prepared.rng.state = game.rng.state
 prepared.capture_combat_events = true
 match action:
  "card":
   if target >= 0: prepared.select_target(target)
   if not prepared.play(index): return
  "end_turn": prepared.end_turn()
  "potion":
   if not prepared.use_potion(): return
 busy = true
 var hand = find_child("HandScroll", true, false)
 var previous_hand: Array = hand.snapshot(index if action == "card" else -1) if is_instance_valid(hand) else []
 if is_instance_valid(hand) and hand.dragging >= 0: hand.cancel_drag()
 var input_shield = Control.new()
 input_shield.name = "CombatInputShield"
 input_shield.z_index = 99
 input_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 input_shield.mouse_filter = Control.MOUSE_FILTER_STOP
 input_shield.mouse_default_cursor_shape = Control.CURSOR_WAIT
 add_child(input_shield)
 if action == "card" and is_instance_valid(hand): await hand.fly_out(index)
 await battle_animator.play_events(self, prepared.combat_events)
 game.s = prepared.s
 game.rng.state = prepared.rng.state
 busy = false
 message = "敌方行动结束，轮到你了。" if action == "end_turn" else "已出牌。" if action == "card" else "已使用治疗药水。"
 if game.s.phase != "battle": message = "战斗已结束。"
 hand_transition_snapshot = previous_hand
 commit()
 combat_animation_finished.emit()

func persist() -> void:
 if game.s.is_empty(): return
 var result = game.save_run()
 if result != OK: message = "存档写入失败（错误 %d），请检查本机用户目录权限。" % result

func commit() -> void:
 persist()
 render()

func open_modal_layer() -> Control:
 if phone:
  var controls = find_child("PhoneControls",true,false)
  if controls: controls.clear_choice()
 if is_instance_valid(modal):
  remove_child(modal)
  modal.queue_free()
 modal = Control.new()
 # Selected route artwork has its own Z order; all modal content must cover it.
 modal.z_as_relative = false
 modal.z_index = 100
 modal.focus_mode = Control.FOCUS_ALL
 modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(modal)
 modal.grab_focus()
 return modal

func open_modal(title_value: String, dimensions: Vector2 = Vector2(1030, 700)) -> VBoxContainer:
 open_modal_layer()
 var dim = ColorRect.new()
 dim.color = Color(0.015, 0.025, 0.05, 0.9)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 modal.add_child(dim)
 var center = CenterContainer.new()
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 center.mouse_filter = Control.MOUSE_FILTER_IGNORE
 modal.add_child(center)
 var frame = panel(PANEL, Color("53647b"), 24)
 frame.custom_minimum_size = dimensions
 center.add_child(frame)
 var body = column(16)
 frame.add_child(body)
 var heading = row()
 heading.add_child(label(title_value, 24, GOLD))
 spacer(heading)
 heading.add_child(button("关闭  [Esc]", close_modal))
 body.add_child(heading)
 return body

func close_modal() -> void:
 close_card_illustration()
 if is_instance_valid(modal):
  remove_child(modal)
  modal.queue_free()
 modal = null

func show_deck(mode: String, scroll_position: int = 0) -> void:
 if mode == "view":
  show_deck_manager()
  return
 if mode != "upgrade": return
 var grid = AFTER_BATTLE.forge_picker(self)
 modal.name = "ForgePicker"
 var scroll: ScrollContainer = grid.get_parent()
 for i in range(game.s.deck.size()):
  var id: String = game.s.deck[i]
  var card = ADVENTURE_UI.card(self, id, func(): confirm_deck_change(i, mode, scroll.scroll_vertical), Vector2(273, 286), id.ends_with("+"))
  card.name = "ForgeCard_%d" % i
  grid.add_child(card)
 ADVENTURE_UI.restore_scroll(scroll, scroll_position)

func open_card_grid(title_value: String, icon: Texture2D, guidance: String) -> GridContainer:
 var body = ADVENTURE_UI.begin(self, title_value, Vector2(1280, 820), icon)
 var paper = ADVENTURE_UI.paper(self)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var content = column(14)
 paper.add_child(content)
 if not guidance.is_empty():
  content.add_child(ADVENTURE_UI.note(self, guidance, 26 if phone else 18))
 var scroll = ScrollContainer.new()
 scroll.name = "AdventureCardScroll"
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 ADVENTURE_UI.scroll_skin(self, scroll)
 content.add_child(scroll)
 var grid = GridContainer.new()
 grid.columns = 4
 grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation", 14)
 grid.add_theme_constant_override("v_separation", 14)
 scroll.add_child(grid)
 return grid

func _confirm_upgrade(index: int) -> void:
 if game.upgrade_card(index):
  message = "卡牌已升级。"
  commit()

func confirm_deck_change(index: int, mode: String, scroll_position: int = 0) -> void:
 if mode != "upgrade": return
 var id: String = game.s.deck[index]
 var back_action = show_deck.bind(mode, scroll_position)
 if phone:
  PhoneUI.details(self, id, "确认锻造", _confirm_upgrade.bind(index), back_action, true)
  return
 var content = AFTER_BATTLE.forge_board(self, "锻造确认", 1080, back_action)
 modal.name = "ForgeConfirmation"
 var note = label("确认后消耗本关营火机会，卡牌永久升级", 22, ADVENTURE_UI.WOOD)
 note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 content.add_child(note)
 var cards = row(18)
 cards.alignment = BoxContainer.ALIGNMENT_CENTER
 for version in [id, id + "+"]:
  if version.ends_with("+"):
   var arrow = label("→", 55, ADVENTURE_UI.RED)
   arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
   cards.add_child(arrow)
  var stack = column(10)
  var caption = ADVENTURE_UI.heading(self, "锻造后" if version.ends_with("+") else "当前卡牌", 21)
  caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  stack.add_child(caption)
  stack.add_child(ADVENTURE_UI.card(self, version, func(): pass, Vector2(362, 420)))
  cards.add_child(stack)
 content.add_child(cards)
 var actions = row(18)
 actions.alignment = BoxContainer.ALIGNMENT_CENTER
 var cancel = ADVENTURE_UI.button(self, "返回选卡", back_action, false, Vector2(280, 68))
 cancel.name = "CancelForge"
 actions.add_child(cancel)
 var confirm = ADVENTURE_UI.button(self, "确认锻造", _confirm_upgrade.bind(index), true, Vector2(280, 68))
 confirm.name = "ConfirmForge"
 actions.add_child(confirm)
 content.add_child(actions)
 cancel.grab_focus()

func show_card_info(id: String, back_action: Callable = Callable()) -> void:
 if phone:
  PhoneUI.details(self,id,"",Callable(),back_action)
  return
 var c = Data.card(id)
 var content = ADVENTURE_UI.begin(self, c.name, Vector2(880, 720), ADVENTURE_UI.CARD_ICON, back_action)
 modal.name = "CardInfoDialog"
 var paper = ADVENTURE_UI.paper(self)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 content.add_child(paper)
 var details = row(22)
 paper.add_child(details)
 var face = card_view(id, func(): pass)
 face.custom_minimum_size = Vector2(296, 480)
 details.add_child(face)
 var copy = column(14)
 copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 details.add_child(copy)
 copy.add_child(ADVENTURE_UI.heading(self, c.name, 27))
 copy.add_child(ADVENTURE_UI.note(self, "费用：%s 能量  ·  %s" % [Data.cost_text(c), c.kind], 18))
 var scroll = ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 ADVENTURE_UI.scroll_skin(self, scroll)
 copy.add_child(scroll)
 scroll.add_child(paragraph(Data.describe(c), 20, ADVENTURE_UI.WOOD))

func show_pile(title_value: String, pile: Array, scroll_position: int = 0) -> void:
 var title = "%s · %d 张" % [title_value.get_slice(" · ", 0), pile.size()]
 var grid = PhoneUI.pile_grid(self, title_value.get_slice(" · ", 0)) if phone else open_card_grid(title, ADVENTURE_UI.CARD_ICON, "点击卡牌可查看详情。" if not pile.is_empty() else "")
 modal.name = "PileDialog"
 var scroll: ScrollContainer = grid.get_parent()
 if pile.is_empty():
  grid.columns = 1
  grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
  var empty = label("这里还没有卡牌。", 30 if phone else 20, ADVENTURE_UI.MUTED_INK)
  empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
  empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  grid.add_child(empty)
  return
 var sorted = pile.duplicate()
 sorted.sort()
 for i in range(sorted.size()):
  var id: String = sorted[i]
  var card = ADVENTURE_UI.card(self, id, func():
   show_card_info(id, show_pile.bind(title_value, pile, scroll.scroll_vertical)), Vector2(208 if phone else 273, 304))
  card.name = "PileCard_%d" % i
  grid.add_child(card)
 ADVENTURE_UI.restore_scroll(scroll, scroll_position)

func show_relics() -> void:
 var body = ADVENTURE_UI.begin(self, "本局遗物", Vector2(1160, 754) if phone else Vector2(820, 510), RELIC_EMBLEM)
 modal.name = "RelicDialog"
 var paper = ADVENTURE_UI.paper(self)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var scroll = ScrollContainer.new()
 scroll.name = "RelicScroll"
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 ADVENTURE_UI.scroll_skin(self, scroll)
 paper.add_child(scroll)
 var relics = column(10)
 relics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(relics)
 for id in game.s.relics:
  var relic: Dictionary = Data.RELICS.get(id, {})
  if relic.is_empty(): continue
  var item = ADVENTURE_UI.inset(self)
  item.name = "Relic_" + id
  relics.add_child(item)
  var line = row(15)
  item.add_child(line)
  var icon = TextureRect.new()
  icon.name = "RelicIcon"
  icon.texture = RELIC_ICONS.get(id, RELIC_EMBLEM)
  icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  icon.custom_minimum_size = Vector2(64, 64)
  icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
  line.add_child(icon)
  var copy = column(4)
  copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  line.add_child(copy)
  copy.add_child(ADVENTURE_UI.heading(self, relic.name, 33 if phone else 24))
  copy.add_child(paragraph(relic.desc, 30 if phone else 18, ADVENTURE_UI.WOOD))
 if relics.get_child_count() == 0:
  relics.add_child(ADVENTURE_UI.note(self, "本局还没有获得遗物。", 19))

func show_stage(stage: int) -> void:
 var content = open_modal("第 %d 关 · %s" % [stage, Data.STAGE_NAMES[stage - 1]], Vector2(650, 400))
 var chapter_index = int((stage - 1) / 3)
 content.add_child(label("第 %d 章 / %s" % [chapter_index + 1, Data.CHAPTERS[chapter_index]], 22, GREEN))
 var encounters: Array[String] = []
 for e in game.encounter_for(stage): encounters.append("%s · %d 生命" % [e.name, e.hp])
 content.add_child(label("当前冒险：" + game.difficulty_info().name + "难度", 17, GOLD))
 content.add_child(paragraph("\n".join(encounters), 20, TEXT))
 var reward = Data.REWARD
 content.add_child(paragraph("Boss 关：%d 金币、恢复 %d 生命、升级卡三选一和遗物三选一。第 12 关直接结算通关。" % [reward.boss_gold, reward.boss_heal] if game.is_boss_stage(stage) else "普通关：%d 金币、卡牌三选一，随后进入营火与商店。" % reward.normal_gold, 17))

func show_help() -> void:
 var content = ADVENTURE_UI.begin(self, "玩法与状态说明", Vector2(1430, 852) if phone else Vector2(1220, 800), ADVENTURE_UI.BOOK_ICON)
 var text_value = "【新增效果】\n厚积薄发：消耗全部当前能量，下回合额外获得等量能量；升级后本回合使用后额外获得1点能量。冰冻：跳过下一次敌方行动（毒照常结算，行动顺序不前进）。蛋壳结界：抵挡一次正伤害，连续攻击只挡一段，可叠加次数，跨回合保留；升级后反弹所挡伤害的50%。碎甲重击：移除护甲并造成等量伤害，不受力量或易伤加成。\n\n【冒险流程】\n从主界面选择新冒险或继续冒险，确认路线后进入关卡地图。继续冒险锁定存档路线和难度。四大场景共 12 关依次推进，每两场普通战斗后挑战 Boss（第 3 / 6 / 9 / 12 关）。生命跨关保留，护甲和战斗状态重置；每关结束可补给。\n\n【战斗】\n每回合通常有 3 能量。首回合抽5张，之后每回合抽2张，手牌上限10张。悬停手牌可放大查看；将单体牌拖到合法敌人，无目标牌拖入战场区域，松开出牌。非法落点自动回弹。未用的能量不保留，剩余手牌保留；满手牌时停止抽牌，未抽的牌留在牌库；抽牌堆耗尽时洗入弃牌堆。\n\n【护甲与伤害】\n护甲抵挡普通伤害，在你下回合开始时清空；「固守不移」本场每回合保留剩余护甲至上限，多张取最高上限。力量增加每段攻击伤害。毒素无视护甲，在该敌人行动前造成等于层数的伤害，再减少 1 层。\n\n【其他状态】\n虚弱：攻击伤害降低 30%。易伤：受到的普通伤害增加 30%。两者基础持续1回合，升级持续2回合；敌方阶段结束减少1回合，重复施加取较长剩余时间。反伤：每次受到攻击时反击，即使伤害被护甲完全抵挡。\n\n【成长与存档】\n能力牌与紧急救护使用后本场移出，下场恢复；其他已打出的牌进入弃牌堆，可再次抽到。每关通关后的营火均可免费休息或锻造升级一张牌，二选一。普通通关奖励与商店只提供基础卡，Boss 通关后的选牌奖励提供升级版。每次操作自动保存，退出窗口后可继续。开始新冒险会替换旧存档。"
 text_value += "\n\n【治疗与延迟效果】\n卸劲调息、紧急救护、全能身手可直接恢复生命；汲取生机仅恢复上一轮敌方攻击造成的未恢复伤势。荆棘护甲反伤仅持续至下个玩家回合开始，其他反伤能力持续整场。厚积薄发、毒素回收提供下回合额外能量；毒性催化翻倍最多新增12层，升级18层。"
 text_value += "\n\n【路线核心】\n蚀毒：叠毒侵蚀，或用毒素引爆消耗全部毒层，按倍率造成无视护甲的伤害（不受力量、易伤影响）。淬毒使每张攻击牌结算后向命中且存活的敌人施加等量毒素，多段只触发一次。毒素回收需要目标至少 4 层毒。\n铁壁：护甲转单体或全体伤害；也能叠反伤，使用飞刺齐发主动输出，保留反伤继续反击。\n狂刃：力量强化每段攻击。以战养战使下一回合所有对敌伤害附带75%吸血，按实际扣除的敌方生命逐段向下取整治疗；持续至再下一回合开始，包含毒素和反伤。振奋战吼立即增加6（升级9）临时力量，本玩家回合结束时移除；背水之力按出牌时的失血量，在下回合增加15%（升级20%）的临时力量。逆境觉醒生效后，生命严格低于35%（升级50%）时，每段对敌伤害有50%（升级60%）几率翻倍；治疗使生命回到门槛以上后立即停止暴击。乱刃连斩每段重新随机选择存活敌人。盯紧破绽使攻击牌对目标的暴击率增加20（升级30）个百分点，持续两回合，与逆境觉醒相加，上限100%。这些状态下场清空。\n\n【卡组管理】\n出战卡组 15–30 张，备用卡库不参与抽牌。战斗外打开右上角设置菜单中的卡组，可把卡牌拖到另一侧，或点击后选择移入。出战满 30 张时，新获得的卡自动进入备用卡库并打开管理界面；先拖出旧卡，再拖入新卡。点击「整理」可按通用在前、专职天赋在后排序；各组按基础能量升序，X费最后，同名基础版与升级版相邻。换牌免费，卡牌不会被删除。图鉴可查看全部 " + str(Data.CARDS.size()) + " 种牌和升级版。"
 text_value += "\n\n【新卡结算】\n震慑心神：单体眩晕，跳过下一次敌方行动，毒素照常结算；与冰冻不叠加跳过次数。灵感迸发：从牌堆预取3张（升级4张），依次免费使用；不足时洗入弃牌堆，预取不占手牌位置，其他抽牌仍有上限；X牌按当前能量结算且不扣能量，目标不满足毒素条件时该牌进入弃牌堆。发条炸弹：2费能力牌，下一玩家回合结束、敌人行动前对锁定目标造成21（升级28）伤害；目标死亡转向存活敌人。卸甲重击消耗全部护甲造成2倍（升级2.5倍）攻击伤害；荆棘穿刺使用反伤增加攻击伤害。毒性发作立即触发一次毒伤，基础减1层、升级不减；趁毒追击按毒层提高普通攻击伤害。"
 text_value = "【难度】\n轻松：显示下次攻击的单段伤害、连击次数和总伤害，也预告防御与蓄力。预告计入敌人的力量和虚弱，实际生命损失还会受到你的护甲影响。\n标准：隐藏所有行动预告，保留基础数值。\n勇者：隐藏预告；敌人生命 +35%，攻击、防御、蓄力 +25%，向上取整。行动模式和连击次数不变。\n轻松、标准、勇者战败后均可重新开始本小关。传奇沿用勇者数值，但战败不能重试，只能从头开始。\n难度在新冒险开始前选择，本局固定；旧版存档按轻松难度继续，已发生的行动仍显示在战斗记录中。\n\n" + text_value
 if phone:
  text_value = text_value.replace("悬停手牌可放大查看；将单体牌拖到合法敌人，无目标牌拖入战场区域，松开出牌。","手牌在同一页呈扇形排开。轻点或横滑选牌，再点敌人或「打出」。也可以直接拖到敌人或战场。").replace("退出窗口后","返回主界面后").replace("可把卡牌拖到另一侧，或点击后选择移入","点卡名后选择移入").replace("先拖出旧卡，再拖入新卡","先移出旧卡，再加入新卡")
 ADVENTURE_UI.help_layout(self, content, text_value)

func _input(event: InputEvent) -> void:
 if phone and touch and touch.gesture(event):
  get_viewport().set_input_as_handled()
  return
 if screen != "title": return
 var start_pressed = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventJoypadButton and event.pressed)
 if not start_pressed: return
 # Consume the opening action so it cannot also activate a newly revealed menu.
 get_viewport().set_input_as_handled()
 screen = "home"
 render()

func _unhandled_key_input(event: InputEvent) -> void:
 if phone and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
  phone_back()
  get_viewport().set_input_as_handled()
  return
 if busy:
  get_viewport().set_input_as_handled()
  return
 if not event is InputEventKey or not event.pressed or event.echo: return
 if is_instance_valid(illustration_overlay):
  if event.keycode == KEY_ESCAPE: close_card_illustration()
  get_viewport().set_input_as_handled()
  return
 if is_instance_valid(modal):
  if event.keycode == KEY_ESCAPE:
   if modal.has_meta("back_action"): modal.get_meta("back_action").call()
   else: close_modal()
   get_viewport().set_input_as_handled()
  return
 if event.keycode == KEY_ESCAPE:
  if screen in ["map", "run"]: show_game_menu()
  elif screen == "routes": return_home()
  else: show_settings()
  get_viewport().set_input_as_handled()
  return
 if screen != "run" or game.s.is_empty() or game.s.phase != "battle": return
 if event.keycode == KEY_SPACE:
  end_player_turn()
  get_viewport().set_input_as_handled()
 elif event.keycode >= KEY_1 and event.keycode <= KEY_9 or event.keycode == KEY_0:
  play_card(9 if event.keycode == KEY_0 else event.keycode - KEY_1)
  get_viewport().set_input_as_handled()
 elif event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
  var targets = game.living()
  if targets.is_empty(): return
  var index = targets.find(game.s.target)
  index = posmod(index + (1 if event.keycode == KEY_RIGHT else -1), targets.size())
  game.select_target(targets[index])
  commit()
  get_viewport().set_input_as_handled()

func open_new_routes() -> void:
 resuming = false
 screen = "routes"
 message = "选择起始路线和本局难度。"
 render()

func open_continue_routes() -> void:
 if not game.load_run():
  message = "存档无法读取。"
  render()
  var body = ADVENTURE_UI.begin(self, "无法继续游戏", Vector2(680, 330), ADVENTURE_UI.BOOK_ICON)
  modal.name = "ContinueFailedDialog"
  var paper = ADVENTURE_UI.paper(self, 22)
  paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
  body.add_child(paper)
  var explanation = paragraph("存档无法读取。你可以返回主菜单，或开始新的冒险。", 21, ADVENTURE_UI.WOOD)
  explanation.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  paper.add_child(explanation)
  var actions = row(18)
  actions.alignment = BoxContainer.ALIGNMENT_CENTER
  body.add_child(actions)
  var back = ADVENTURE_UI.button(self, "返回主菜单", close_modal, false, Vector2(244, 60))
  back.name = "ReturnFromContinueFailure"
  actions.add_child(back)
  var start = ADVENTURE_UI.button(self, "开始新冒险", open_new_routes, true, Vector2(244, 60))
  start.name = "StartNewAdventure"
  actions.add_child(start)
  back.grab_focus()
  return
 resuming = true
 selected_route = game.s.route
 selected_difficulty = game.s.difficulty
 screen = "routes"
 message = "已读取存档；确认原路线后前往关卡地图。"
 render()

func confirm_route() -> void:
 if resuming:
  screen = "map"
  resuming = false
  message = "进度与卡组已保留，选择当前关卡并点击进入继续冒险。"
  render()
 elif SaveSystem.has_save():
  confirm_new_run()
 else: start_new()

func open_map() -> void:
 if game.s.is_empty(): return
 screen = "map"
 message = "点击关卡查看，选择当前关卡并点击进入；后续关卡在战后补给结束时解锁。"
 render()

func enter_map_stage(stage: int) -> void:
 if screen != "map" or stage != int(game.s.stage): return
 screen = "run"
 message = "悬停查看手牌，拖到敌人或战场出牌；右键 / Esc 取消。" if game.s.phase == "battle" else "继续完成当前关卡的结算与补给。"
 render()

func return_home() -> void:
 if screen in ["map", "run"]: persist()
 screen = "home"
 resuming = false
 message = ""
 render()

func show_settings() -> void:
 if phone: PhoneUI.settings(self)
 else: settings_view_component.show_settings(self)

func show_game_menu() -> void:
 if phone: PhoneUI.menu(self)
 else: settings_view_component.show_game_menu(self)

func manual_save() -> void:
 var result = game.save_run()
 close_modal()
 message = "冒险进度已保存。" if result == OK else "存档写入失败（错误 %d）。" % result
 render()

func make_portrait(full_body: bool = false) -> TextureRect:
 var atlas = AtlasTexture.new()
 atlas.atlas = preload("res://Game/Assets/Characters/主角四视图.png")
 atlas.region = Rect2(620, 40, 350, 840) if full_body else Rect2(75, 145, 470, 530)
 var portrait = TextureRect.new()
 portrait.texture = atlas
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return portrait
