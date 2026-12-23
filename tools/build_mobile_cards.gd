extends SceneTree
# Rebuild the small faces when the full illustration changes.
func _initialize():
 var out="res://Game/Assets/Cards/Mobile/"
 DirAccess.make_dir_recursive_absolute(out)
 var cards=preload("res://Game/Assets/Cards/正式卡牌/卡牌资产映射.json").data.cards
 for id in cards:
  var src="res://Game/Assets/Cards/正式卡牌/"+cards[id].illustration
  var image=load(src).get_image()
  if image==null:
   quit(1)
   return
  var full=image.duplicate()
  full.resize(960,roundi(960.0*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
  if full.save_webp(out+"detail_"+id+".webp",true,.92)!=OK:
   quit(1)
   return
  image.resize(480,roundi(480.0*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
  if image.save_webp(out+id+".webp",true,.9)!=OK:
   quit(1)
   return
 print("Mobile cards: ",cards.size())
 quit()
