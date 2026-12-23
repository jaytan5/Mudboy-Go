extends "Components/BattleSkin.gd"
## Layout and artwork live in BattleScreen.tscn. This script only binds live combat state.
const SIZE = Vector2(1600, 900)
const PressFeedback = preload("Components/PressFeedback.gd")
var host: Control
var design: Control
var log_window: Control
var energy: Control
var last_energy = -1

func setup(ui: Control):
 host = ui
 design = $BattleCanvas
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bind_background()
 bind_header()
 bind_enemies()
 bind_hero()
 bind_actions()
 $BattleCanvas/HandScroll.setup(host)
 var info = $BattleCanvas/HandInfo
 info.get_node("HandCaption").text = "手牌 %d/%d（本回合保留手牌）" % [host.game.s.hand.size(), host.Data.CONFIG.hand_limit]
 log_window = $BattleCanvas/BattleRecordWindow
 log_window.set_entries(host.game.s.log)
 log_window.expanded_changed.connect(func(value): host.set_meta("battle_log_expanded", value))
 log_window.set_expanded(host.get_meta("battle_log_expanded", false), false)
 $BattleCanvas/StatusMessage.hide()
 resized.connect(layout_canvas)
 layout_canvas()
 if host.phone:
  var controls=preload("res://Game/Scenes/Mobile/PhoneControls.gd").new()
  controls.name="PhoneControls"
  design.add_child(controls)
  controls.setup(host,design)

func bind_background():
 var level = load("res://Game/Resources/Levels/level_%02d.tres" % clampi(int(host.game.s.stage), 1, 12))
 var artwork: TextureRect = $BattleCanvas/BattleSceneBackground
 artwork.texture = level.battle_background
 artwork.visible = artwork.texture != null

func layout_canvas():
 var factor = minf(size.x / SIZE.x, size.y / SIZE.y)
 design.scale = Vector2(factor, factor)
 design.position = (size - SIZE * factor) * 0.5

func guarded(action: Callable) -> Callable:
 return func():
  if host.busy or is_instance_valid(host.modal): return
  host.settings.play_click()
  action.call()

func bind_button(button: Button, action: Callable):
 button.pressed.connect(guarded(action))
 PressFeedback.attach(button)

func bind_header():
 var s: Dictionary = host.game.s
 $BattleCanvas/StageDetails/StageCaption.text = "%02d %s" % [s.stage, host.Data.STAGE_NAMES[s.stage - 1]]
 $BattleCanvas/DifficultyDetails/DifficultyCaption.text = host.game.difficulty_info().name
 for id in ["easy", "normal", "hard", "legendary"]:
  $BattleCanvas/DifficultyDetails.get_node(id.capitalize() + "Visual").visible = id == s.get("difficulty", "easy")
 $BattleCanvas/RouteDetails/RouteCaption.text = host.Data.ROUTES[s.route].name
 $BattleCanvas/RouteDetails/RouteIcon.texture = texture({"fury":"swords", "bastion":"talent_bastion_v2", "venom":"talent_venom_v2"}.get(s.route, "swords"))
 center_header_pair($BattleCanvas/StageDetails, $BattleCanvas/StageDetails/StageIcon, $BattleCanvas/StageDetails/StageCaption)
 center_header_pair($BattleCanvas/RouteDetails, $BattleCanvas/RouteDetails/RouteIcon, $BattleCanvas/RouteDetails/RouteCaption)
 for id in ["easy", "normal", "hard", "legendary"]:
  center_header_pair($BattleCanvas/DifficultyDetails, $BattleCanvas/DifficultyDetails.get_node(id.capitalize() + "Visual/DifficultyIcon"), $BattleCanvas/DifficultyDetails/DifficultyCaption)
 $BattleCanvas/RoundPanel/RoundGroup/RoundCaption.text = str(s.turn)
 $BattleCanvas/GoldPanel/GoldCaption.text = str(s.gold)
 fit_number($BattleCanvas/GoldPanel/GoldCaption, s.gold, 1000, 25, 10000, 20)
 bind_button($BattleCanvas/SettingsButton, host.show_game_menu)
 if not host.phone:
  # Tint the gear already baked into the user's header; no extra gear artwork.
  var settings = $BattleCanvas/SettingsButton
  var header_material: ShaderMaterial = $BattleCanvas/TopStatusArtwork.material
  settings.button_down.connect(func(): header_material.set_shader_parameter("settings_pressed", 1.0))
  settings.button_up.connect(func(): header_material.set_shader_parameter("settings_pressed", 0.0))
  settings.mouse_exited.connect(func(): header_material.set_shader_parameter("settings_pressed", 0.0))
 var relics = $BattleCanvas/BattleRelicFrame
 relics.tooltip_text = "查看本局遗物"
 relics.get_node("RelicCount").text = str(s.relics.size())
 bind_button(relics, host.show_relics)

