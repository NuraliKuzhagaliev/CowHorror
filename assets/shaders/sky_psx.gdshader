shader_type sky;
// The sky of the open-air maps (SkyRig): one painted sky, or one turning into another.

#include "res://assets/shaders/sky_psx.gdshaderinc"

void sky() {
	COLOR = to_lin(sky_paint(to_sky(EYEDIR), AT_CUBEMAP_PASS ? 0.0 : 1.0, TIME));
}
