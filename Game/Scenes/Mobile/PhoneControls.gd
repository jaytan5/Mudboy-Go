extends Node
## Touch selection, aiming and horizontal paging. The combat transaction stays in GameShell.
const Art = preload("res://Game/Scenes/UI/AfterBattle.gd")
const Phone = preload("res://Game/Scenes/Mobile/PhoneUI.gd")
var ui
var board
var hand
var s:Dictionary
var selected := -1
var first := -1
var page := 0
var origin:Vector2
var dragging := false
var swiping := false
var preview:Control
var toast:Label
var aim:Line2D
var page_button
var status

func setup(host,canvas):
 name="PhoneControls"
 ui=host
 board=canvas
 s=ui.game.s
 hand=board.get_node("HandScroll")
 board.get_node("BattleRecordWindow").hide()
 for key in ["DrawPile","DiscardPile","ExhaustPile"]: board.get_node("BattleActions/"+key).hide()
 board.get_node("HandInfo").hide()
 rail("PhoneLog","战斗记录",log_book,125)
 rail("PhonePiles","查看牌堆",piles,542)
 page_button=rail("PhoneHand","全部手牌",page_or_hand,646)
 status=Control.new()
 status.name="StatusTap"
 status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 board.add_child(status)
 var info=Button.new()
 info.name="PlayerDetails"
 info.flat=true
 info.focus_mode=Control.FOCUS_NONE
 info.pressed.connect(board.get_parent().show_character_status)
 Art.place(status,info,Rect2(20,633,302,116))
 var potion=board.get_node("HeroPanel/BattlePotion/UsePotion")
 potion.custom_minimum_size.y=116
 potion.position.y-=16
 var gear=board.get_node("SettingsButton")
 gear.position=Vector2(1478,0)
 gear.size=Vector2(122,120)
 board.get_node("BattleActions/EndTurn").position.y=241
 toast=Art.text_box(board,"",Rect2(353,816,970,72),30,Art.IVORY,true)
 toast.name="TouchHint"
 toast.z_index=48
 toast.add_theme_stylebox_override("normal",ui.box(Color("532e19ee"),Art.GOLD,24,2))
 aim=Line2D.new()
 aim.z_index=56
 aim.default_color=Color("ffec94")
 aim.width=9
 aim.antialiased=true
 aim.end_cap_mode=Line2D.LINE_CAP_ROUND
 board.add_child(aim)
 for i in range(s.enemies.size()):
  var enemy=board.find_child("EnemyPanel%d"%i,true,false)
  if enemy:
   var effects=enemy.get_node("EnemyStatuses%d"%i)
   effects.set_meta("full_text",effects.text)
   if not effects.text.is_empty():
    # Leave a narrow strip between the health bar and hand. Full values are in status.
    var parts=effects.text.split(" · ")
    var shown=mini(parts.size(),3)
    var font=effects.get_theme_font("font")
    var limit=238.0
    while shown>0:
     var line="  ".join(parts.slice(0,shown))
     if shown<parts.size(): line+="  +%d"%(parts.size()-shown)
     if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=limit or shown==1:
      effects.text=line
      break
     shown-=1
    effects.clip_text=true
    effects.add_theme_font_size_override("font_size",21)
    effects.add_theme_stylebox_override("normal",ui.box(Color("542916ef"),Art.GOLD,11,0))
    effects.position=Vector2(-2,299)
    effects.size=Vector2(244,32)
   var token=enemy.get_node("ExistingEnemyRepresentation")
   var art=enemy_portrait(s.enemies[i].name)
   if art:
    token.hide()
    Art.picture(enemy,art,Rect2(15,10,210,192),"MobileEnemy",true).flip_h=s.enemies[i].name=="王座右卫"
    if s.enemies[i].name=="王座右卫": enemy.get_node("MobileEnemy").modulate=Color("d7efff")
 refresh.call_deferred()

const ENEMIES=["苔原游荡者","荆棘斥候","孢子幼体","腐根守望者","矿道看守","铁城卫兵","巡夜弩手","铁狱监军","血砂掠夺者","赤刃祭司","血誓卫士","血誓将军","余烬近卫","灰烬猎手","王座左卫","余烬之王"]
# The atlas gutters vary slightly by row.
const CUTS=[[0,310,626,921,1254],[0,320,614,925,1254],[0,314,616,919,1254],[0,309,604,909,1254]]
const ROWS=[0,299,618,923,1254]

