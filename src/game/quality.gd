extends RefCounted
## The three graphics levels (FR-034). They change how finely the world is drawn, never what is in it. The menus are
## not scaled: only the 3D picture is.

## scale: size of the 3D picture; msaa: edge smoothing; shadow: size of the sun's shadow picture; reach: metres of
## shadow; grass: part of all tufts.
const LEVELS := {
	"low": {"scale": 0.6, "msaa": Viewport.MSAA_DISABLED, "shadow": 1024, "reach": 30.0, "grass": 0.40},
	"medium": {"scale": 0.85, "msaa": Viewport.MSAA_4X, "shadow": 2048, "reach": 40.0, "grass": 0.75},
	"high": {"scale": 1.0, "msaa": Viewport.MSAA_4X, "shadow": 4096, "reach": 55.0, "grass": 1.0},
}


## Puts a level on; returns the size of the shadow picture (the engine has no way to ask for it).
static func apply(level: String, viewport: Viewport, sun: DirectionalLight3D, plants: Node) -> int:
	var q: Dictionary = LEVELS.get(level, LEVELS["medium"])
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = q["scale"]
	viewport.msaa_3d = q["msaa"]
	RenderingServer.directional_shadow_atlas_set_size(q["shadow"], true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = q["reach"]
	plants.show_grass(q["grass"])
	return q["shadow"]
