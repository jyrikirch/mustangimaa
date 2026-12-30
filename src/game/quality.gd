extends RefCounted
## How finely the world is drawn (FR-034, FR-039): four parts, which a level sets together and a parent can choose one by one. They
## never change what is in the world, except that the shadows can be switched off. The menus are not scaled: only the 3D picture is.

const Catalog = preload("res://src/core/catalog.gd")

## size: of the sun's shadow picture; reach: metres of shadow.
const SHADOWS := {"low": {"size": 1024, "reach": 30.0}, "medium": {"size": 2048, "reach": 40.0}, "high": {"size": 4096, "reach": 55.0}}
const SMOOTHING := {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}
const GRASS := {"low": 0.40, "medium": 0.75, "high": 1.0}      # part of all tufts


## Puts the parts on (named as in core.gd settings()); returns the size of the shadow picture, 0 without shadows (the engine has no
## way to ask for it).
static func apply(parts: Dictionary, viewport: Viewport, sun: DirectionalLight3D, plants: Node) -> int:
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = parts["resolution"] / 100.0
	viewport.msaa_3d = SMOOTHING[parts["smoothing"]]
	plants.show_grass(GRASS[parts["grass"]])
	sun.shadow_enabled = SHADOWS.has(parts["shadows"])
	if not sun.shadow_enabled:
		return 0
	var s: Dictionary = SHADOWS[parts["shadows"]]
	RenderingServer.directional_shadow_atlas_set_size(s["size"], true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = s["reach"]
	return s["size"]