func center_header_pair(module: Control, icon: TextureRect, label: Label):
 var width = ceilf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)
 var icon_size = Vector2(32, 32)
 var gap = 6.0
 var left = (module.size.x - icon_size.x - gap - width) * 0.5
 icon.size = icon_size
 icon.position = Vector2(left, 14)
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 label.position.x = left + icon_size.x + gap
 label.size.x = width

func bind_enemies():
 var enemies: Array = host.game.s.enemies
 var count = enemies.size()
 var formation: Control
 for number in range(1, 4):
  var candidate = design.get_node("EnemyFormation%d" % number)
  if number == mini(count, 3):
   formation = candidate
   formation.show()
  else:
   design.remove_child(candidate)
   candidate.queue_free()
 if not is_instance_valid(formation): return
 # Current encounters use 1–3 enemies; retain safe support for additional targets.
 while formation.get_child_count() < count:
  var extra = formation.get_child(0).duplicate()
  extra.name = "EnemyPanel%d" % formation.get_child_count()
  formation.add_child(extra)
 if count > 3:
  for i in range(count): formation.get_child(i).position.x = lerpf(598.0, 1077.0, float(i) / (count - 1))
 for i in range(count): bind_enemy(formation.get_child(i), enemies[i], i)

func bind_enemy(panel: Button, enemy: Dictionary, index: int):
 bind_button(panel, func():
  host.game.select_target(index)
  host.message = "目标已锁定：" + enemy.name
  host.commit())
 panel.disabled = enemy.hp <= 0
 if enemy.hp <= 0: panel.modulate = Color(0.55, 0.55, 0.55)
 var emblem = panel.get_node("ExistingEnemyRepresentation")
 emblem.tint = host.GOLD if enemy.boss else host.GREEN
 emblem.boss = enemy.boss
 emblem.queue_redraw()
 panel.get_node("EnemyName").text = enemy.name
 var health = panel.get_node("EnemyHealth")
 health.name = "EnemyHealth%d" % index
 health.set_health(enemy.hp, enemy.max_hp)
 var intent = host.game.visible_intent_text(enemy) if enemy.hp > 0 else "已击败"
 panel.tooltip_text = intent
 var caption = panel.get_node("IntentBubble/EnemyIntent")
 var description = panel.get_node("IntentBubble/IntentDescription")
 var icon = panel.get_node("IntentBubble/IntentIcon")
 var numeric = enemy.hp > 0 and enemy.get("frozen", 0) == 0 and enemy.get("stunned", 0) == 0 and host.game.shows_intents()
 caption.name = ("EnemyIntent%d" if numeric else "EnemyIntentValue%d") % index
 description.name = ("IntentDescription%d" if numeric else "EnemyIntent%d") % index
 caption.visible = numeric
 icon.visible = numeric
 description.visible = not numeric
 description.text = intent
 if not host.game.shows_intents():
  description.add_theme_color_override("font_color", host.MUTED)
  Typography.apply(description, host.MUTED)
 if numeric:
  var action = host.game.intent_for(enemy)
  icon.texture = texture("swords" if action.type == "attack" else ("shield" if action.type == "defend" else "strength"))
  caption.text = (str(host.game.attack_value(enemy, action)) + ("×%d" % action.hits if action.hits > 1 else "")) if action.type == "attack" else "+%d" % action.amount
  if action.type == "defend":
   caption.add_theme_color_override("font_color", Color("075c9f"))
   Typography.apply(caption, Color("075c9f"))
  center_intent_pair(panel.get_node("IntentBubble"), icon, caption)
 var statuses = []
 for pair in [["block","护甲"], ["poison","毒"], ["weak","虚弱"], ["vulnerable","易伤"], ["strength","力量"], ["frozen","冰冻"], ["stunned","眩晕"], ["mark_turns","标记"]]:
  if enemy.get(pair[0], 0) > 0: statuses.append("%s %d" % [pair[1], enemy[pair[0]]])
 var status_copy = panel.get_node("EnemyStatuses")
 status_copy.name = "EnemyStatuses%d" % index
 status_copy.text = " · ".join(statuses)
 panel.get_node("SelectedTargetRing").visible = host.game.s.target == index and enemy.hp > 0

