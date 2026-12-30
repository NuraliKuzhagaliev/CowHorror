class_name OwnHead
extends RefCounted
## The player's own head is drawn only as a shadow: one looks out of it. A camera of the story that has to see it (a mirror, a
## film of the player at this machine) gets it on a layer that no player's eyes draw (OwnBodyLook.WHOLE_BODY_LAYER).


## Every mesh shown, and how it was. Give it back to `hide`.
static func show(tree: SceneTree) -> Dictionary[MeshInstance3D, Array]:
	var saved: Dictionary[MeshInstance3D, Array] = {}
	for player: Player in Graybox.players(tree):
		var body: Node = player.get_node_or_null(^"%Body") if player.is_multiplayer_authority() else null
		if body == null:
			continue
		for node: Node in body.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			if HumanRig.is_head_mesh(String(mesh.name)) and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				saved[mesh] = [mesh.layers, int(mesh.cast_shadow)]
				mesh.layers = OwnBodyLook.WHOLE_BODY_LAYER
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return saved


static func hide(saved: Dictionary[MeshInstance3D, Array]) -> void:
	for mesh: MeshInstance3D in saved:
		if is_instance_valid(mesh):
			mesh.layers = int(saved[mesh][0])
			mesh.cast_shadow = int(saved[mesh][1]) as GeometryInstance3D.ShadowCastingSetting
	saved.clear()
