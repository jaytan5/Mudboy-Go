extends NinePatchRect
## Work in texture pixels, then scale the entire patch uniformly to the target height.
## This preserves highlights, corners and bevel thickness even for very wide controls.

func configure(source: Texture2D) -> void:
 name = "NineSlice"
 mouse_filter = MOUSE_FILTER_IGNORE
 texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 if source is AtlasTexture:
  texture = source.atlas
  region_rect = source.region
 else:
  texture = source
  region_rect = Rect2(Vector2.ZERO,source.get_size())
 var h = region_rect.size.y
 patch_margin_left = roundi(h * 0.63)
 patch_margin_right = patch_margin_left
 patch_margin_top = roundi(h * 0.28)
 patch_margin_bottom = roundi(h * 0.35)

func fit(bounds: Vector2) -> void:
 if bounds.x <= 0 or bounds.y <= 0: return
 var factor = minf(bounds.y / region_rect.size.y, bounds.x / (patch_margin_left + patch_margin_right + 1))
 size = bounds / factor
 scale = Vector2.ONE * factor

# Map a hit back to the alpha mask of the cropped artwork. The caps never widen.
func source_pixel(point: Vector2) -> Vector2i:
 var local = point / scale
 var source_width = region_rect.size.x
 if local.x >= size.x - patch_margin_right:
  local.x += source_width - size.x
 elif local.x > patch_margin_left:
  var caps = patch_margin_left + patch_margin_right
  local.x = patch_margin_left + (local.x - patch_margin_left) * (source_width - caps) / (size.x - caps)
 return Vector2i(local)