func enemy_portrait(title:String) -> AtlasTexture:
 var index=ENEMIES.find("王座左卫" if title=="王座右卫" else title)
 if index<0: return null
 var row=index>>2
 var col=index%4
 var x=CUTS[row]
 var art=AtlasTexture.new()
 art.atlas=load("res://Game/Assets/Characters/PhoneEnemies.png")
 art.region=Rect2(x[col],ROWS[row],x[col+1]-x[col],ROWS[row+1]-ROWS[row])
 art.filter_clip=true
 return art

func rail(key,copy,callback,y):
 var b=Phone.button(ui,copy,callback,key,false,252,104)
 Art.place(board,b,Rect2(1337,y,252,104))
 b.z_index=18
 return b

func refresh():
 page=clampi(page,0,maxi(0,ceili(s.hand.size()/5.0)-1))
 var count=mini(5,s.hand.size()-page*5)
 for i in range(s.hand.size()):
  var card=hand.cards.get_child(i)
  card.visible=i>=page*5 and i<page*5+count
  if not card.visible: continue
  if hand.tweens.has(i): hand.tweens[i].kill()
  card.get_node("CardArtwork").compact_hand()
  card.rotation=0
  card.scale=Vector2.ONE
  card.position=Vector2((1000-count*196)*.5+(i%5)*196+3,18)
  card.z_index=3
  if hand.slots.size()>i:
   hand.slots[i].position=card.position
   hand.slots[i].rotation=0
 page_button.caption_label.text=("下一页  1/2" if page==0 else "上一页  2/2") if s.hand.size()>5 else "手牌详情"
 default_tip()

func default_tip():
 toast.text="轻点看牌，再点目标或打出　·　也可直接拖牌" if s.hand.size()<=5 else "左右滑动翻页　·　手牌 %d/%d　·　第 %d 页" % [s.hand.size(),ui.Data.CONFIG.hand_limit,page+1]
 if s.hand.is_empty(): toast.text="手牌已用尽，可以结束回合"

func page_or_hand():
 clear_choice()
 if s.hand.size()>5:
  page=1-page
  refresh()
 else: ui.show_pile("当前手牌",s.hand)

func piles():
 var body=ui.ADVENTURE_UI.begin(ui,"查看牌堆",Vector2(1050,620))
 for item in [["抽牌堆",s.draw],["弃牌堆",s.discard],["本场移除",s.exhaust]]:
  body.add_child(Phone.button(ui,"%s　%d 张"%[item[0],item[1].size()],ui.show_pile.bind(item[0],item[1]),"Pile_"+item[0],false,800,114))

func log_book():
 var body=ui.ADVENTURE_UI.begin(ui,"战斗记录",Vector2(1240,800))
 var paper=ui.ADVENTURE_UI.paper(ui)
 paper.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_child(paper)
 var scroll=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 paper.add_child(scroll)
 var lines=s.log.slice(maxi(0,s.log.size()-35))
 lines.reverse()
 scroll.add_child(ui.paragraph("\n\n".join(lines),34 if ui.settings.large_text else 30,Art.INK))

func hit(node:Control,point:Vector2)->bool:
 return node.is_visible_in_tree() and Rect2(Vector2.ZERO,node.size).has_point(node.get_global_transform_with_canvas().affine_inverse()*point)

func index_at(pt):
 for i in range(s.hand.size()):
  if hit(hand.cards.get_child(i),pt): return i
 return -1

func begin_at(pt)->bool:
 if not hand.enabled(): return true
 first=index_at(pt)
 origin=pt
 dragging=false
 swiping=false
 if first>=0:
  choose(first)
  return true
 if selected>=0:
  if preview and preview.has_node("Cast") and hit(preview.get_node("Cast"),pt): return false
  if hit(board.get_node("Battlefield"),pt): return true
  clear_choice()
 return false

