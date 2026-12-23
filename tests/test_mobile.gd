extends SceneTree
## Run in a fresh test profile with -- --phone-preview
class Preview:
 extends "res://Game/Scenes/UI/GameShell.gd"
 var checkpoint := "user://phone-check-%d.json"%Time.get_ticks_usec()
 func persist():
  if not game.s.is_empty(): assert(game.save_run(checkpoint)==OK)
 func restored():
  var loaded=Run.new()
  if loaded.load_run(checkpoint): return loaded.s
  return {}
var ui
var g
var checked:=0
var failed:=0
func _initialize():
 call_deferred("run")
func check(ok:bool,what:String):
 checked+=1
 if not ok:
  failed+=1
  printerr("FAIL: ",what)
func find(key):
 return ui.find_child(key,true,false)
func center(key):
 var node=find(key)
 check(is_instance_valid(node),key)
 if not node:return Vector2.ZERO
 return node.get_global_rect().get_center()
func wait_frames():
 for i in 4:await process_frame
func photo(key):
 await create_timer(.23).timeout
 check(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP,key+" keep")
 check(ui.get_global_rect().is_equal_approx(Rect2(0,0,1600,900)),key+" canvas")
 if ui.modal:
  for node in ui.modal.find_children("*","BaseButton",true,false):
   if node.is_visible_in_tree() and not node.find_parent("*Scroll*"):
    check(ui.get_global_rect().grow(2).encloses(node.get_global_rect()),key+" bounds "+node.name)
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  var frame=root.get_texture().get_image()
  check(frame.save_png("res://test-results/mobile/"+key+".png")==OK,key)
 print("PHOTO ",key," ",root.size," ui=",ui.get_global_rect()," texMiB=",round(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576))
func send(pt,kind,id=0):
 var e
 if kind=="move":
  e=InputEventScreenDrag.new()
 else:
  e=InputEventScreenTouch.new()
  e.pressed=kind=="down"
  e.canceled=kind=="cancel"
 e.position=root.get_final_transform()*pt
 e.index=id
 Input.parse_input_event(e)
 await wait_frames()
func tap(pt):
 await send(pt,"down")
 await send(pt,"up")
 await wait_frames()
func press(key):
 await tap(center(key))
func battle(count):
 g.new_run("venom",124)
 g.s.stage=2
 g.start_battle()
 g.s.hp=43
 g.s.strength=2
 g.s.potions=1
 g.s.hand=["strike","guard","sting","expose","quick","strike","guard","sting","expose","quick"].slice(0,count)
 ui.screen="run"
 ui.render()
 await wait_frames()
