// What a second camera sees, as if through a hole in the wall (DreamFrightDoor).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D view : source_color, filter_nearest;

void fragment() {
	ALBEDO = texture(view, SCREEN_UV).rgb;
}
