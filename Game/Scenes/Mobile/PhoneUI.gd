extends RefCounted
const Art = preload("res://Game/Scenes/UI/AdventureUI.gd")
const Data = preload("res://Game/Scripts/CardSystem/CardCatalog.gd")

static func button(ui, label: String, action: Callable, key: String, primary=false, w=330, h=106) -> TextureButton:
 var node = Art.button(ui,label,action,primary,Vector2(w,h))
 node.name = key
 node.caption_label.add_theme_font_size_override("font_size",min(36,int(w*.79/max(1,label.length()))))
 return node

static func pile_grid(ui, current: String) -> GridContainer:
 var body = Art.begin(ui, current, Vector2(1430,842))
 # 堆名和数量直接做成页签，代替通用弹窗的标题行。
 var heading = body.get_child(0)
 body.remove_child(heading)
 heading.queue_free()
 var tabs = ui.row(14)
 body.add_child(tabs)
 var state = ui.game.s
 for entry in [["抽牌堆",state.draw,"Draw"],["弃牌堆",state.discard,"Discard"],["本场移除",state.exhaust,"Exhaust"]]:
  var tab = button(ui,"%s  %d" % [entry[0],entry[1].size()],ui.show_pile.bind(entry[0],entry[1]),"PileTab"+entry[2],current==entry[0],280,96)
  tab.caption_label.add_theme_font_size_override("font_size",32)
  tabs.add_child(tab)
 ui.spacer(tabs)
 tabs.add_child(button(ui,"回战斗",ui.close_modal,"ClosePiles",false,240,96))
 var paper = Art.paper(ui,14)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var scroll = ScrollContainer.new()
 scroll.name = "AdventureCardScroll"
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 Art.scroll_skin(ui,scroll)
 paper.add_child(scroll)
 var grid = GridContainer.new()
 grid.columns = 6
 grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation",12)
 grid.add_theme_constant_override("v_separation",12)
 scroll.add_child(grid)
 return grid

static func menu(ui):
 var body = Art.begin(ui,"冒险菜单",Vector2(1230,666))
 ui.modal.name = "PhoneMenu"
 var grid = GridContainer.new()
 grid.columns = 3
 grid.add_theme_constant_override("h_separation",24)
 grid.add_theme_constant_override("v_separation",20)
 grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 for item in [["卡组",ui.show_deck_manager],["图鉴",ui.show_catalog],["玩法",ui.show_help],["地图",ui.open_map],["设置",ui.show_settings],["保存",ui.manual_save]]:
  grid.add_child(button(ui,item[0],item[1],"Menu_"+item[0],false,352,123))
 var paper = Art.paper(ui,24)
 paper.add_child(grid)
 body.add_child(paper)
 body.add_child(ui.label("每次操作后自动保存。返回主界面可以继续本次冒险。",28,Art.PAPER))
 var row = ui.row(32)
 row.alignment = BoxContainer.ALIGNMENT_CENTER
 row.add_child(button(ui,"返回主界面",ui.return_home,"PhoneHome",false,422,120))
 row.add_child(button(ui,"继续游戏",ui.close_modal,"Resume",true,422,120))
 body.add_child(row)

static func details(ui,id:String,action_name:String,action:Callable,back:Callable=Callable(),compare=false):
 var card = Data.card(id)
 var body = Art.begin(ui,card.name + "　·　" + Data.cost_text(card) + " 能量",Vector2(1420,836),Art.CARD_ICON,back)
 ui.modal.name = "MobileCardDetails"
 var paper = Art.paper(ui,22)
 paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var row = ui.row(32)
 paper.add_child(row)
 var face = ui.card_view(id,func():pass)
 face.custom_minimum_size = Vector2(310,462)
 face.mouse_filter=Control.MOUSE_FILTER_IGNORE
 row.add_child(face)
 var scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 Art.scroll_skin(ui,scroll)
 row.add_child(scroll)
 var text = ui.column(12)
 text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(text)
 var font = 44 if ui.settings.large_text else 38
 text.add_child(Art.heading(ui,"当前效果" if compare else card.kind+"  ·  "+("通用" if card.route=="neutral" else Data.ROUTES[card.route].name),33))
 text.add_child(ui.paragraph(Data.describe(card),font,Art.WOOD))
 if not card.upgraded and (compare or action_name.contains("购买") or action_name=="领取卡牌"):
  var upgraded = Data.card(id+"+")
  text.add_child(Art.divider(ui))
  text.add_child(Art.heading(ui,"升级后　·　"+Data.cost_text(upgraded)+" 能量",33))
  text.add_child(ui.paragraph(Data.describe(upgraded),font,Art.WOOD))
 var buttons = ui.row(28)
 buttons.alignment = BoxContainer.ALIGNMENT_CENTER
 var leave = back if back.is_valid() else ui.close_modal
 buttons.add_child(button(ui,"返回",leave,"DetailBack",false,320,120))
 if action.is_valid():
  buttons.add_child(button(ui,action_name,action,"ConfirmCardAction",true,550,120))
 elif compare:
  buttons.add_child(button(ui,"查看插画",ui.show_card_illustration.bind(id),"ViewCardIllustration",true,425,120))
 elif not action_name.is_empty():
  buttons.add_child(ui.label(action_name,30,Art.PAPER))
 body.add_child(buttons)

