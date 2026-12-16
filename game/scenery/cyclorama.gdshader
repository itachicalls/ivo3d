shader_type sky;

#include "res://scenery/horizon.gdshaderinc"

void sky() {
	COLOR = painted_horizon(EYEDIR);
}
