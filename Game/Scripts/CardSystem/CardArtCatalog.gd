extends RefCounted
## 美术资源按稳定卡牌 ID 索引，升级卡复用基础卡插图。
const ROOT = "res://Game/Assets/Cards/正式卡牌/"
const MANIFEST = preload("res://Game/Assets/Cards/正式卡牌/卡牌资产映射.json")
static var catalog: Dictionary = MANIFEST.data
static var textures: Dictionary = {}
const Mobile = preload("res://Game/Scenes/Mobile/Mobile.gd")
const MOBILE_LIMIT = 16

static func entry(id: String) -> Dictionary:
 return catalog.cards.get(id.trim_suffix("+"), {})

static func texture(relative_path: String) -> Texture2D:
 if not textures.has(relative_path):
  var path = ROOT + relative_path
  if Mobile.enabled() and textures.size()>=MOBILE_LIMIT: textures.erase(textures.keys()[0])
  textures[relative_path] = load(path) if ResourceLoader.exists(path) else null
 return textures[relative_path]

static func shell(id: String) -> Texture2D:
 var route: String = entry(id).get("route", "neutral")
 return texture(entry(id).get("shell", catalog.shells.get(route, catalog.shells.neutral)))

static func illustration(id: String, full_size: bool = false) -> Texture2D:
 if Mobile.enabled():
  var path="res://Game/Assets/Cards/Mobile/"+("detail_" if full_size else "")+id.trim_suffix("+")+".webp"
  if ResourceLoader.exists(path): return load(path)
 return texture(entry(id).get("illustration", ""))