func center_intent_pair(bubble: Control, icon: TextureRect, caption: Label):
 var points = caption.get_theme_font_size("font_size")
 var font = caption.get_theme_font("font")
 var width = ceilf(font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
 var icon_size = 34.0
 var gap = 8.0
 while width + icon_size + gap > bubble.size.x - 24.0 and points > 18:
  points -= 1
  width = ceilf(font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
 caption.add_theme_font_size_override("font_size", points)
 var left = (bubble.size.x - icon_size - gap - width) * 0.5
 var center_y = 34.0
 icon.position = Vector2(left, center_y - icon_size * 0.5)
 icon.size = Vector2.ONE * icon_size
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 caption.position = Vector2(left + icon_size + gap, 5)
 caption.size = Vector2(width, 58)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func bind_hero():
 var s: Dictionary = host.game.s
 var player = $BattleCanvas/HeroPanel
 player.get_node("HeroHealth").set_health(s.hp, s.max_hp)
 var armor = player.get_node("ArmorBadge")
 bind_button(armor, show_character_status)
 armor.get_node("ArmorValue").text = str(s.block)
 fit_number(armor.get_node("ArmorValue"), s.block, 100, 22, 1000, 17)
 var statuses = compact_statuses(s)
 for i in range(6):
  var slot = player.get_node("HeroStatus%d" % i)
  slot.visible = i < statuses.size()
  if not slot.visible: continue
  var status: Dictionary = statuses[i]
  slot.set_meta("status_key", status.key)
  slot.set_meta("status_value", status.value)
  slot.tooltip_text = status.title + " " + str(status.value)
  slot.get_node("StatusIcon").texture = texture(status.icon)
  slot.get_node("StatusValue").text = str(status.value)
  if str(status.value).length() >= 3: slot.get_node("StatusValue").add_theme_font_size_override("font_size", 13)
  bind_button(slot, show_character_status)
 energy = player.get_node("HeroEnergy")
 last_energy = int(host.get_meta("battle_energy", s.energy))
 energy.set_energy(s.energy, s.energy_max, s.energy < last_energy)
 host.set_meta("battle_energy", s.energy)
 var potion = player.get_node("BattlePotion")
 potion.set_state(s.potions, host.Data.REWARD.potion_heal, s.hp, s.max_hp, host.busy)
 potion.use_requested.connect(guarded(host.use_battle_potion))
 PressFeedback.attach(potion.hitbox, potion)
 var summary = player.get_node("HeroStatusDetails/HeroStatuses")
 var lines: Array = host.battle_view_component.active_status_lines(s)
 summary.text = "\n".join(lines)
 summary.visible = not lines.is_empty()
 summary.tooltip_text = full_status()

func compact_statuses(s: Dictionary) -> Array:
 var result = []
 for entry in [["strength","力量","strength"],["thorns","反伤","spiral"],["temp_thorns","临时反伤","spiral"],["barrier","蛋壳结界","shield"],["coating","淬毒","boots"],["lifesteal","吸血","heart"],["next_lifesteal","下回合吸血","heart"],["low_hp_crit","逆境觉醒","strength"],["temporary_strength","本回合临时力量","strength"],["turn_strength","振奋战吼力量","strength"],["next_strength","下回合力量","strength"],["retain_cap","留甲上限","shield"],["next_block","下回合护甲","shield"],["next_draw","下回合抽牌","draw"],["next_energy","下回合能量","leaf"]]:
  var value = int(s.get(entry[0], 0))
  if value != 0: result.append({"key":entry[0], "title":entry[1], "icon":entry[2], "value":value})
 return result

func full_status() -> String:
 var lines: Array = host.battle_view_component.active_status_lines(host.game.s)
 return "当前护甲 %d\n%s" % [host.game.s.block, "\n".join(lines)]

func show_character_status() -> void:
 var art = host.ADVENTURE_UI
 var body = art.begin(host, "战斗状态" if host.phone else "角色状态", Vector2(1100,770) if host.phone else Vector2(660, 430), texture("shield"))
 host.modal.name = "CharacterStatusDialog"
 var paper = art.paper(host)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var content = host.column(12)
 paper.add_child(content)

 var armor = art.inset(host)
 content.add_child(armor)
 var armor_row = host.row()
 armor.add_child(armor_row)
 var armor_caption = host.label("当前护甲", 31 if host.phone else 20, art.WOOD)
 armor_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 armor_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 armor_row.add_child(armor_caption)
 var armor_value = host.label(str(host.game.s.block), 34 if host.phone else 28, art.RED)
 armor_value.name = "CurrentArmorValue"
 armor_row.add_child(armor_value)

 var scroll = ScrollContainer.new()
 scroll.name = "CharacterStatusScroll"
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 content.add_child(scroll)
 art.scroll_skin(host, scroll)
 var effects = host.column(8)
 effects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(effects)
 var lines: Array[String] = host.battle_view_component.active_status_lines(host.game.s)
 if host.phone:
  for i in range(host.game.s.enemies.size()):
   var values=design.find_child("EnemyStatuses%d"%i,true,false)
   if values and not values.text.is_empty() and host.game.s.enemies[i].hp>0:
    lines.append(host.game.s.enemies[i].name+"　"+values.get_meta("full_text",values.text))
 if lines.is_empty():
  effects.add_child(art.note(host, "当前没有额外状态。", 30 if host.phone else 18))
 for line in lines:
  var effect_row = art.paper(host, 10, true)
  effect_row.add_child(host.paragraph(line, 30 if host.phone else 18, art.WOOD))
  effects.add_child(effect_row)

func bind_actions():
 var actions = $BattleCanvas/BattleActions
 for entry in [["抽牌堆", "DrawPile", host.game.s.draw], ["弃牌堆", "DiscardPile", host.game.s.discard], ["本场移除", "ExhaustPile", host.game.s.exhaust]]:
  var button = actions.get_node(entry[1])
  button.get_node("PileCount").text = str(entry[2].size())
  bind_button(button, func(): host.show_pile("抽牌堆 · 按名称排列" if entry[1] == "DrawPile" else entry[0], entry[2]))
 bind_button(actions.get_node("EndTurn"), host.end_player_turn)

func fit_number(label: Label, value: int, limit: int, points: int, large_limit: int, small_points: int):
 if value >= limit:
  label.add_theme_font_size_override("font_size", mini(label.get_theme_font_size("font_size"), small_points if value >= large_limit else points))
