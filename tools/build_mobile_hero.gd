extends SceneTree
## Editor-only baking for the static turntable model. Read the original imported mesh's
## 32-bit LOD index buffers, keeping the densest level under 100k triangles.
func reduced(source: Texture2D, maximum: int) -> ImageTexture:
 var pixels=source.get_image()
 if pixels.is_compressed(): pixels.decompress()
 pixels.resize(maximum,maximum,Image.INTERPOLATE_LANCZOS)
 pixels.generate_mipmaps()
 return ImageTexture.create_from_image(pixels)

func _initialize():
 var model=load("res://model/20261212145813_9a8a91ed.glb").instantiate()
 var obj=model.find_children("*","MeshInstance3D",true,false).front()
 var m=obj.mesh
 var arrays=m.surface_get_arrays(0)
 var raw=m.get("_surfaces")[0]
 assert(raw.vertex_count>65535 and raw.has("lods"))
 var indices=PackedInt32Array()
 for entry in raw.lods:
  if entry is PackedByteArray and entry.size()<=100000*12:
   indices=entry.to_int32_array()
   break
 if indices.is_empty():
  printerr("No suitable LOD")
  quit(1)
  return
 var keys={}
 var verts=PackedVector3Array()
 var normals=PackedVector3Array()
 var tangents=PackedFloat32Array()
 var uv=PackedVector2Array()
 for i in indices.size():
  var id=indices[i]
  if not keys.has(id):
   keys[id]=verts.size()
   verts.append(arrays[Mesh.ARRAY_VERTEX][id])
   normals.append(arrays[Mesh.ARRAY_NORMAL][id])
   uv.append(arrays[Mesh.ARRAY_TEX_UV][id])
   for j in 4: tangents.append(arrays[Mesh.ARRAY_TANGENT][id*4+j])
  indices[i]=keys[id]
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TANGENT]=tangents
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var original=obj.get_active_material(0)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=reduced(original.albedo_texture,1536)
 mat.normal_texture=reduced(original.normal_texture,1024)
 mat.set_meta("surface_map",reduced(load("res://Game/Assets/Characters/HeroSurface.png"),1024))
 mesh.surface_set_material(0,mat)
 var root_node=Node3D.new()
 var display=MeshInstance3D.new()
 display.mesh=mesh
 root_node.add_child(display)
 display.owner=root_node
 var save=PackedScene.new()
 var err=save.pack(root_node)
 if err==OK: err=ResourceSaver.save(save,"res://Game/Assets/Characters/MobileHero.scn",ResourceSaver.FLAG_COMPRESS)
 print("baked ",verts.size()," vertices ",indices.size()/3," triangles, result ",err)
 root_node.free()
 model.free()
 quit(err)
