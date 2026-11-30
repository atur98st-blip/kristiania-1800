extends RefCounted
## Ramme fra 1814-spillet. Hjørnene beholdes når kortet endrer størrelse.
const PATH := "res://art/hendelseskort/ramme.png"
static var _textures: Dictionary = {}

static func panel(outer: bool = false) -> StyleBox:
	var side: int = 512 if outer else 256
	if not ResourceLoader.exists(PATH):
		var fallback := StyleBoxFlat.new()
		fallback.bg_color = Color("f1e8d3")
		fallback.border_color = Color("62492c")
		fallback.set_border_width_all(3)
		fallback.set_content_margin_all(20)
		return fallback
	if not _textures.has(side):
		var source: Texture2D = load(PATH)
		var paper: Image = source.get_image()
		if paper.is_compressed():
			paper.decompress()
		# Render-scale texture cache; the original asset is kept untouched on disk.
		paper.resize(side, side, Image.INTERPOLATE_LANCZOS)
		paper.generate_mipmaps()
		_textures[side] = ImageTexture.create_from_image(paper)
	var frame := StyleBoxTexture.new()
	frame.texture = _textures[side]
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_texture_margin(edge, 92 if outer else 46)
		frame.set_content_margin(edge, 40 if outer else 22)
	return frame
