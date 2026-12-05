shader_type canvas_item;
render_mode unshaded;

void fragment() {
    COLOR.a *= 0.88 + 0.12 * sin(TIME * 3.0);
}
