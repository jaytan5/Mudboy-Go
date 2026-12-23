extends Control
## 一套与战斗画布相同的 1600 x 900 战后界面。所有交易和关卡转换仍由 GameShell 提交。
const Slice = preload("res://Game/Scenes/UI/NineSlice.gd")
const Art = preload("res://Game/Scenes/UI/AdventureUI.gd")
const Press = preload("res://Game/Scenes/Battle/Components/PressFeedback.gd")
const Data = preload("res://Game/Scripts/CardSystem/CardCatalog.gd")
const ROOT = "res://Game/Assets/UI/AfterBattle/"
const HD = "res://Game/Assets/UI/BattleHD/"
const SETTINGS = preload("res://Game/Assets/UI/AdventureMap/定稿_v2/settings.png")
const SIZE = Vector2(1600, 900)
const INK = Color("522b17")
const RED = Color("a3311a")
const IVORY = Color("fff2cf")
const GOLD = Color("ffda82")
const CENTERS = [411, 802, 1193]
var ui
var game
var s: Dictionary

func setup(host: Control) -> void:
 ui = host
 game = ui.game
 s = game.s
 name = "AfterBattle"
 size = SIZE
 mouse_filter = MOUSE_FILTER_IGNORE
 ui.resized.connect(_fit)
 _fit()
 # Background images are loaded only when their particular screen is visited.
 var scene = "reward" if s.phase == "relic" else s.phase
 picture(self, load(ROOT + scene + ".png"), Rect2(Vector2.ZERO,SIZE), "Backdrop")
 match s.phase:
  "reward", "relic": prizes()
  "camp": camp()
  "victory", "defeat": ending()
 var gear = TextureButton.new()
 gear.name = "SettingsButton"
 gear.texture_normal = SETTINGS
 gear.ignore_texture_size = true
 gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
 gear.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 gear.tooltip_text = "冒险菜单"
 gear.pressed.connect(ui.settings.play_click)
 gear.pressed.connect(ui.show_game_menu)
 place(self, gear, Rect2(1492,15,91,91))
 Press.attach(gear)
 if ui.message.begins_with("存档写入失败"):
  var warning = text_box(self, ui.message, Rect2(245,846,1110,50),23,IVORY,true)
  warning.name = "StatusMessage"
  warning.add_theme_stylebox_override("normal",ui.box(Color("902612"),GOLD,14,1))

func _fit() -> void:
 var k = minf(ui.size.x/SIZE.x,ui.size.y/SIZE.y)
 scale = Vector2.ONE*k
 position = (ui.size-SIZE*k)*0.5

static func place(parent: Node, node: Control, area: Rect2) -> void:
 parent.add_child(node)
 node.position = area.position
 node.size = area.size

static func picture(parent: Node, tex: Texture2D, area: Rect2, key: String = "", keep: bool = false) -> TextureRect:
 var image = TextureRect.new()
 if not key.is_empty(): image.name = key
 image.mouse_filter = Control.MOUSE_FILTER_IGNORE
 image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
 image.texture = tex
 place(parent,image,area)
 return image

static func symbol(parent: Node, id: String, area: Rect2) -> void:
 picture(parent,load(HD+id+".png"),area,"",true)

static func text_box(parent: Node, copy: String, area: Rect2, points: int, color: Color = INK, dark_bg: bool = false, wrap: bool = false) -> Label:
 var node = Label.new()
 node.mouse_filter = Control.MOUSE_FILTER_IGNORE
 # Set the wrapping width before assigning the text, or Godot first measures at zero width.
 node.size = area.size
 node.text = copy
 node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 if wrap: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 node.add_theme_font_override("font",preload("res://Game/Assets/Fonts/战斗界面正文粗体.tres") if wrap else preload("res://Game/Assets/Fonts/战斗界面标题粗体.tres"))
 node.add_theme_font_size_override("font_size",points)
 node.add_theme_color_override("font_color",color)
 if dark_bg:
  node.add_theme_color_override("font_outline_color",Color("491e0b"))
  node.add_theme_constant_override("outline_size",maxi(4,roundi(points*0.13)))
  node.add_theme_constant_override("shadow_offset_y",maxi(2,int(points*.06)))
  node.add_theme_color_override("font_shadow_color",Color(0.12,0.04,0.01,0.85))
 place(parent,node,area)
 return node