static func settings(ui):
 var body = Art.begin(ui,"声音与显示",Vector2(1380,730))
 ui.modal.name = "PhoneSettings"
 var paper = Art.paper(ui,22)
 body.add_child(paper)
 var settings = ui.settings
 var rows = ui.column(10)
 paper.add_child(rows)
 for pair in [["总音量","master"],["背景音乐","music"],["音效","effects"]]:
  var row = ui.row(24)
  var label = ui.label(pair[0],31,Art.WOOD)
  label.custom_minimum_size.x=180
  label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  row.add_child(label)
  var slider = HSlider.new()
  slider.name="Volume_"+pair[1]
  slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  slider.custom_minimum_size.y=76
  slider.max_value=100
  slider.step=1
  slider.value=round(settings.get(pair[1]+"_volume")*100)
  var rail=ui.box(Color("744224"),Art.GOLD,10,8)
  slider.add_theme_stylebox_override("slider",rail)
  for state in ["grabber_area","grabber_area_highlight"]: slider.add_theme_stylebox_override(state,ui.box(Art.GOLD,Art.RED,10,8))
  for state in ["grabber","grabber_highlight"]: slider.add_theme_icon_override(state,ui.settings_view_component.SLIDER_KNOB)
  row.add_child(slider)
  var amount = Art.heading(ui,str(int(slider.value))+"%",30)
  amount.custom_minimum_size.x=110
  amount.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  row.add_child(amount)
  slider.value_changed.connect(func(v):
   amount.text=str(int(v))+"%"
   settings.set(pair[1]+"_volume",v/100.0)
   settings.apply_audio())
  slider.drag_ended.connect(func(_changed): settings.save_settings())
  rows.add_child(row)
 var options = ui.row(14)
 options.alignment=BoxContainer.ALIGNMENT_CENTER
 for item in [["画质  "+["省电","标准","高清"][settings.quality],"quality"],["帧率  "+str(settings.frame_limit),"frame_limit"],["文字  "+("大" if settings.large_text else "标准"),"large_text"],["振动  "+("开" if settings.haptics else "关"),"haptics"]]:
  options.add_child(button(ui,item[0],toggle.bind(ui,item[1]),item[1],false,292,110))
 rows.add_child(options)
 rows.add_child(Art.note(ui,"省电使用静态标题与立绘，标准和高清提供不同精度的 3D 展示。",26))
 var links=ui.row(18)
 links.alignment=BoxContainer.ALIGNMENT_CENTER
 links.add_child(button(ui,"主角展示",ui.settings_view_component._show_hero.bind(ui,ui.show_settings),"SettingsHeroShowcase",false,364,108))
 links.add_child(button(ui,"版权说明",ui.settings_view_component.show_legal_details.bind(ui),"Credits",false,320,108))
 links.add_child(button(ui,"完成",ui.close_modal,"DoneSettings",true,310,108))
 body.add_child(links)

static func toggle(ui,key):
 var s=ui.settings
 match key:
  "quality":
   s.quality=(s.quality+1)%3
   if s.quality==0: s.frame_limit=30
  "frame_limit": s.frame_limit=60 if s.frame_limit==30 else 30
  "large_text":
   s.large_text = not s.large_text
   for face in ui.find_children("CardArtwork","Control",true,false):
    face.set_mobile_text(s.large_text)
  "haptics": s.haptics=not s.haptics
 s.apply_mobile()
 s.save_settings()
 ui.home_view_component.update_background(ui,ui.screen in ["home","title"])
 settings(ui)
