shader_type canvas_item;
void fragment(){vec4 c=texture(TEXTURE,UV);COLOR=vec4(0.015,0.012,0.01,c.a);}