static func ribbon(parent: Node, title: String, area: Rect2, points: int) -> void:
 var crop = AtlasTexture.new()
 crop.atlas = load(ROOT+"banner.png")
 crop.region = Rect2(0,82,2172,485)
 picture(parent,crop,area)
 var center = area.get_center()+Vector2(0,area.size.y*.035)
 text_box(parent,title,Rect2(center-area.size*.5,area.size),points,IVORY,true)

static func plate(parent: Node, copy: String, area: Rect2, icon: String, dark: bool = true, points: int = 25) -> void:
 var frame = Slice.new()
 frame.configure(load(HD+("dark_plate.png" if dark else "name_plate.png")))
 parent.add_child(frame)
 frame.position = area.position
 frame.fit(area.size)
 var h = area.size.y
 var inset = h*.26
 if not icon.is_empty():
  symbol(parent,icon,Rect2(area.position+Vector2(h*.28,h*.16),Vector2.ONE*h*.6))
  inset = h*.88
 var box = Rect2(area.position+Vector2(inset,-h*.045),Vector2(area.size.x-inset-h*.27,h))
 text_box(parent,copy,box,points,IVORY if dark else INK)

func action(parent: Node, key: String, copy: String, callback: Callable, area: Rect2, primary: bool = false, disabled: bool = false) -> TextureButton:
 if ui.phone:
  if key in ["RewardDeck","SkipReward","ViewRelics","CampDeck","CampRelics","NextStage"]:
   area.position.y=755
   area.size.y=120
  elif key=="CampRest": area=Rect2(39,111,327,92)
  elif key=="CampForge": area=Rect2(39,202,327,92)
  elif key in ["ReturnHome","RetryBattle","ResultDeck","ResultRelics"]:
   area.position.y=523 if area.position.y<600 else 618
   area.size.y=96
 var node = Art.button(ui,copy,callback,primary,area.size)
 if ui.phone: node.caption_label.add_theme_font_size_override("font_size",mini(36,roundi(area.size.x*.81/maxi(1,copy.length()))))
 node.name = key
 node.disabled = disabled
 place(parent,node,area)
 if disabled: node.modulate = Color("d3c5b9")
 return node

func hud() -> void:
 plate(self,"第 %02d 关 · %s" % [s.stage,Data.STAGE_NAMES[s.stage-1]],Rect2(20,22,378,77),"pin",false,26)
 plate(self,str(s.gold),Rect2(1285,22,194,77),"coin",true,29)

func prizes() -> void:
 hud()
 var relic = s.phase=="relic"
 var boss = game.is_boss_stage()
 ribbon(self,"首领遗物" if relic else "战斗胜利",Rect2(480,0,640,120),54)
 if relic:
  text_box(self,"选择一件遗物，本局持续生效",Rect2(420,115,760,46),27,IVORY,true)
  for i in range(s.relic_choices.size()): relic_choice(i)
  action(self,"ViewRelics","我的遗物",ui.show_relics,Rect2(648,770,304,86))
 else:
  var copy = "获得 %d 金币" % s.last_gold
  if s.get("last_heal",0)>0: copy += "   ·   恢复 %d 生命" % s.last_heal
  elif boss and not s.has("last_heal"): copy += "   ·   当前生命 %d/%d" % [s.hp,s.max_hp]
  text_box(self,copy,Rect2(335,114,930,47),28,GOLD,true)
  for i in range(s.reward_cards.size()):
   var cx = CENTERS[i]
   var callback = _preview_reward.bind(i) if ui.phone else ui.take_reward_card.bind(i)
   var card = ui.card_view(s.reward_cards[i],callback,"查看效果" if ui.phone else "点击领取")
   card.name = "RewardCard_%d" % i
   card.focus_mode = FOCUS_ALL
   place(self,card,Rect2(cx-149,163,298,447))
   Press.attach(card)
  text_box(self,"选择一张升级牌加入卡组" if boss else "选择一张牌加入卡组",Rect2(370,661,860,60),28,IVORY,true)
  action(self,"RewardDeck","查看卡组",ui.show_deck_manager,Rect2(461,767,306,87))
  action(self,"SkipReward","跳过选牌",_skip,Rect2(833,767,306,87))

func _preview_reward(index:int) -> void:
 ui.PhoneUI.details(ui,s.reward_cards[index],"领取卡牌",ui.take_reward_card.bind(index))

func _preview_shop(index:int) -> void:
 var id=s.shop_cards[index]
 var price = Data.REWARD.shop_price
 var can_buy = s.gold>=price and game.can_acquire_card(id) and index not in s.shop_sold
 var label = "购买　%d 金币"%price if can_buy else ("金币不足" if s.gold<price else "已拥有")
 ui.PhoneUI.details(ui,id,label,ui.buy_shop_card.bind(index) if can_buy else Callable())

