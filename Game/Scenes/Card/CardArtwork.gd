extends Control
## 手机和桌面使用各自的设计尺寸。插画、外框和实时文本一起等比缩放。
const Art = preload("res://Game/Scripts/CardSystem/CardArtCatalog.gd")
const Data = preload("res://Game/Scripts/CardSystem/CardCatalog.gd")
const BODY_FONT = preload("res://Game/Assets/Fonts/MiSans-Regular.ttf")
const TITLE_FONT = preload("res://Game/Assets/Fonts/方圆体-标题.tres")
const PHONE_FONT = preload("res://Game/Assets/Fonts/战斗界面标题粗体.tres")
const PHONE_BOLD = preload("res://Game/Assets/Fonts/地图血量粗体.tres")
const Effects = preload("res://Game/Scenes/Card/MobileCardEffects.gd")
const PHONE_FRAME = preload("res://Game/Assets/Cards/MobileUI/phone_frame.png")
const PHONE_TRIM = preload("res://Game/Assets/Cards/MobileUI/phone_trim.png")
const PHONE_SIZE = Vector2(190, 286)
const BAND_INDEX = {"neutral":0, "fury":1, "bastion":2, "venom":3}
const PHONE_INK = Color("482b16")
const INK = Color("412a20")
var mobile_rows: Array[Dictionary] = []
var mobile_kind: String
var fan_summary: Control
var design: Control
var description: Label

func setup(id: String, hint: String, locked: bool, phone: bool = false, large_text: bool = false) -> void:
 name = "CardArtwork"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var c = Data.card(id)
 design = Control.new()
 design.name = "CardDesign"
 design.size = PHONE_SIZE if phone else Vector2(1024, 1536)
 design.mouse_filter = Control.MOUSE_FILTER_IGNORE
 design.modulate = Color(0.73, 0.73, 0.73, 0.8) if locked else Color.WHITE
 add_child(design)
 var art = TextureRect.new()
 art.name = "CardIllustration"
 art.texture = Art.illustration(id)
 art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.position = Vector2(12, 12) if phone else Vector2(114, 340)
 art.size = Vector2(166, 129) if phone else Vector2(796, 454)
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var mask = ShaderMaterial.new()
 mask.shader = preload("res://Game/Scenes/Card/CardArtWindow.gdshader")
 if phone: mask.set_shader_parameter("phone_window", true)
 art.material = mask
 design.add_child(art)
 var shell = TextureRect.new()
 shell.name = "CardShell"
 shell.texture = PHONE_FRAME if phone else Art.shell(id)
 if phone: shell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 shell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 shell.size = design.size
 shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
 design.add_child(shell)
 resized.connect(fit)
 fit()
 if phone:
  mobile_face(c, hint, large_text)
  return
 var cost = text("CardCost", Data.cost_text(c), Rect2(120, 121, 166, 164), 132, Color("fff5dc"), TITLE_FONT)
 cost.add_theme_color_override("font_outline_color", Color("16506a"))
 cost.add_theme_constant_override("outline_size", 13)
 text("CardTitle", c.name, Rect2(348, 135, 390, 125), 75 if c.upgraded else 83, Color("9e3528") if c.upgraded else INK, TITLE_FONT)
 var metadata = c.kind + " · " + ("通用" if c.route == "neutral" else Data.ROUTES[c.route].name)
 text("CardKind", metadata, Rect2(150, 849, 724, 66), 50, Color("866345"))
 description = text("CardDescription", Data.describe(c, true), Rect2(153, 930, 718, 349), 72, INK)
 description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 description.add_theme_constant_override("line_spacing", 0)
 var font_size = 72
 var paragraph = TextParagraph.new()
 paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
 while font_size >= 38:
  paragraph.clear()
  paragraph.width = 718
  paragraph.add_string(description.text, BODY_FONT, font_size)
  if paragraph.get_size().y <= 349: break
  font_size -= 2
 description.add_theme_font_size_override("font_size", font_size)
 var footer = hint
 if footer.is_empty(): footer = "已升级" if c.upgraded else ("随机敌人" if c.has("random_damage") else ("单体目标" if c.get("target", false) else "自身 / 全体"))
 text("CardHint", footer, Rect2(180, 1370, 664, 80), 54, Color("ffedc8"), TITLE_FONT)

func text(node_name: String, value: String, bounds: Rect2, font_size: int, color: Color, font: Font = BODY_FONT) -> Label:
 var label = Label.new()
 label.name = node_name
 label.text = value
 label.position = bounds.position
 label.size = bounds.size
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.add_theme_font_override("font", font)
 label.add_theme_font_size_override("font_size", font_size)
 label.add_theme_color_override("font_color", color)
 design.add_child(label)
 return label

