@tool
extends Resource
## Stores the composited pixels and the logical rectangle of a baked label.

const PROJECT_FOLDER := "res://assets/generated/baked"
const GAME_FOLDER := "user://assets/generated/baked"

@export var texture: ImageTexture
@export var draw_rect: Rect2
@export var minimum_size: Vector2


func save_pixels(image: Image, node_name: String, folder: String) -> Error:
	var absolute_folder := ProjectSettings.globalize_path(folder)
	var error := DirAccess.make_dir_recursive_absolute(absolute_folder)
	if error != OK:
		return error

	var stem := node_name.validate_filename() + "_" + Resource.generate_scene_unique_id()
	var base := folder.path_join(stem)
	while FileAccess.file_exists(base + ".png") or FileAccess.file_exists(base + ".res"):
		base = folder.path_join(node_name.validate_filename() + "_" + Resource.generate_scene_unique_id())

	image.convert(Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(image)
	# PNG viewers and ordinary Godot textures expect straight alpha. The
	# snapshot keeps the original premultiplied GPU pixels for exact reuse.
	var png_path := base + ".png"
	error = _straight_alpha(image).save_png(png_path)
	if error != OK:
		return error
	var snapshot_path := base + ".res"
	error = ResourceSaver.save(self, snapshot_path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(png_path))
	else:
		resource_path = snapshot_path
	return error


func _straight_alpha(image: Image) -> Image:
	var pixels := image.get_data()
	for index in range(0, pixels.size(), 4):
		var alpha := pixels[index + 3]
		if alpha == 0 or alpha == 255:
			continue
		var inverse := 255.0 / alpha
		pixels[index] = mini(roundi(pixels[index] * inverse), 255)
		pixels[index + 1] = mini(roundi(pixels[index + 1] * inverse), 255)
		pixels[index + 2] = mini(roundi(pixels[index + 2] * inverse), 255)
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels)