func _preview_relic(index:int) -> void:
 var r=Data.RELICS[s.relic_choices[index]]
 var body=Art.begin(ui,r.name,Vector2(1160,700),ui.RELIC_ICONS.get(s.relic_choices[index],ui.RELIC_EMBLEM))
 var paper=Art.paper(ui,32)
 paper.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var copy=ui.paragraph(r.desc,38 if ui.settings.large_text else 34,INK)
 copy.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 paper.add_child(copy)
 var actions=ui.row(24)
 actions.alignment=BoxContainer.ALIGNMENT_CENTER
 actions.add_child(ui.PhoneUI.button(ui,"返回",ui.close_modal,"DetailBack",false,360,116))
 actions.add_child(ui.PhoneUI.button(ui,"选择遗物",_claim_relic.bind(index),"ConfirmRelic",true,412,116))
 body.add_child(actions)

func _skip() -> void:
 game.take_card(-1)
 ui.message = "已跳过选牌。"
 ui.commit()

func relic_choice(index: int) -> void:
 var id: String = s.relic_choices[index]
 var r: Dictionary = Data.RELICS[id]
 var cx = CENTERS[index]
 var board = picture(self,load(ROOT+"panel.png"),Rect2(cx-183,177,366,424),"RelicOffer_%d" % index)
 text_box(board,r.name,Rect2(61,8,244,57),29,IVORY,true)
 picture(board,ui.RELIC_ICONS.get(id,ui.RELIC_EMBLEM),Rect2(110,83,146,146),"RelicIcon",true)
 var description: String = r.desc
 if r.effects.has("route_bonuses"):
  for part in description.split("；"):
   if part.begins_with(Data.ROUTES[s.route].name): description = part.trim_suffix("。")+"。"
 text_box(board,description,Rect2(44,231,278,148),23,INK,false,true)
 var select = _preview_relic.bind(index) if ui.phone else _claim_relic.bind(index)
 if ui.phone:
  var hit=Button.new()
  hit.flat=true
  hit.focus_mode=Control.FOCUS_NONE
  hit.pressed.connect(select)
  place(board,hit,Rect2(0,0,366,424))
 var choose = action(self,"TakeRelic_%d" % index,"查看效果" if ui.phone else "选择遗物",select,Rect2(cx-154,643,308,107) if ui.phone else Rect2(cx-138,662,276,79),true)
 choose.tooltip_text = r.desc
 choose.mouse_entered.connect(func(): board.modulate = Color(1.08,1.05,1.01))
 choose.mouse_exited.connect(func(): board.modulate = Color.WHITE)

func _claim_relic(index: int) -> void:
 var id: String = s.relic_choices[index]
 game.take_relic(index)
 ui.message = "获得遗物：" + Data.RELICS[id].name
 ui.commit()

