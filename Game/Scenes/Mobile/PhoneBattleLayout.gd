extends RefCounted
## 手机版木托布局。沿用战斗场景绑定的按钮、血条和资源数值。
const Art = preload("res://Game/Scenes/UI/AfterBattle.gd")
const Typography = preload("res://Game/Scenes/Battle/Components/BattleTypography.gd")
const CREAM = preload("res://Game/Assets/UI/BattleHD/cream_plate.png")
const TITLE = preload("res://Game/Assets/Fonts/战斗界面标题粗体.tres")
const DARK = Color("51250eff")
var board: Control
var ui: Control

func _init(canvas: Control):
 board = canvas
 ui = board.get_parent().host

func place(node: Control, area: Rect2) -> void:
 node.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
 node.position = area.position
 node.size = area.size

func caption(label: Label, area: Rect2, points: int, color: Color = Art.IVORY) -> void:
 label.add_theme_font_override("font", TITLE)
 while points > 18 and TITLE.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > area.size.x:
  points -= 1
 label.add_theme_font_size_override("font_size", points)
 label.add_theme_color_override("font_color", color)
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 Typography.apply(label, color)
 place(label, area)

func panel(parent: Control, area: Rect2, fill: Color = DARK, rim: Color = Color("bc7436"), radius: int = 28) -> Panel:
 var box = Panel.new()
 box.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var style = ui.box(fill, rim, radius, 0)
 style.set_border_width_all(2)
 style.shadow_size = 4
 style.shadow_color = Color("2a0d0077")
 style.shadow_offset = Vector2(0, 2)
 box.add_theme_stylebox_override("panel", style)
 Art.place(parent, box, area)
 parent.move_child(box, 0)
 return box

func flat_button(parent: Control, key: String, area: Rect2, callback: Callable) -> Button:
 var button = Button.new()
 button.name = key
 button.focus_mode = Control.FOCUS_NONE
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 for state in ["normal","hover","pressed","disabled","focus"]:
  button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
 Art.place(parent, button, area)
 board.get_parent().bind_button(button, callback)
 return button

func header(log_book: Callable) -> void:
 # 只取旧顶栏左端的木纹，避开图上原有的图标、金币和文字底板。
 var wood = board.get_node("TopStatusArtwork")
 var strip = AtlasTexture.new()
 strip.atlas = wood.texture
 strip.region = Rect2(0, 0, 915, strip.atlas.get_height())
 wood.texture = strip
 wood.material = null
 wood.stretch_mode = TextureRect.STRETCH_SCALE
 place(wood, Rect2(0, -10, 1600, 99))
 var stage = board.get_node("StageDetails")
 stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 stage.get_node("StagePlate").hide()
 place(stage, Rect2(20, 0, 268, 76))
 place(stage.get_node("StageIcon"), Rect2(3, 15, 44, 46))
 caption(stage.get_node("StageCaption"), Rect2(53, 0, 207, 76), 33)
 var divider = ColorRect.new()
 divider.color = Color("ffca75a0")
 divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
 Art.place(board, divider, Rect2(301, 19, 2, 38))
 var difficulty = board.get_node("DifficultyDetails")
 difficulty.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 place(difficulty, Rect2(320, 0, 153, 76))
 for visual in difficulty.get_children():
  if not visual.has_node("DifficultyIcon"): continue
  visual.get_node("DifficultyPlate").hide()
  place(visual.get_node("DifficultyIcon"), Rect2(2, 15, 46, 46))
 var colors = {"easy":"ddff98","normal":"fff0c7","hard":"ffbd91","legendary":"ffe577"}
 caption(difficulty.get_node("DifficultyCaption"), Rect2(56, 0, 70, 76), 30, Color(colors.get(ui.game.s.get("difficulty","easy"),"fff0c7")))
 var route = board.get_node("RouteDetails")
 route.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 route.get_node("RoutePlate").hide()
 place(route, Rect2(479, 0, 152, 76))
 place(route.get_node("RouteIcon"), Rect2(0, 12, 52, 52))
 caption(route.get_node("RouteCaption"), Rect2(56, 0, 70, 76), 30, Color("ffe6a0"))
 var turn = board.get_node("RoundPanel")
 place(turn, Rect2(672, 0, 256, 78))
 var paper = Art.picture(turn, CREAM, Rect2(0, -2, 256, 85), "RoundPaper")
 turn.move_child(paper, 0)
 place(turn.get_node("RoundGroup"), Rect2(10, 0, 236, 73))
 var relic = board.get_node("BattleRelicFrame")
 place(relic, Rect2(955, 0, 179, 84))
 relic.get_node("RelicCollectionPlate").hide()
 panel(relic, Rect2(0, 9, 179, 58))
 place(relic.get_node("RelicCollectionIcon"), Rect2(11, 13, 50, 50))
 caption(relic.get_node("RelicCollectionCaption"), Rect2(65, 0, 62, 76), 29)
 caption(relic.get_node("RelicCount"), Rect2(128, 0, 40, 76), 29)
 var gold = board.get_node("GoldPanel")
 place(gold, Rect2(1144, 0, 139, 76))
 panel(gold, Rect2(0, 9, 139, 58))
 Art.symbol(gold, "coin", Rect2(8, 15, 46, 46))
 caption(gold.get_node("GoldCaption"), Rect2(53, 0, 76, 76), 30)
 var log_button = flat_button(board, "PhoneLog", Rect2(1293, 0, 192, 88), log_book)
 panel(log_button, Rect2(0, 9, 192, 58))
 Art.symbol(log_button, "scroll", Rect2(12, 16, 43, 43))
 Art.text_box(log_button, "战斗记录", Rect2(58, 0, 119, 76), 27, Art.IVORY, true)
 var settings = board.get_node("SettingsButton")
 place(settings, Rect2(1493, 0, 107, 98))
 Art.picture(settings, Art.SETTINGS, Rect2(13, 0, 82, 82), "PhoneGear", true)

