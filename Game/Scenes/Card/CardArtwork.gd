extends Control
## 在 1024×1536 原画布上排版，整张卡等比缩放，外壳与插图独立叠放。
const Art = preload("res://Game/Scripts/CardSystem/CardArtCatalog.gd")
const Data = preload("res://Game/Scripts/CardSystem/CardCatalog.gd")
const BODY_FONT = preload("res://Game/Assets/Fonts/MiSans-Regular.ttf")
const TITLE_FONT = preload("res://Game/Assets/Fonts/方圆体-标题.tres")
const INK = Color("412a20")
var design: Control
var description: Label
var card_id: String

func setup(id: String, hint: String, locked: bool) -> void:
 card_id = id
 name = "CardArtwork"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var c = Data.card(id)
 design = Control.new()
 design.name = "CardDesign"
 design.size = Vector2(1024, 1536)
 design.mouse_filter = Control.MOUSE_FILTER_IGNORE
 design.modulate = Color(0.73, 0.73, 0.73, 0.8) if locked else Color.WHITE
 add_child(design)
 var art = TextureRect.new()
 art.name = "CardIllustration"
 art.texture = Art.illustration(id)
 art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.position = Vector2(114, 340)
 art.size = Vector2(796, 454)
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var mask = ShaderMaterial.new()
 mask.shader = preload("res://Game/Scenes/Card/CardArtWindow.gdshader")
 art.material = mask
 design.add_child(art)
 var shell = TextureRect.new()
 shell.name = "CardShell"
 shell.texture = Art.shell(id)
 shell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 shell.size = design.size
 shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
 design.add_child(shell)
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
 resized.connect(fit)
 fit()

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

# Short mobile faces. The full rules remain available on tap.
const SHORT_EFFECTS = {
 "armor_damage":"破甲 ×%s", "poison_cost":"消耗毒素 %s", "consume_block_damage":"耗甲 %s%%",
 "lost_hp_damage":"已损血 ×%s%%", "all_poison":"群毒 %s", "block":"护甲 +%s",
 "poison":"毒素 +%s", "poison_burst":"引爆毒 ×%s", "coating":"淬毒 +%s", "all_thorns_damage":"群伤 反伤×%s",
 "next_lifesteal":"下轮吸血 %s%%", "low_hp_crit":"残血暴击 %s%%", "next_strength":"下轮力量 +%s",
 "turn_strength":"临时力量 +%s", "lost_hp_next_strength":"损血转力 %s%%", "mark_crit":"标记暴击 +%s%%",
 "autoplay":"自动出 %s 张", "bomb_damage":"延时伤害 %s", "next_block":"下轮护甲 +%s",
 "next_draw":"下轮抽 %s 张", "strength":"力量 +%s", "thorns":"反伤 +%s", "draw":"抽 %s 张",
 "heal":"恢复 %s", "barrier_reflect":"反弹 %s%%", "heal_recent":"疗伤 %s", "weak":"虚弱 %s 回合",
 "vulnerable":"易伤 %s 回合", "next_energy":"下轮能量 +%s", "temp_thorns":"临时反伤 +%s",
 "energy":"能量 +%s", "self_damage":"失去 %s 生命", "self_damage_unless_kill":"未击杀扣血 %s",
 "retain_cap":"保甲上限 %s"
}
static func hand_summary(c:Dictionary) -> PackedStringArray:
 var lines=PackedStringArray()
 if c.has("damage"):
  if c.has("thorns_attack"): lines.append("反伤×%d +%d"%[c.thorns_attack,c.damage])
  elif c.has("poison_damage_cap"): lines.append("毒素 +%d 伤害"%c.damage)
  elif c.has("block_damage"): lines.append("护甲 +%d 伤害"%c.damage)
  else: lines.append("伤害 %d"%c.damage + (" ×%d"%c.hits if c.has("hits") else ""))
 if c.has("random_damage"): lines.append("随机 %d ×%d"%[c.random_damage,c.hits])
 if c.has("all_damage"): lines.append(("半甲群伤 +%d" if c.has("block_ratio") else "群伤 %d")%c.all_damage)
 for key in SHORT_EFFECTS:
  if c.has(key): lines.append(SHORT_EFFECTS[key]%str(c[key]))
 var phrases={"multiply_poison":"毒素翻倍","stun":"眩晕目标","trigger_poison":"触发毒素","store_energy":"储存能量","freeze_all":"冰冻全体","barrier":"抵挡一次"}
 for key in phrases:
  if c.has(key): lines.append(phrases[key])
 if lines.size()>3: return PackedStringArray([lines[0],lines[1],"另有 %d 项"%(lines.size()-2)])
 if lines.is_empty(): lines.append(c.kind)
 return lines

func compact_hand() -> void:
 var kind = design.get_node("CardKind")
 if not kind.visible: return
 kind.hide()
 var c = Data.card(card_id)
 var lines = hand_summary(c)
 description.text = "\n".join(lines)
 description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 description.add_theme_font_size_override("font_size", 92 if lines.size()>=3 else 101)
 description.position.y = 837
 description.size.y = 482
 var hint = design.get_node("CardHint")
 hint.text = "点按查看" if not c.upgraded else "已升级"
 hint.add_theme_font_size_override("font_size",61)

func fit() -> void:
 if not is_instance_valid(design): return
 var ratio = minf(size.x / 1024.0, size.y / 1536.0)
 design.scale = Vector2.ONE * ratio
 design.position = (size - design.size * ratio) * 0.5