func camp() -> void:
 hud()
 ribbon(self,"旅商补给",Rect2(535,12,530,113),43)
 var fire = picture(self,load(ROOT+"panel.png"),Rect2(26,116,405,363),"CampBoard")
 text_box(fire,"营火",Rect2(98,3,209,56),34,IVORY,true)
 symbol(fire,"heart_icon",Rect2(108,67 if ui.phone else 76,46,46))
 text_box(fire,"%d / %d" % [s.hp,s.max_hp],Rect2(158,63 if ui.phone else 72,143,50),29,RED)
 var rest = game.rest_amount()
 var used: bool = s.camp_used
 var forgeable = game.can_forge() and ui.has_upgradeable()
 action(fire,"CampRest","休息  +%d 生命" % rest if rest>0 else "生命已满",_rest,Rect2(57,126,291,74),false,used or rest==0)
 action(fire,"CampForge","锻造升级",ui.show_deck.bind("upgrade"),Rect2(57,208,291,74),true,not forgeable)
 var hint = "免费一次，二选一"
 if used: hint = "本关营火已使用"
 elif not forgeable: hint = "出战卡牌均已升级"
 text_box(fire,hint,Rect2(41,289 if ui.phone else 282,323,44),24 if ui.phone else 21,INK)
 for i in range(s.shop_cards.size()):
  var id: String = s.shop_cards[i]
  var cx = 943 + (i-(s.shop_cards.size()-1)*.5)*241
  var sold = i in s.shop_sold
  var price: int = Data.REWARD.shop_price
  var locked = sold or s.gold<price or not game.can_acquire_card(id)
  var buy = ui.buy_shop_card.bind(i)
  var card = ui.card_view(id,buy,"已购买" if sold else ("金币不足" if s.gold<price else "点击购买"),locked) if not ui.phone else ui.card_view(id,_preview_shop.bind(i),"已购买" if sold else "查看效果",sold)
  card.name = "ShopCard_%d" % i
  card.focus_mode = FOCUS_ALL
  place(self,card,Rect2(cx-111,175,222,333))
  Press.attach(card)
  var tag = action(self,"BuyCard_%d" % i,"已购买" if sold else "%d 金币" % price,_preview_shop.bind(i) if ui.phone else buy,Rect2(cx-113,500,226,90) if ui.phone else Rect2(cx-107,509,214,60),false,locked)
  if locked and not sold: tag.tooltip_text = "金币不足" if s.gold<price else "已拥有唯一卡牌"
 var reward = Data.REWARD
 var heal = game.healing_amount(reward.heal_amount)
 var heal_copy = "本关已治疗" if s.shop_healed else ("生命已满" if heal==0 else "治疗 +%d" % heal)
 var potion_copy = "药水已满" if s.potions>=game.POTION_LIMIT else "药水 +1"
 service("ShopHeal","heart_icon",heal_copy+"\n%d 金币"%reward.heal_price,Rect2(609,600,306,120) if ui.phone else Rect2(627,595,288,102),_buy_heal,s.shop_healed or heal==0 or s.gold<reward.heal_price)
 service("ShopPotion","potion",potion_copy+"\n%d 金币"%reward.potion_price,Rect2(944,600,306,120) if ui.phone else Rect2(944,595,288,102),_buy_potion,s.potions>=game.POTION_LIMIT or s.gold<reward.potion_price)
 plate(self,"%d / %d" % [s.potions,game.POTION_LIMIT],Rect2(1085,22,187,77),"potion",true,24)
 action(self,"CampRelics","我的遗物",ui.show_relics,Rect2(39,772,273,83))
 action(self,"CampDeck","调整卡组  %d/30" % s.deck.size(),ui.show_deck_manager,Rect2(327,772,324,83))
 var next = action(self,"NextStage","前往第 %d 关 · %s" % [s.stage+1,Data.STAGE_NAMES[s.stage]],_advance,Rect2(1077,764,471,97),true)
 next.caption_label.add_theme_font_size_override("font_size",29)
 if not ui.message.is_empty() and not ui.message.begins_with("存档写入失败"):
  var copy: String = ui.message
  if copy.begins_with("继续完成") or copy.begins_with("冒险进度已保存"): copy = "冒险进度已保存"
  var note = text_box(self,copy,Rect2(660,759,409,109),21,IVORY,true,true)
  note.name = "StatusMessage"

func service(key: String, icon: String, caption: String, area: Rect2, callback: Callable, locked: bool) -> void:
 var node = Button.new()
 node.name = key
 node.text = caption
 node.icon = load(HD+icon+".png")
 node.add_theme_constant_override("icon_max_width",56)
 node.add_theme_constant_override("h_separation",10)
 node.add_theme_font_override("font",ui.BATTLE_TITLE_FONT)
 node.add_theme_font_size_override("font_size",29 if ui.phone else 24)
 var surface = Slice.new()
 surface.configure(load(HD+"name_plate.png"))
 surface.show_behind_parent = true
 node.add_child(surface)
 node.resized.connect(func(): surface.fit(node.size))
 var face = StyleBoxEmpty.new()
 face.set_content_margin(SIDE_LEFT,40)
 face.set_content_margin(SIDE_RIGHT,35)
 face.set_content_margin(SIDE_BOTTOM,9)
 for state in ["normal","hover","focus","pressed","disabled"]:
  node.add_theme_stylebox_override(state,face)
  node.add_theme_color_override("font_"+state+"_color",INK)
 node.add_theme_color_override("font_color",INK)
 node.disabled = locked
 node.mouse_default_cursor_shape = CURSOR_ARROW if locked else CURSOR_POINTING_HAND
 if locked:
  node.modulate = Color("b6a99c")
  if not caption.contains("已"): node.tooltip_text = "金币不足"
 node.pressed.connect(ui.settings.play_click)
 node.pressed.connect(callback)
 place(self,node,area)
 Press.attach(node)

func _rest() -> void:
 var amount = game.rest_amount()
 game.rest()
 ui.message = "休息恢复了 %d 生命" % amount
 ui.commit()