# 图集以三倍分辨率保存。前四行是路线铭牌，末两行是单效果和双效果的分隔花纹。
func phone_trim(key:String, y:int, source_y:int, height:int) -> void:
 var part = AtlasTexture.new()
 part.atlas = PHONE_TRIM
 part.region = Rect2(0, source_y * 3, PHONE_SIZE.x * 3, height * 3)
 part.filter_clip = true
 var item = TextureRect.new()
 item.name = key
 item.texture = part
 item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 item.mouse_filter = Control.MOUSE_FILTER_IGNORE
 item.position = Vector2(0, y)
 item.size = Vector2(PHONE_SIZE.x, height)
 design.add_child(item)

func mobile_face(c:Dictionary, hint:String, large_text:bool) -> void:
 mobile_kind = c.kind
 design.oversampling_with_scale = Control.OVERSAMPLING_WITH_SCALE_ENABLED
 phone_trim("CardBand", 102, BAND_INDEX.get(c.route, 0) * 60, 60)
 var cost = text("CardCost", Data.cost_text(c), Rect2(11, 9, 36, 40), 30, Color("632d0c"), PHONE_BOLD)
 cost.add_theme_color_override("font_shadow_color", Color("fff7d9"))
 cost.add_theme_constant_override("shadow_offset_y", 1)
 var title = text("CardTitle", c.name.trim_suffix("+"), Rect2(26, 111, 138, 42), 26, Color("fff4ce"), PHONE_BOLD)
 title.add_theme_color_override("font_shadow_color", Color("481403"))
 title.add_theme_constant_override("shadow_offset_x", 0)
 title.add_theme_constant_override("shadow_offset_y", 2)
 if c.upgraded:
  var plus = text("CardUpgrade", "+", Rect2(140, 111, 23, 42), 25, Color("ffdf69"), PHONE_FONT)
  plus.add_theme_color_override("font_shadow_color", Color("481403"))
 mobile_rows = Effects.rows(c)
 if mobile_rows.size() == 1:
  phone_trim("CardOrnament", 245, 240, 20)
 else:
  phone_trim("CardDivider", 204, 260, 20)
 if hint == "已购买" or mobile_rows.size() > 2:
  var badge = hint if hint == "已购买" else "另有 %d 项" % (mobile_rows.size() - 2)
  var tag = text("CardHint", badge, Rect2(93, 21, 76, 27), 16, Color("fff4cd"), PHONE_FONT)
  var background = StyleBoxFlat.new()
  background.bg_color = Color("422311ed")
  background.border_color = Color("f5c064")
  background.set_border_width_all(1)
  background.set_corner_radius_all(10)
  tag.add_theme_stylebox_override("normal", background)
 for i in mini(2, mobile_rows.size()):
  create_effect(mobile_rows[i], i)
 set_mobile_text(large_text)

# 重叠时在露出的纸面显示整张牌的名字，展开时仍用完整的 A2 牌面。
func set_fan_summary(width: float) -> void:
 var folded = width > 0
 if not fan_summary:
  if not folded: return
  create_fan_summary()
 if folded:
  var w = maxf(40, width - 19)
  var points = mini(29, floori(w * 0.5))
  place_label(fan_summary.get_node("FanKind"), Rect2(13,111,w,42), mini(24,points))
  place_label(fan_summary.get_node("FanTitle"), Rect2(13,166,w,97), points)
 if fan_summary.visible == folded: return
 for child in design.get_children():
  if child.name in [&"CardIllustration",&"CardShell",&"CardBand",&"CardCost",&"FanSummary"]: continue
  child.visible = not folded
 fan_summary.visible = folded

func create_fan_summary() -> void:
 fan_summary = Control.new()
 fan_summary.name = "FanSummary"
 fan_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
 fan_summary.hide()
 design.add_child(fan_summary)
 # 从同色铭牌取一段纯色区域，避免左侧菱形压住牌型。
 var clean_band = AtlasTexture.new()
 clean_band.atlas = PHONE_TRIM
 clean_band.region = Rect2(99, design.get_node("CardBand").texture.region.position.y + 48, 63, 84)
 var patch = TextureRect.new()
 patch.texture = clean_band
 patch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 patch.position = Vector2(9,118)
 patch.size = Vector2(21,28)
 patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
 fan_summary.add_child(patch)
 var title = design.get_node("CardTitle").text
 var split = ceili(title.length() * 0.5)
 var paper_name = title.left(split) + "\n" + title.substr(split)
 var type_label = text("FanKind", mobile_kind, Rect2(), 23, Color("fff4ce"), PHONE_FONT)
 type_label.add_theme_color_override("font_shadow_color", Color("481403"))
 type_label.add_theme_constant_override("shadow_offset_y", 2)
 type_label.reparent(fan_summary, false)
 var short_title = text("FanTitle", paper_name, Rect2(), 26, PHONE_INK, PHONE_BOLD)
 short_title.reparent(fan_summary, false)
 if design.has_node("CardUpgrade"):
  var plus = text("FanUpgrade", "+", Rect2(42, 10, 23, 31), 25, Color("ffeb77"), PHONE_BOLD)
  plus.add_theme_color_override("font_outline_color", Color("622300"))
  plus.add_theme_constant_override("outline_size", 5)
  plus.reparent(fan_summary, false)

