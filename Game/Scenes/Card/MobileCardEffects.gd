extends RefCounted
## 牌面只排两行。名称、数值和单位分开，便于大字模式按整行宽度排版。
const ICONS = {
 "attack": preload("res://Game/Assets/UI/BattleHD/swords.png"),
 "armor": preload("res://Game/Assets/UI/BattleHD/shield.png"),
 "poison": preload("res://Game/Assets/UI/BattleHD/talent_venom_v2.png"),
 "status": preload("res://Game/Assets/UI/BattleHD/spiral.png"),
 "health": preload("res://Game/Assets/UI/BattleHD/heart_icon.png"),
 "energy": preload("res://Game/Assets/UI/BattleHD/energy_full.png"),
 "strength": preload("res://Game/Assets/UI/BattleHD/strength.png"),
 "draw": preload("res://Game/Assets/UI/BattleHD/draw.png")
}
const COLORS = {
 "attack": Color("b43317"), "armor": Color("0c5396"),
 "poison": Color("336e10"), "status": Color("794397"),
 "health": Color("ad241a"), "energy": Color("085e8b"),
 "strength": Color("a3480a"), "draw": Color("914012")
}
# 效果名、数值格式、图标、单位。顺序同时决定多效果牌优先展示的两项。
const EFFECTS = {
 "armor_damage":["破甲","×%s","attack"],
 "poison_cost":["耗毒","%s","poison"],
 "consume_block_damage":["伤害","%s%%","attack"],
 "lost_hp_damage":["已损生命","×%s%%",""],
 "all_poison":["群毒","+%s","poison"],
 "block":["护甲","+%s","armor"],
 "poison":["毒素","+%s","poison"],
 "poison_burst":["引爆毒","×%s","poison"],
 "coating":["淬毒","+%s","poison"],
 "all_thorns_damage":["反伤","×%s","attack"],
 "next_lifesteal":["吸血","%s%%","health"],
 "low_hp_crit":["暴击率","%s%%","attack"],
 "next_strength":["下轮力量","+%s","strength"],
 "turn_strength":["临时力量","+%s","strength"],
 "lost_hp_next_strength":["下轮力量","%s%%","strength"],
 "mark_crit":["暴击","+%s%%","attack"],
 "autoplay":["自动出","%s","draw","张"],
 "bomb_damage":["延时伤害","%s","attack"],
 "next_block":["下轮护甲","+%s","armor"],
 "next_draw":["下轮抽","%s","draw","张"],
 "strength":["力量","+%s","strength"],
 "thorns":["反伤","+%s","attack"],
 "draw":["抽","%s","draw","张"],
 "heal":["恢复","%s","health"],
 "barrier_reflect":["反弹","%s%%","attack"],
 "heal_recent":["疗伤","%s","health"],
 "weak":["虚弱","%s","status","回合"],
 "vulnerable":["易伤","%s","status","回合"],
 "next_energy":["下轮能量","+%s","energy"],
 "temp_thorns":["临时反伤","+%s","attack"],
 "energy":["能量","+%s","energy"],
 "self_damage":["失去","%s","health","生命"],
 "self_damage_unless_kill":["未杀敌扣","%s","health","血"],
 "retain_cap":["保甲上限","%s","armor"]
}
const CONDITIONS = {
 "consume_block_damage":"耗尽护甲", "all_thorns_damage":"全体伤害",
 "next_lifesteal":"下回合", "lost_hp_next_strength":"损血转力", "mark_crit":"标记目标"
}

static func line(label:String, amount:String = "", icon:String = "", unit:String = "") -> Dictionary:
 return {"label":label, "amount":amount, "icon":icon, "unit":unit}

static func rows(c:Dictionary) -> Array[Dictionary]:
 var result:Array[Dictionary] = []
 if c.has("damage"):
  var damage = str(c.damage)
  if c.has("hits"): damage += "×%d" % c.hits
  if c.has("thorns_attack"):
   result.append(line("反伤", "×%d" % c.thorns_attack, "attack"))
   damage = "+" + damage
  result.append(line("伤害", damage, "attack"))
  if c.has("poison_damage_cap"): result.append(line("+ 毒素层数"))
  if c.has("block_damage"): result.append(line("+ 当前护甲"))
 if c.has("random_damage"): result.append(line("随机", "%d×%d" % [c.random_damage,c.hits], "attack"))
 if c.has("all_damage"):
  if c.has("block_ratio"): result.append(line("护甲", "%d%%" % roundi(100*c.block_ratio), "armor"))
  result.append(line("群伤", ("+" if c.has("block_ratio") else "") + str(c.all_damage), "attack"))
 if c.has("store_energy"):
  if c.has("energy"):
   result.append(line("本回合", "+%s" % c.energy, "energy"))
   result.append(line("下回合", "+X", "energy"))
  else:
   result.append(line("下回合"))
   result.append(line("能量", "+X", "energy"))
  return result
 if c.has("barrier"): result.append(line("抵挡一次"))
 if c.has("freeze_all"): result.append(line("冰冻全体"))
 if c.has("multiply_poison"): result.append(line("毒素翻倍"))
 if c.has("stun"): result.append(line("眩晕目标"))
 if c.has("trigger_poison"): result.append(line("触发毒素"))
 for key in EFFECTS:
  if not c.has(key): continue
  if CONDITIONS.has(key): result.append(line(CONDITIONS[key]))
  if key == "low_hp_crit": result.append(line("生命低于", "%d%%" % c.low_hp_crit_threshold))
  var spec:Array = EFFECTS[key]
  result.append(line(spec[0], spec[1] % str(c[key]), spec[2], spec[3] if spec.size() > 3 else ""))
 if result.is_empty(): result.append(line(c.kind))
 return result