func _buy_heal() -> void:
 var amount = game.healing_amount(Data.REWARD.heal_amount)
 if game.buy_heal():
  ui.message = "治疗恢复了 %d 生命" % amount
  ui.commit()

func _buy_potion() -> void:
 if game.buy_potion():
  ui.message = "补充了一瓶治疗药水"
  ui.commit()

func _advance() -> void:
 if not ui.show_unused_camp_warning(): ui.advance()

func ending() -> void:
 var win: bool = s.phase=="victory"
 var retry: bool = game.can_retry_battle()
 var board = picture(self,load(ROOT+"panel.png"),Rect2(738,96,774,751),"ResultsBoard")
 text_box(board,"十二关通关" if win else "战斗失败",Rect2(177,15,420,100),53,IVORY,true)
 var route = Data.ROUTES[s.route].name+"  ·  "+game.difficulty_info().name
 var destination = "获得余烬王冠" if win else "第 %02d 关  ·  %s" % [s.stage,Data.STAGE_NAMES[s.stage-1]]
 text_box(board,destination,Rect2(78,142,618,58),38,RED)
 text_box(board,route,Rect2(101,202,572,42),25,INK)
 var entries = [["swords","胜利场次","%d / 12" % s.wins],["draw","出牌次数",str(s.played)],["strength","累计伤害",str(s.damage_total)],["status_slot","收集遗物",str(s.relics.size())]]
 for i in range(entries.size()):
  var row = entries[i]
  var y = 256 + i*53
  if i==3: picture(board,ui.RELIC_EMBLEM,Rect2(141,y,43,43),"",true)
  else: symbol(board,row[0],Rect2(141,y,43,43))
  text_box(board,row[1],Rect2(199,y,178,43),27).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
  text_box(board,row[2],Rect2(379,y,244,43),30,RED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  var line = ColorRect.new()
  line.color = Color("bb804c75")
  line.mouse_filter = MOUSE_FILTER_IGNORE
  place(board,line,Rect2(130,y+48,513,2))
 var note = "击败余烬之王，十二道试炼全部完成！" if win else "传奇难度无法重试，请从第一关重新冒险。"
 if retry:
  note = "重试将恢复开战时的生命、药水和金币，并重新抽牌。" if s.has("battle_checkpoint") else "旧存档没有开战记录，将保留现有资源并满血重试。"
 text_box(board,note,Rect2(90,469,594,59),21,INK,false,true)
 action(board,"ResultDeck","调整卡组" if retry else "最终卡组",ui.show_deck_manager,Rect2(108,535,266,71))
 action(board,"ResultRelics","我的遗物",ui.show_relics,Rect2(400,535,266,71))
 if retry:
  action(board,"ReturnHome","返回主界面",ui.return_home,Rect2(108,613,266,73))
  action(board,"RetryBattle","重试本关",ui.retry_current_battle,Rect2(400,613,266,73),true)
 else:
  action(board,"ReturnHome","返回主界面",ui.return_home,Rect2(223,612,328,78),true)

## 锻造层复用同一套木框，返回选牌时由 GameShell 恢复滚动位置。
static func forge_board(host: Control, title: String, width: int, back: Callable = Callable()) -> VBoxContainer:
 var layer = host.open_modal_layer()
 if back.is_valid(): layer.set_meta("back_action",back)
 var veil = ColorRect.new()
 veil.color = Color(0.06,0.025,0.012,0.76)
 layer.add_child(veil)
 veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var area = Rect2((1600-width)*.5,14,width,872)
 var board = picture(layer,load(ROOT+"panel.png"),area,"AdventureDialogFrame")
 text_box(board,title,Rect2(0,32,width,83),46,IVORY,true)
 var close = host.settings_view_component._close_button(host,title,back)
 place(board,close,Rect2(width-96,40,64,64))
 var content = host.column(8)
 place(board,content,Rect2(width*.09,159,width*.82,629))
 return content

static func forge_picker(host: Control) -> GridContainer:
 var body = forge_board(host,"营火锻造",1400)
 var guide = host.label("选择一张出战卡牌，预览升级效果",24,INK)
 guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 body.add_child(guide)
 var scroll = ScrollContainer.new()
 scroll.name = "AdventureCardScroll"
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 Art.scroll_skin(host,scroll)
 body.add_child(scroll)
 var grid = GridContainer.new()
 grid.columns = 4
 grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",8)
 scroll.add_child(grid)
 return grid

