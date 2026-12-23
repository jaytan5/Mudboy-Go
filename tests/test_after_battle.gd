extends SceneTree
## Stateful, pointer-driven regression with deterministic screenshots. No player saves.
class PreviewShell:
 extends "res://Game/Scenes/UI/GameShell.gd"
 func persist() -> void:
  pass

const OUT = "res://test-results/afterbattle/"
var ui
var g
var errors = 0
var checks = 0

func _initialize():
 call_deferred("run")

func check(ok: bool, message: String):
 checks += 1
 if not ok:
  errors += 1
  printerr("FAIL: ",message)

func settle():
 for _frame in 6: await process_frame

func control(key):
 return ui.find_child(key,true,false)

func click(key):
 var node = control(key)
 check(is_instance_valid(node),key+" exists")
 if not is_instance_valid(node): return
 var pt = node.get_global_rect().get_center()
 var motion = InputEventMouseMotion.new()
 motion.position = pt
 root.push_input(motion,true)
 for state in [true,false]:
  var event = InputEventMouseButton.new()
  event.position = pt
  event.button_index = MOUSE_BUTTON_LEFT
  event.pressed = state
  root.push_input(event,true)
 await settle()

func capture(tag):
 var away = InputEventMouseMotion.new()
 away.position = Vector2(6,6)
 root.push_input(away,true)
 await settle()
 for caption in ui.layout.find_children("*","Label",true,false):
  if caption.autowrap_mode != TextServer.AUTOWRAP_OFF:
   check(caption.get_parent().get_global_rect().encloses(caption.get_global_rect()),tag+" wrapped "+caption.text)
 for button in ui.layout.find_children("*","BaseButton",true,false):
  check(Rect2(Vector2(-2,-2),ui.size+Vector2(4,4)).encloses(button.get_global_rect()),tag+" bounds "+button.name)
 if DisplayServer.get_name()=="headless": return
 await create_timer(.22).timeout
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OUT+tag+".png")==OK,"capture "+tag)

func begin(stage: int, difficulty: String="normal"):
 g.new_run("venom",124,difficulty)
 g.s.stage=stage
 g.s.wins=stage-1
 g.s.played=14*(stage-1)+8
 g.s.damage_total=138*(stage-1)+65
 g.s.gold=165
 g.s.potions=1
 g.s.hp=38
 if stage>3: g.s.relics.append("book")
 if stage>6: g.s.relics.append("shell")
 if stage>9: g.s.relics.append("heart")
 g.start_battle()
 ui.message=""
 ui.screen="run"

func win():
 for enemy in g.s.enemies: enemy.hp=0
 g.check_outcome()
 ui.render()

func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1600,900)
 ui=PreviewShell.new()
 root.add_child(ui)
 g=ui.game
 begin(2)
 win()
 await capture("01-reward")
 var prior=g.s.deck.size()
 await click("SkipReward")
 check(g.s.phase=="camp" and g.s.deck.size()==prior,"skip goes to camp")
 await click("NextStage")
 check(ui.modal!=null and ui.modal.name=="UnusedCampDialog","warn before departing")
 ui.close_modal()
 var hp=g.s.hp
 await click("CampRest")
 check(g.s.camp_used and g.s.hp>hp and control("CampForge").disabled,"rest consumes shared action")
 begin(3)
 win()
 await capture("02-boss")
 var id=g.s.reward_cards[1]
 await click("RewardCard_1")
 check(g.s.phase=="relic" and g.s.deck.back()==id and id.ends_with("+"),"boss grants chosen upgraded copy")
 g.s.relic_choices=["fang","shell","spikes"]
 ui.render()
 await capture("03-relic")
 await click("ViewRelics")
 check(ui.modal!=null and ui.modal.name=="RelicDialog","inspect owned relics")
 ui.close_modal()
 await click("TakeRelic_1")
 check(g.s.phase=="camp" and "shell" in g.s.relics,"claim relic")
 await capture("04-camp")
 var next=control("NextStage")
 var patch=next.get_node("NineSlice")
 check(patch is NinePatchRect and patch.scale.x==patch.scale.y,"uniform button corners")
 check(patch.get_global_rect().is_equal_approx(next.get_global_rect()),"face fills long button")
 check(not next._has_point(Vector2(1,1)) and next._has_point(next.size/2),"transparent corner and clickable center")
 check(next._has_point(Vector2(next.size.x-17,next.size.y/2)),"right cap follows stretched edge")
 var before=patch.scale
 next.size.x+=90
 check(patch.scale.is_equal_approx(before) and patch.get_global_rect().is_equal_approx(next.get_global_rect()),"resizing changes only center width")
 next.size.x-=90
 for key in ["CampForge","BuyCard_0","ShopHeal","ShopPotion"]:
  var plate=control(key).get_node("NineSlice")
  check(plate.scale.x==plate.scale.y and plate.get_global_rect().is_equal_approx(control(key).get_global_rect()),"nine-slice "+key)
 await click("CampForge")
 await capture("05-forge")
 await click("ForgeCard_0")
 await capture("06-preview")
 await click("CancelForge")
 check(not g.s.camp_used and is_instance_valid(control("ForgeCard_0")),"cancel preserves opportunity")
 await click("ForgeCard_0")
 await click("ConfirmForge")
 check(g.s.deck[0]=="strike+" and g.s.camp_used and control("CampRest").disabled,"upgrade once")
 var gold=g.s.gold
 var offer=g.s.shop_cards[1]
 await click("ShopCard_1")
 check(g.s.deck.back()==offer and g.s.gold==gold-45 and control("BuyCard_1").disabled,"buy one card")
 await click("BuyCard_1")
 check(g.s.gold==gold-45,"no duplicate charge")
 await click("ShopPotion")
 check(g.s.potions==2 and control("ShopPotion").disabled,"potion cap")
 await click("ShopHeal")
 check(g.s.shop_healed and control("ShopHeal").disabled,"heal once")
 await capture("07-sold")
 await click("NextStage")
 check(ui.screen=="map" and g.s.stage==4,"advance")
 begin(6)
 g.s.hp=0
 g.check_outcome()
 ui.render()
 await capture("08-defeat")
 await click("ResultDeck")
 check(is_instance_valid(control("OrganizeDeck")) and not control("OrganizeDeck").disabled,"defeat deck editable")
 ui.close_modal()
 await click("RetryBattle")
 check(g.s.phase=="battle" and g.s.hp==38,"retry")
 begin(9,"legendary")
 g.s.hp=0
 g.check_outcome()
 ui.render()
 await capture("09-legend")
 check(control("RetryBattle")==null,"legendary no retry")
 begin(12,"hard")
 win()
 await capture("10-victory")
 await click("ResultDeck")
 check(control("OrganizeDeck").disabled,"victory deck read only")
 ui.close_modal()
 await click("ReturnHome")
 check(ui.screen=="home","home")
 for dim in [Vector2i(960,540),Vector2i(1024,768)]:
  root.size=dim
  begin(8)
  g.enter_camp()
  g.s.gold=0
  ui.render()
  await capture("camp-%d"%dim.x)
  check(control("BuyCard_0").disabled and control("ShopCard_0").disabled,"insufficient gold")
  await click("SettingsButton")
  check(is_instance_valid(control("MenuExitGame")),"settings")
  ui.close_modal()
 await create_timer(.35).timeout
 ui.queue_free()
 await process_frame
 print("AFTER BATTLE: ",checks," checks, ",errors," failed")
 quit(1 if errors else 0)