func actions() -> void:
 var actions_node = board.get_node("BattleActions")
 var entries = [["DrawPile","抽牌堆","draw"], ["DiscardPile","弃牌堆","discard"], ["ExhaustPile","本场移除","exile"]]
 for i in range(entries.size()):
  var entry = entries[i]
  var button = actions_node.get_node(entry[0])
  place(button, Rect2(13, 20 + i * 78, 248, 78))
  var plate = button.get_node("CombinedPileButton")
  plate.texture = CREAM
  plate.stretch_mode = TextureRect.STRETCH_SCALE
  place(plate, Rect2(0, 0, 248, 84))
  Art.symbol(button, entry[2], Rect2(18, 13, 50, 50))
  Art.text_box(button, entry[1], Rect2(69, 0, 111, 76), 26 if i == 2 else 30, Art.INK)
  var badge = panel(button, Rect2(184, 16, 48, 44), DARK, Color("bb6e21"), 22)
  button.move_child(badge, plate.get_index())
  caption(button.get_node("PileCount"), Rect2(186, 10, 44, 56), 30)
 var end = actions_node.get_node("EndTurn")
 place(end, Rect2(10, 256, 252, 131))
 end.artwork.stretch_mode = TextureRect.STRETCH_SCALE
 place(end.artwork, Rect2(0,0,252,131))
 place(end.caption, Rect2(14, 10, 224, 101))
 end.caption_position = end.caption.position

func hero() -> void:
 place(board.get_node("BattleSceneBackground"), Rect2(0,-54,1600,630))
 place(board.get_node("Battlefield"), Rect2(12,87,1576,399))
 place(board.get_node("HeroPortrait"), Rect2(342,104,192,389))
 var player = board.get_node("HeroPanel")
 var health = player.get_node("HeroHealth")
 place(health, Rect2(22,34,279,68))
 caption(health.get_node("HealthCaption"), Rect2(31,0,243,68), 34)
 player.get_node("ArmorBadge").hide()
 for i in range(6): player.get_node("HeroStatus%d" % i).hide()
 var details = flat_button(player, "PlayerDetails", Rect2(17,107,289,73), board.get_parent().show_character_status)
 var extras = board.get_parent().compact_statuses(ui.game.s)
 details.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var chips = [["shield", "护甲 %d" % ui.game.s.block]]
 var long_status = extras.size() == 1 and extras[0].title.length() > 2
 if not extras.is_empty():
  var first = extras[0]
  var brief = "%s %d" % [first.title, first.value]
  if extras.size() > 1: brief = "%d  +%d" % [first.value, extras.size() - 1]
  if long_status:
   # 长状态需要保留生效时间，护甲改用盾牌和数字给文字让位。
   chips = [["shield", str(ui.game.s.block)], ["", brief]]
  else:
   chips.append([first.icon, brief])
 for i in range(chips.size()):
  var x = 5 + i * 144 if chips.size() > 1 else 62
  var width = 135 if chips.size() > 1 else 165
  if long_status:
   x = 5 if i == 0 else 112
   width = 98 if i == 0 else 172
  panel(details, Rect2(x, 10, width, 53))
  var inset = 5
  if not chips[i][0].is_empty():
   Art.symbol(details, chips[i][0], Rect2(x + 7, 17, 39, 39))
   inset = 46
  var label = Art.text_box(details, chips[i][1], Rect2(), 25)
  caption(label, Rect2(x + inset, 10, width - inset - 6, 53), 25)
 place(player.get_node("HeroEnergy"), Rect2(13,182,155,155))
 var potion = player.get_node("BattlePotion")
 potion.custom_minimum_size = Vector2(124,106)
 place(potion, Rect2(177,205,124,106))
 potion.get_node("PotionBackplate").hide()
 panel(potion, Rect2(0,0,124,106),Color("693415"),Color("ffc35d"),24)
 place(potion.get_node("PotionIcon"), Rect2(17,6,50,57))
 caption(potion.get_node("Quantity"), Rect2(67,6,47,57), 28)
 caption(potion.get_node("HealCaption"), Rect2(4,60,116,39), 24)
 place(potion.get_node("UsePotion"), Rect2(0,0,124,106))

func enemy_panel(enemy: Button, index: int) -> void:
 var count = ui.game.s.enemies.size()
 var center = 1050.0
 if count == 2: center = 850 + index * 400
 if count >= 3: center = lerpf(690, 1345, float(index) / (count - 1))
 place(enemy, Rect2(center - 120, 163, 240, 302))
 enemy.get_node("IntentBubble").position.y = -69
 enemy.get_node("SelectedTargetRing").position.y = 166
 enemy.get_node("EnemyNamePlate").hide()
 var active = enemy.get_node("SelectedTargetRing").visible
 var name_area = Rect2(17,215,206,45)
 var badge = panel(enemy, name_area, Color("ffca61") if active else DARK, Color("ffce73") if active else Color("c18743"), 16)
 var label = enemy.get_node("EnemyName")
 enemy.move_child(badge, label.get_index()-1)
 caption(label, name_area, 27, Art.INK if active else Art.IVORY)
 var health = enemy.get_node("EnemyHealth%d" % index)
 place(health, Rect2(-4,251,248,52))
 caption(health.get_node("HealthCaption"), Rect2(0,0,248,52), 29)
