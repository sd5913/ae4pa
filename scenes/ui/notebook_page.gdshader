shader_type canvas_item;
uniform sampler2D paper : source_color, filter_linear;
uniform bool left_leaf = false;
uniform float fold = 0.0;
void vertex(){
 float away = left_leaf ? 1.0-UV.x : UV.x;
 VERTEX.y += (UV.y-0.5)*away*sin(fold*3.14159265)*38.0;
}
void fragment() {
	vec4 content = texture(TEXTURE, UV);
	vec4 leaf = texture(paper, vec2(left_leaf ? 1.0-UV.x : UV.x,UV.y));
	COLOR = vec4(mix(content.rgb,leaf.rgb,0.08), content.a*leaf.a);
}
