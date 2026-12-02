shader_type canvas_item;
uniform sampler2D paper : source_color, filter_linear;
uniform bool left_leaf = false;
void fragment() {
	vec4 content = texture(TEXTURE, UV);
	vec4 leaf = texture(paper, vec2(left_leaf ? 1.0-UV.x : UV.x,UV.y));
	COLOR = vec4(mix(content.rgb,leaf.rgb,0.08), content.a*leaf.a);
}
