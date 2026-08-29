@tool
extends EditorScenePostImport

## Blender exports jarl's colours as COLOR_0 vertex data, but Godot's glTF importer
## leaves albedo_from_vertex_color switched off, which renders the model flat white.
## Enabling it here means a re-export from Blender never silently loses its colour.
func _post_import(scene: Node) -> Object:
	_enable_vertex_colors(scene)
	return scene


func _enable_vertex_colors(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				mat.vertex_color_use_as_albedo = true
	for child in node.get_children():
		_enable_vertex_colors(child)
