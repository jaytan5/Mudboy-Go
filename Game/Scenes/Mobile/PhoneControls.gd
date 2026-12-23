extends Node
## 轻点、沿牌列浏览和拖动瞄准共用一副手牌，结算仍交给 GameShell。
const Layout = preload("res://Game/Scenes/Mobile/PhoneBattleLayout.gd")
const Art = preload("res://Game/Scenes/UI/AfterBattle.gd")
const Phone = preload("res://Game/Scenes/Mobile/PhoneUI.gd")
var ui
var board
var hand
var s:Dictionary
var selected := -1
var first := -1
var origin:Vector2
var dragging := false
var preview:Control
var toast:Label
var aim:Line2D

func setup(host,canvas):
 name="PhoneControls"
 ui=host
 board=canvas
 s=ui.game.s
 hand=board.get_node("HandScroll")
 hand.bottom_clearance = 54.0
 board.get_node("BattleRecordWindow").hide()
 board.get_node("HandInfo").hide()
 var layout = Layout.new(board)
 layout.header(log_book)
 layout.actions()
 layout.hero()
 toast=Art.text_box(board,"",Rect2(353,836,970,57),28,Art.IVORY,true)
 toast.name="TouchHint"
 toast.z_index=48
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
   layout.enemy_panel(enemy,i)
   var effects=enemy.get_node("EnemyStatuses%d"%i)
   effects.set_meta("full_text",effects.text)
   if not effects.text.is_empty():
    # 状态放在脚边，给血条和抬起的手牌留出空隙。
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
    effects.position=Vector2(-2,166)
    effects.z_index=2
    effects.size=Vector2(244,32)
   var token=enemy.get_node("ExistingEnemyRepresentation")
   var art=enemy_portrait(s.enemies[i].name)
   if art:
    token.hide()
    var sprite = Art.picture(enemy,art,Rect2(0,-5,240,230),"MobileEnemy",true)
    sprite.flip_h=s.enemies[i].name=="王座右卫"
    enemy.move_child(sprite,token.get_index()+1)
    if s.enemies[i].name=="王座右卫": enemy.get_node("MobileEnemy").modulate=Color("d7efff")
 default_tip()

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

func default_tip():
 if s.hand.is_empty():
  toast.text="手牌已用尽，可以结束回合"
 elif s.hand.size()>5:
  toast.text="滑动选牌　◆　拖动出牌　·　手牌 %d 张" % s.hand.size()
 else:
  toast.text="轻点看牌　◆　拖动出牌"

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

func _input(event: InputEvent) -> void:
 # 桌面手机预览允许鼠标悬停。触屏和已点选的牌由手势驱动。
 if not event is InputEventMouseMotion or event.device != 0: return
 if selected < 0 and ui.touch.finger < 0 and hand.enabled():
  hand.set_hover(hand.hit_card(event.position))

func begin_at(pt)->bool:
 if not hand.enabled(): return true
 first=hand.hit_card(pt,true)
 origin=pt
 dragging=false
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
 hand.set_hover(index)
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
     var badge=Art.text_box(highlight,"预计 -%d"%loss,Rect2(87,106,147,52),29,Art.IVORY,true)
     badge.name="DamageEstimate"
     badge.add_theme_stylebox_override("normal",ui.box(Color("9c3426f5"),Art.GOLD,15,2))
     badge.z_index=6
 preview=Panel.new()
 preview.name="SelectedCardInfo"
 preview.z_index=42
 preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 preview.add_theme_stylebox_override("panel",ui.box(Color("ffedcffa"),Color("c4883c"),27,2))
 # 说明靠左，保持主角和所有可选目标完整可见。
 Art.place(board,preview,Rect2(12,98,318,400))
 var description = ui.Data.describe(data).replace("能力 · 生效后本场移出","生效后本场移出")
 var label=Art.text_box(preview,description,Rect2(17,92,284,226),32 if ui.settings.large_text else 28,Art.INK,false,true)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var font=label.get_theme_font_size("font_size")
 while font>20 and label.get_minimum_size().y>226:
  font-=1
  label.add_theme_font_size_override("font_size",font)
 var body_height=maxf(52,label.get_minimum_size().y)
 label.size=Vector2(284,body_height)
 var action_y=body_height+100
 var with_cast=playable and not targeted
 preview.size.y=action_y+(100 if with_cast else 62)
 Art.text_box(preview,"%s  ·  %s 能量"%[data.kind,ui.Data.cost_text(data)],Rect2(10,6,298,37),24,Art.INK)
 Art.text_box(preview,data.name,Rect2(8,39,302,49),33,Art.RED)
 if not playable:
  var reason="能量不足" if s.energy<ui.game.energy_cost(data) else "当前没有符合条件的目标"
  Art.text_box(preview,reason,Rect2(8,action_y,302,48),25,Art.RED)
  toast.text=reason+"　·　轻点其他手牌或空白处"
 elif targeted:
  Art.text_box(preview,"轻点发光的敌人",Rect2(8,action_y,302,48),28,Art.RED)
  toast.text="选择目标　·　轻点空白处取消"
 else:
  var cast=Phone.button(ui,"打出",cast_selected,"Cast",true,266,90)
  Art.place(preview,cast,Rect2(26,action_y,266,90))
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

func motion(pt):
 if first<0 or selected<0: return
 if not dragging:
  var delta = (pt - origin) / ui.scale.x
  if delta.length()<30: return
  # 横向浏览使用原始槽位，避免已放大的牌拦住相邻手牌。
  if hit(hand, pt) and absf(delta.x)>absf(delta.y)*1.25:
   var next = hand.hit_slot(pt)
   if next >= 0 and next != selected:
    choose(next)
    origin = pt
   return
  dragging=true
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
 hand.set_hover(-1)
 selected=-1
 if is_instance_valid(preview):
  preview.hide()
  preview.queue_free()
  preview=null
 hand.clear_targets()
 aim.clear_points()
 default_tip()
