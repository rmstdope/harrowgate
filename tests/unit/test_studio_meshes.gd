extends GutTest
## The meshes chosen in Content Studio, as they are committed: each opens and stands as its
## listed object.


func test_the_barrel_has_a_chosen_model() -> void:
	var prop: Prop = autofree(Prop.new(&"placeholder_barrel"))

	assert_not_null(prop.get_node_or_null("Model"), "a model stands, not a cube")
	assert_null(prop.get_node_or_null("Mesh"), "and no cube beside it")


func test_every_chosen_mesh_stands_at_its_listed_height() -> void:
	for listed: MeshDefinition in MeshList.read().meshes:
		var prop: Prop = autofree(Prop.new(listed.id))
		if prop.get_node_or_null("Model") == null:
			continue

		assert_almost_eq(prop.size.y, listed.height, 0.001, "%s height" % listed.id)