func choose(index):
 clear_choice()
 selected=index
 var data=ui.Data.card(s.hand[index])
 var node=hand.cards.get_child(index)
 node.position.y-=28
 node.z_index=40
 var targeted=data.get("target",false)
 var playable=false
 for i in range(s.enemies.size()):
  if hand.legal_target(index,i):
   playable=true
   if targeted:
    var highlight=hand.overlay_for(board.find_child("EnemyPanel%d"%i,true,false))
    hand.target_overlays[i]=highlight
    if data.has("damage") and not data.has("self_damage"):
     var e=s.enemies[i]
     var base=int(data.damage)+s.strength+(s.block if data.get("block_damage",false) else 0)
     base+=ui.game.total_thorns()*int(data.get("thorns_attack",0))
     base+=mini(e.poison,int(data.get("poison_damage_cap",0)))
     if e.vulnerable>0: base=ceili(base*1.3)
     var loss=clampi(base*int(data.get("hits",1))-e.block,0,e.hp)
     var badge=Art.text_box(highlight,"预计 -%d"%loss,Rect2(91,145,147,52),29,Art.IVORY,true)
     badge.name="DamageEstimate"
     badge.add_theme_stylebox_override("normal",ui.box(Color("9c3426f5"),Art.GOLD,15,2))
     badge.z_index=6
 preview=Panel.new()
 preview.name="SelectedCardInfo"
 preview.z_index=42
 preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 preview.add_theme_stylebox_override("panel",ui.box(Color("ffedcffa"),Color("c4883c"),27,2))
 Art.place(board,preview,Rect2(24,101,548,390))
 Art.text_box(preview,"%s  ·  %s 能量"%[data.name,ui.Data.cost_text(data)],Rect2(14,10,520,62),36,Art.RED)
 var text=ui.Data.describe(data)
 var label=Art.text_box(preview,text,Rect2(24,76,500,192),36 if ui.settings.large_text else 32,Art.INK,false,true)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var font=label.get_theme_font_size("font_size")
 while font>23 and label.get_minimum_size().y>198:
  font-=1
  label.add_theme_font_size_override("font_size",font)
 label.size=Vector2(500,192)
 if not playable:
  var reason="能量不足" if s.energy<ui.game.energy_cost(data) else "当前没有符合条件的目标"
  Art.text_box(preview,reason,Rect2(14,275,520,86),32,Art.RED)
  toast.text=reason+"　·　轻点其他手牌或空白处"
 elif targeted:
  Art.text_box(preview,"轻点发光的敌人",Rect2(14,275,520,86),34,Art.RED)
  toast.text="选择目标　·　轻点空白处取消"
 else:
  var cast=Phone.button(ui,"打出",cast_selected,"Cast",true,300,110)
  Art.place(preview,cast,Rect2(124,269,300,110))
  toast.text="轻点「打出」或拖入战场　·　点空白处取消"

func cast_selected():
 submit(-1)

func submit(target:int):
 var idx=selected
 if idx<0 or ui.busy or is_instance_valid(ui.modal): return
 var actual=target if target>=0 else int(s.target)
 if not ui.game.can_play_on(idx,actual): return
 clear_choice()
 ui.settings.pulse()
 ui.play_card(idx,target)

func motion(pt,delta):
 if first<0 or selected<0: return
 if not dragging and not swiping:
  if delta.length()<30: return
  swiping = s.hand.size()>5 and absf(delta.x)>absf(delta.y)*1.25
  dragging=not swiping
 if swiping: return
 if is_instance_valid(preview): preview.hide()
 var node=hand.cards.get_child(selected)
 var inverse=board.get_global_transform_with_canvas().affine_inverse()
 var dst=inverse*pt
 var from=inverse*node.get_global_rect().get_center()
 aim.points=PackedVector2Array([from,Vector2((from.x+dst.x)*.5,minf(from.y,dst.y)-60),dst])
 var legal=hand.valid_drop(selected,pt)
 aim.default_color=Color("fff594") if legal else Color("f79870")
 toast.text="松手出牌" if legal else "拖到有效目标　·　移回手牌取消"

func release_at(pt):
 if not hand.enabled() or selected<0:
  clear_choice()
  return
 if swiping:
  var dx=pt.x-origin.x
  if absf(dx)>65*ui.scale.x:
   page=1 if dx<0 else 0
   clear_choice()
   refresh()
  return
 if first>=0 and not dragging: return
 var targeted=ui.Data.card(s.hand[selected]).get("target",false)
 var target=hand.drop_target(selected,pt) if targeted else -1
 if (targeted and target>=0) or (not targeted and dragging and hand.valid_drop(selected,pt)):
  submit(target)
 else:
  clear_choice()
  if dragging: toast.text="已取消出牌　·　轻点手牌查看详情"

func clear_choice():
 if not is_inside_tree(): return
 if selected>=0 and selected<hand.cards.get_child_count():
  var card=hand.cards.get_child(selected)
  card.position.y=18
  card.z_index=3
 selected=-1
 if is_instance_valid(preview):
  preview.hide()
  preview.queue_free()
  preview=null
 hand.clear_targets()
 aim.clear_points()
 default_tip()
