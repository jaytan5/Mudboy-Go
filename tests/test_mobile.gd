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
 var artwork=find("CardArtwork")
 for id in ui.Data.CARDS:
  for suffix in ["","+"]:
   var data=ui.Data.card(id+suffix)
   var lines=artwork.hand_summary(data)
   check(not lines.is_empty() and lines[0]!=data.kind and lines.size()<=3,"summary "+id+suffix)
   var font=artwork.description.get_theme_font("font")
   var fs=92 if lines.size()==3 else 101
   for line in lines:
    check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=718,"fit "+line)
 for stage in range(1,13):
  for e in ui.Data.encounter(stage):
   check(find("PhoneControls").enemy_portrait(e.name)!=null,"portrait "+e.name)
 await photo("battle")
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
 await battle(10)
 await send(center("HandCard3"),"down")
 await send(center("HandCard1"),"move")
 await send(center("HandCard1"),"up")
 check(find("HandCard7").visible and not find("HandCard2").visible,"page two")
 await photo("ten")
 await press("HandCard6")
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
 await press("PhonePiles")
 await press("Pile_抽牌堆")
 await photo("piles")
 ui.phone_back()
 await wait_frames()
 ui.show_relics()
 await photo("held")
 ui.phone_back()
 await wait_frames()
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
  check(find("PhoneLog").position.x==1337,"fixed battle log")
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