func run():
 if not "--phone-preview" in OS.get_cmdline_user_args():
  quit(1)
  return
 if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute("res://test-results/mobile")
 root.size=Vector2i(1600,900)
 ui=Preview.new()
 root.add_child(ui)
 g=ui.game
 ui.battle_animator.speed_scale=6
 await wait_frames()
 var safe=ui.Mobile.content_rect(Vector2(2400,1080),Rect2(94,0,2306,1080))
 check(safe==Rect2(0,0,1600,900),"side cutout in bars")
 var inset=ui.Mobile.content_rect(Vector2(1920,1080),Rect2(96,0,1824,1080))
 check(inset.position.x>=79 and is_equal_approx(inset.size.aspect(),16.0/9),"cutout inside content")
 await tap(Vector2(-30,405))
 check(ui.screen=="title","bar cannot open title")
 await photo("title")
 await tap(center("TitlePrompt"))
 check(ui.screen=="home","only open home")
 await photo("home")
 await press("HomeNew")
 check(ui.screen=="routes","routes")
 await photo("talent")
 await press("ConfirmRoute")
 await create_timer(.6).timeout
 await photo("map")
 await battle(5)
 check(find("MobileEnemy")!=null,"enemy portraits")
 check(find("SettingsButton").has_node("PhoneGear"),"use the round menu gear")
 for pair in [["StageIcon","StageCaption"],["DifficultyIcon","DifficultyCaption"],["RouteIcon","RouteCaption"]]:
  var icon=find(pair[0]).get_global_rect()
  var caption=find(pair[1])
  var text_area=caption.get_global_rect()
  check(icon.end.x<=text_area.position.x and absf(icon.get_center().y-text_area.get_center().y)<1, "aligned header "+pair[1])
  check(caption.get_theme_font_size("font_size")>=30 and icon.size.x>=44, "readable header "+pair[1])
 for id in ui.Data.CARDS:
  for suffix in ["","+"]:
   var data=ui.Data.card(id+suffix)
   var view = ui.card_view(id+suffix, func(): pass)
   var face = view.get_node("CardArtwork")
   var design = face.design
   check(design.get_node("CardDescription").text != data.kind, "summary "+id+suffix)
   check(design.get_node("CardCost").text == ui.Data.cost_text(data), "paper corner cost "+id+suffix)
   check(design.get_node("CardTitle").text + ("+" if design.has_node("CardUpgrade") else "") == data.name, "mobile title "+id+suffix)
   check(design.get_node("CardShell").texture == face.PHONE_FRAME, "phone frame "+id+suffix)
   check(design.has_node("CardEffect2") == (face.mobile_rows.size()>1), "second line "+id+suffix)
   check(design.has_node("CardHint") == (face.mobile_rows.size()>2), "more effects "+id+suffix)
   if data.id == "polymath+":
    check(design.get_node("CardHint").text == "另有 3 项", "all extra effects accounted for")
   if data.id == "stockpile+":
    check(design.get_node("CardDescriptionValue").text == "+1" and design.get_node("CardEffect2Value").text == "+X", "current and stored energy")
   if data.id == "triple+":
    check(design.get_node("CardDescriptionValue").text == "6×4", "upgraded multi-hit")
   if data.id == "sting":
    check(design.get_node("CardDescriptionValue").text == "3" and design.get_node("CardEffect2Value").text == "+3", "damage and poison")
   for large in [false,true]:
    face.set_mobile_text(large)
    for label in face.design.get_children():
     if label.name.begins_with("CardDescription") or label.name.begins_with("CardEffect"):
      check(Rect2(18,160,154,107).encloses(label.get_rect()), "effect bounds "+id+suffix+" "+str(label.name)+" "+str(label.get_rect()))
     if not label is Label: continue
     var points = label.get_theme_font_size("font_size")
     var width = label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
     check(width <= label.size.x, "phone text fits " + id + suffix + " " + label.text)
     check(label.get_line_height() <= label.size.y, "phone line height "+id+suffix+" "+label.text)
   view.free()
 for stage in range(1,13):
  for e in ui.Data.encounter(stage):
   check(find("PhoneControls").enemy_portrait(e.name)!=null,"portrait "+e.name)
 await photo("battle")
 var hand = find("HandScroll")
 var left = find("HandCard0")
 var middle = find("HandCard2")
 var right = find("HandCard4")
 check(left.rotation < 0 and right.rotation > 0 and left.position.y > middle.position.y, "fan at rest")
 var middle_slot = middle.position
 var neighbor_slot = find("HandCard1").position
 await send(center("HandCard0"),"down")
 await send(center("HandCard2"),"move")
 await create_timer(.24).timeout
 check(find("PhoneControls").selected == 2 and hand.hovered == 2, "slide to browse five cards")
 check(middle.scale.x > 1 and middle.position.y < middle_slot.y and is_zero_approx(middle.rotation), "lift selected card")
 check(find("HandCard1").position.x < neighbor_slot.x and middle.z_index > right.z_index, "neighbors make room")
 check(middle.get_global_rect().position.y >= find("EnemyPanel0").get_global_rect().end.y - 1, "enemy health stays visible")
 await send(center("HandCard2"),"cancel")
 await create_timer(.24).timeout
 check(middle.position.is_equal_approx(middle_slot) and middle.scale.is_equal_approx(Vector2.ONE) and g.s.played == 0, "cancel restores fan")
 await send(center("HandCard0"),"down")
 await send(center("EnemyPanel1"),"move")
 check(find("PhoneControls").dragging and hand.hovered == 0, "diagonal drag targets distant enemy")
 await send(center("EnemyPanel1"),"cancel")
 var initial=center("HandCard0")
 await send(initial,"down")
 await send(center("EnemyPanel0"),"down",1)
 await send(center("EnemyPanel0"),"up",1)
 ui._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 await send(center("EnemyPanel0"),"up")
 ui._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(g.s.played==0 and find("PhoneControls").selected<0,"pause and second finger cancel the gesture")
 await press("HandCard0")
 check(find("SelectedCardInfo")!=null and g.s.played==0,"inspect before playing")
 check(find("DamageEstimate") and find("DamageEstimate").text=="预计 -9","noncritical damage")
 await photo("aim")
 # Inject both edges in this frame so even accelerated animations are unfinished.
 for state in [true,false]:
  var event=InputEventScreenTouch.new()
  event.pressed=state
  event.position=center("EnemyPanel0")
  root.push_input(event,true)
 check(ui.busy,"pause exactly during animation")
 ui._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var before=ui.restored()
 check(before.get("played",-1)==0 and before.get("energy",-1)==3,"background during animation")
 ui._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await create_timer(.7).timeout
 var after=ui.restored()
 check(after.get("played",-1)==1 and after.get("energy",-1)==2,"save after animation")
 check(g.s.played==1 and g.s.energy==2,"tap target once")
 await battle(5)
 var p=center("HandCard0")
 var enemy=center("EnemyPanel0")
 await send(p,"down")
 await send(enemy,"move")
 await send(enemy,"cancel")
 check(g.s.played==0 and not ui.busy and g.s.energy==3 and find("PhoneControls").selected<0,"cancel doesn't play")
 await send(p,"down")
 await send(enemy,"move")
 check(find("PhoneControls").dragging and find("PhoneControls").aim.points.size()==3,"native drag active")
 await photo("drag")
 check(find("PhoneControls").selected==0 and not find("SelectedCardInfo").visible,"drag hides preview")
 await send(enemy,"up")
 await create_timer(.7).timeout
 check(g.s.played==1,"drag")
 # 单页扇形只点露出的部分。叠牌时，牌心可能落在后一张的可见区域。
 for count in range(6,11):
  await battle(count)
  hand = find("HandScroll")
  check(hand.slots.size() == count and hand.cards.get_child_count() == count, "one fan %d" % count)
  check(find("HandCard0").rotation < 0 and hand.cards.get_child(-1).rotation > 0, "fan edges %d" % count)
  for i in range(count):
   var node = hand.cards.get_child(i)
   var point = node.get_global_transform_with_canvas() * Vector2(42,140)
   check(node.is_visible_in_tree() and hand.hit_slot(point)==i, "exposed card %d/%d" % [i,count])
   if i < count-1:
    var group = node.get_node("CardArtwork/CardDesign/FanSummary")
    check(group.visible and group.get_node("FanTitle").text.replace("\n","")==ui.Data.card(g.s.hand[i]).name.trim_suffix("+"), "full folded title")
 var fan_points = []
 for i in range(10): fan_points.append(hand.get_global_transform_with_canvas() * (hand.slots[i].position + Vector2(42,140)))
 await photo("ten")
 await send(fan_points[0],"down")
 for i in range(1,10):
  await send(fan_points[i],"move")
  check(find("PhoneControls").selected == i, "browse through card %d" % i)
 await send(fan_points[1],"move")
 await create_timer(.24).timeout
 var first_title = find("HandCard0").get_node("CardArtwork/CardDesign/FanSummary/FanTitle")
 var bottom_right = first_title.get_global_transform_with_canvas() * Vector2(first_title.size.x-3,68)
 check(hand.hit_card(bottom_right,true)==0, "second card clears the first card's bottom line")
 await send(fan_points[6],"move")
 await send(fan_points[6],"up")
 await create_timer(.24).timeout
 check(find("PhoneControls").selected == 6 and g.s.played==0, "slide back, no accidental play")
 check(not find("HandCard6").get_node("CardArtwork/CardDesign/FanSummary").visible,"expanded guard")
 for node in hand.cards.get_children():
  var point = node.get_global_transform_with_canvas() * Vector2(36,140)
  check(hand.hit_card(point,true)==node.get_index(), "tap after fan spreads %d" % node.get_index())
 await photo("ten-selected")
 check(find("Cast")!=null,"guard cast")
 await press("Cast")
 await create_timer(.7).timeout
 check(g.s.block>0 and g.s.played==1,"guard once")
 await press("SettingsButton")
 await photo("menu")
 await press("Menu_玩法")
 await photo("help")
 await press("HelpLink_2")
 check(find("HelpReadingScroll").scroll_vertical>0,"scroll to rule section")
 ui.phone_back()
 await wait_frames()
 await press("SettingsButton")
 await press("Menu_设置")
 await photo("settings")
 var large=ui.settings.large_text
 await press("large_text")
 check(ui.settings.large_text!=large,"switch font")
 await press("large_text")
 await press("SettingsHeroShowcase")
 for i in 180:
  if find("SpinHero") and find("SpinHero").is_visible_in_tree(): break
  await process_frame
 check(find("SpinHero") and find("SpinHero").is_visible_in_tree(),"load mobile hero")
 await photo("hero")
 ui.phone_back()
 await wait_frames()
 check(find("DoneSettings")!=null,"return to settings")
 ui.phone_back()
 await wait_frames()
 await battle(5)
 for key in ["neutral","venom","bastion","fury"]:
  ui.show_catalog(key)
  await wait_frames()
 await photo("catalog")
 await press("CatalogTab_neutral")
 await wait_frames()
 ui.show_catalog_card("strike","neutral")
 await wait_frames()
 await press("ViewCardIllustration")
 check(find("FullIllustrationArtwork") and find("FullIllustrationArtwork").texture.get_width()==960,"960px card detail")
 ui.phone_back()
 await wait_frames()
 check(find("ViewCardIllustration")!=null,"back to catalog detail")
 ui.close_modal()
 await photo("closed")
 await press("PhoneLog")
 await photo("history")
 ui.phone_back()
 await wait_frames()
 check(not find("PhonePiles") and not find("PhoneHand"), "no extra hand or pile menu")
 for entry in [["DrawPile",g.s.draw],["DiscardPile",g.s.discard],["ExhaustPile",g.s.exhaust]]:
  var pile = find(entry[0])
  check(pile.is_visible_in_tree() and pile.get_node("PileCount").text==str(entry[1].size()), "live count "+entry[0])
  await press(entry[0])
  check(find("PileDialog")!=null, "direct pile "+entry[0])
  if entry[0]=="DrawPile":
   await photo("piles")
   await press("PileCard_0")
   check(find("MobileCardDetails")!=null,"inspect pile card")
   ui.phone_back()
   await wait_frames()
   await press("PileTabDiscard")
   check(find("PileDialog") and find("PileCard_0")==null, "switch to empty discard")
   await press("PileTabExhaust")
   await press("PileTabDraw")
   check(find("PileCard_0")!=null, "switch back to draw without leaving")
   await press("ClosePiles")
  else:
   ui.phone_back()
   await wait_frames()
  check(not is_instance_valid(ui.modal), "back to battle from "+entry[0])
 await press("BattleRelicFrame")
 check(find("RelicDialog")!=null,"top relic button")
 ui.phone_back()
 await wait_frames()
 ui.show_relics()
 await photo("held")
 ui.phone_back()
 await wait_frames()
 g.s.strength=0
 g.s.next_draw=2
 ui.render()
 await wait_frames()
 var details = find("PlayerDetails")
 for chip in details.find_children("*","Label",true,false):
  check(details.get_global_rect().encloses(chip.get_global_rect()), "status fits "+chip.text)
 g.s.strength=2
 for e in g.s.enemies:
  e.block=132
  e.poison=30
  e.vulnerable=2
  e.weak=2
  e.strength=5
 g.s.thorns=5
 g.s.barrier=2
 g.s.coating=8
 g.s.next_energy=4
 g.s.next_draw=2
 ui.render()
 await wait_frames()
 await photo("effects")
 var stats=find("EnemyStatuses0")
 check(stats.size.x<=244 and stats.get_meta("full_text").contains("力量"),"bounded status")
 await press("PlayerDetails")
 check(find("CharacterStatusDialog")!=null,"status details")
 await photo("stats")
 ui.phone_back()
 await wait_frames()
 for e in g.s.enemies:e.hp=0
 g.check_outcome()
 ui.render()
 await wait_frames()
 await photo("reward")
 await press("RewardCard_0")
 check(g.s.phase=="reward" and find("ConfirmCardAction")!=null,"preview reward")
 await photo("detail")
 await press("ConfirmCardAction")
 check(g.s.phase=="camp","claim")
 await photo("camp")
 var gold=g.s.gold
 await press("BuyCard_0")
 check(find("ConfirmCardAction")!=null and g.s.gold==gold,"confirm price tag")
 ui.phone_back()
 await wait_frames()
 await press("ShopCard_0")
 check(g.s.gold==gold and find("ConfirmCardAction")!=null,"no automatic purchase")
 await press("ConfirmCardAction")
 check(g.s.gold==gold-45,"purchase once")
 var saved=ui.restored()
 check(saved.get("gold",-1)==gold-45 and 0 in saved.get("shop_sold",[]),"restore purchase")
 await press("CampForge")
 await photo("forge")
 var pos=center("ForgeCard_5")
 await send(pos,"down")
 await send(pos-Vector2(0,225),"move")
 await send(pos-Vector2(0,225),"up")
 var list=find("AdventureCardScroll")
 check(list and list.scroll_vertical>150,"scroll across card")
 if list:
  list.scroll_vertical=0
  await wait_frames()
  await press("ForgeCard_0")
  await photo("upgrade")
  await press("ConfirmCardAction")
  check(g.s.camp_used,"forge")
 ui.close_modal()
 ui.show_deck_manager()
 await wait_frames()
 await photo("deck")
 await press("DeckCard0")
 await press("ConfirmCardAction")
 check(g.s.reserve.size()==1,"move into reserve")
 ui.close_modal()
 g.s.phase="relic"
 g.s.relic_choices=["fang","shell","spikes"]
 ui.render()
 await wait_frames()
 await photo("relics")
 await press("TakeRelic_0")
 await photo("relic")
 await press("ConfirmRelic")
 check("fang" in g.s.relics,"relic")
 await battle(5)
 g.s.hp=0
 g.check_outcome()
 ui.render()
 await wait_frames()
 check(find("ReturnHome")!=null,"defeat return")
 await photo("defeat")
 await battle(5)
 g.s.stage=12
 g.start_battle()
 ui.render()
 await wait_frames()
 await photo("boss")
 for e in g.s.enemies:e.hp=0
 g.check_outcome()
 ui.render()
 await wait_frames()
 check(g.s.phase=="victory" and find("ReturnHome")!=null,"victory return")
 await photo("victory")
 for dim in [Vector2i(1280,720),Vector2i(1560,720),Vector2i(1600,720),Vector2i(1000,750)]:
  root.size=dim
  await battle(5)
  await photo("battle"+str(dim.x))
  check(find("PhoneLog").get_global_rect().end.x <= find("SettingsButton").global_position.x and find("PhoneLog").get_global_rect().end.y <= 90, "battle log clear of gear and intent")
  check(ui.get_viewport_rect().size.is_equal_approx(Vector2(1600,900)),"viewport "+str(dim))
  if DisplayServer.get_name()!="headless":
   var xform=root.get_final_transform()
   var content=xform*Rect2(0,0,1600,900)
   check((content.get_center()-Vector2(dim)*.5).length()<=1,"bars centered "+str(dim))
   check(absf(content.size.y-content.size.x*9/16)<=1,"aspect "+str(dim))
   print("GEOMETRY ",dim," ",content)
   if dim.x>1280:
    await tap(Vector2(-25,500))
    check(find("PhoneControls").selected<0,"ignore game margin")
  await press("HandCard1")
  check(is_instance_valid(find("Cast")),"tap in "+str(dim))
  ui.phone_back()
  check(find("PhoneControls").selected<0,"back cancels")
 preload("res://Game/Scripts/SaveSystem/SaveSystem.gd").delete_save(ui.checkpoint)
 ui.queue_free()
 await create_timer(.4).timeout
 print("MOBILE ",checked," checks, ",failed," failed")
 quit(1 if failed else 0)