func create_effect(row:Dictionary, index:int) -> void:
 var key = "CardDescription" if index == 0 else "CardEffect2"
 var label = text(key, row.label, Rect2(), 22, PHONE_INK, PHONE_FONT)
 if index == 0: description = label
 if not row.amount.is_empty():
  row.number = text(key + "Value", row.amount, Rect2(), 30, Effects.COLORS.get(row.icon, PHONE_INK), PHONE_BOLD)
 if not row.unit.is_empty():
  row.suffix = text(key + "Unit", row.unit, Rect2(), 18, PHONE_INK, PHONE_FONT)
 if Effects.ICONS.has(row.icon):
  var icon = TextureRect.new()
  icon.name = key + "Icon"
  icon.texture = Effects.ICONS[row.icon]
  icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
  icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  design.add_child(icon)
  row.symbol = icon
 row.caption = label

func set_mobile_text(large_text: bool) -> void:
 if mobile_rows.is_empty(): return
 var title = design.get_node("CardTitle")
 var upgrade = design.get_node_or_null("CardUpgrade")
 var points = (25 if upgrade else 26) + (2 if large_text else 0)
 var extra = 21 if upgrade else 0
 while points > 1 and measure(title.text, points, PHONE_BOLD) + extra > 138: points -= 1
 title.position.x = 26 - extra * 0.5
 title.add_theme_font_size_override("font_size", points)
 if upgrade:
  upgrade.position.x = 95 + (measure(title.text, points, PHONE_BOLD) - extra) * 0.5 - 1
  upgrade.add_theme_font_size_override("font_size", points)
 for i in mini(2, mobile_rows.size()):
  layout_effect(mobile_rows[i], i, large_text)

func measure(value:String, points:int, font:Font = PHONE_FONT) -> int:
 return ceili(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)

func place_label(label:Label, bounds:Rect2, points:int) -> void:
 label.clip_text = true
 label.add_theme_font_size_override("font_size", points)
 label.position = bounds.position
 label.size = bounds.size

# 每一行独立居中。先给图标、单位和数值预留空间，再按实测字宽缩放整行。
func layout_effect(row:Dictionary, index:int, large:bool) -> void:
 var single = mobile_rows.size() == 1
 var wide = row.amount.length() >= 3
 var middle = 210 if single else (194 if index == 0 else 234)
 var height = 60 if single else 40
 var label_pt = (25 if single and not wide else 22) + (3 if large else 0)
 var value_pt = (38 if single and not wide else 30) + (4 if large else 0)
 var unit_pt = 20 if large else 18
 var icon_size = 34 if single and not wide else 27
 if row.icon == "poison": icon_size += 5
 var gap = 5
 var parts = 1 + int(row.has("symbol")) + int(row.has("number")) + int(row.has("suffix"))
 var width:int
 while true:
  width = measure(row.label, label_pt) + measure(row.amount, value_pt, PHONE_BOLD) + measure(row.unit, unit_pt)
  width += (icon_size if row.has("symbol") else 0) + gap * (parts - 1)
  if width <= 150: break
  if gap > 3: gap -= 1
  elif row.has("symbol") and icon_size > 23: icon_size -= 2
  elif label_pt > 17:
   label_pt -= 1
   value_pt -= 1
  else: break
 var x = roundf((PHONE_SIZE.x - width) * 0.5)
 if row.has("symbol"):
  row.symbol.size = Vector2.ONE * icon_size
  row.symbol.position = Vector2(x, middle - icon_size * 0.5)
  x += icon_size + gap
 var y = middle - height * 0.5
 var w = measure(row.label, label_pt)
 place_label(row.caption, Rect2(x, y, w, height), label_pt)
 x += w + gap
 if row.has("number"):
  w = measure(row.amount, value_pt, PHONE_BOLD)
  place_label(row.number, Rect2(x, y, w, height), value_pt)
  x += w + gap
 if row.has("suffix"):
  place_label(row.suffix, Rect2(x, y, measure(row.unit, unit_pt), height), unit_pt)

func fit() -> void:
 if not is_instance_valid(design): return
 var ratio = minf(size.x / design.size.x, size.y / design.size.y)
 design.scale = Vector2.ONE * ratio
 design.position = (size - design.size * ratio) * 0.5
